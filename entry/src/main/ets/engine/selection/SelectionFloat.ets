/** 浮动时只修改当前层的预览副本；确认后在原图层执行同一变换。 */
import { image } from '@kit.ImageKit';
import { history, RenderContext } from '../PaintCommand';
import { LayerPixelCommand } from '../layers/LayerPixelCommand';
import { paint } from '../../model/PaintModel';
import { DocumentBitmap } from '../render/DocumentBitmap';
import { SelectionMask, SelectionSnapshot } from './SelectionMask';

/** 坐标均为文档像素。调用方已设置密度变换，不再缩放或回写整块底图。 */
function drawMove(ctx: CanvasRenderer, source: SelectionSnapshot, mask: image.PixelMap | null,
  pixels: image.PixelMap, x: number, y: number, w: number, h: number, angle: number): void {
  ctx.save();
  try {
    ctx.globalAlpha = 1;
    ctx.imageSmoothingEnabled = false;
    if (mask === null) {
      ctx.clearRect(source.x, source.y, source.w, source.h);
    } else {
      ctx.globalCompositeOperation = 'destination-out';
      ctx.drawImage(mask, source.x, source.y, source.w, source.h);
    }
    ctx.globalCompositeOperation = 'source-over';
    if (angle !== 0) {
      const cx = x + w / 2;
      const cy = y + h / 2;
      ctx.translate(cx, cy);
      ctx.rotate(angle);
      ctx.translate(-cx, -cy);
    }
    // 捕获的像素独立于目标，即使移动前后重叠也不需要再读原图。
    ctx.drawImage(pixels, x, y, w, h);
  } finally {
    ctx.restore();
  }
}

export class MoveSelectionCommand extends LayerPixelCommand {
  private readonly pixels: image.PixelMap;
  private readonly mask: image.PixelMap | null;
  private readonly source: SelectionSnapshot;
  private readonly target: SelectionSnapshot;
  private readonly x: number;
  private readonly y: number;
  private readonly w: number;
  private readonly h: number;
  private readonly angle: number;

  constructor(pixels: image.PixelMap, mask: image.PixelMap | null, source: SelectionSnapshot,
    target: SelectionSnapshot, x: number, y: number, w: number, h: number, angle: number) {
    super();
    this.label = 'move-selection';
    this.pixels = pixels;
    this.mask = mask;
    this.source = source;
    this.target = target;
    this.x = x;
    this.y = y;
    this.w = w;
    this.h = h;
    this.angle = angle;
  }

  apply(): void {
    super.apply();
    this.target.restore();
  }

  paintPixels(): void {
    const ctx = RenderContext.instance.ctx;
    if (ctx !== null) {
      drawMove(ctx, this.source, this.mask, this.pixels, this.x, this.y, this.w, this.h, this.angle);
    }
  }

  revert(): void {
    this.source.restore();
    history.needsReplay = true;
  }
}

export class SelectionFloat {
  static active: boolean = false;
  static image: image.PixelMap | null = null;
  /** 抬起前的选区（画布像素坐标） */
  static srcX: number = 0;
  static srcY: number = 0;
  static srcW: number = 0;
  static srcH: number = 0;
  /** 相对原位的位移（画布像素） */
  static dx: number = 0;
  static dy: number = 0;
  /** 目标尺寸（缩放后；与 srcW/H 相等 = 未缩放） */
  static dstW: number = 0;
  static dstH: number = 0;
  /** 旋转角（弧度，围绕目标矩形中心） */
  static rot: number = 0;
  /** 正在拖动变换（缩放/旋转期间选区框跟随目标矩形，鼠标不在框内判定范围） */
  static transforming: boolean = false;
  /** 抬起时的选区几何快照（提交命令按此掩码擦除原位） */
  static selSnap: SelectionSnapshot | null = null;
  /** 原位擦除掩码：选中处不透明，其余透明。矩形无需掩码。 */
  private static sourceMask: image.PixelMap | null = null;

  /** 抬起当前选区像素；失败返回 false（此时退化为只移动选框框） */
  static begin(): boolean {
    if (!paint.selectionActive || paint.selW <= 0 || paint.selH <= 0) {
      return false;
    }
    // 已经浮动（上一次拖动还没放下）：沿用最初捕获的像素与原位，避免重复捕获/重复挖洞
    if (SelectionFloat.active) {
      return true;
    }
    const rc = RenderContext.instance;
    if (rc.ctx === null) {
      return false;
    }
    const sx = paint.selX;
    const sy = paint.selY;
    const sw = paint.selW;
    const sh = paint.selH;
    try {
      // 渲染目标是文档位图（OffscreenCanvas，物理像素 = 文档像素×density，vp 尺寸 = w/d）。
      // getPixelMap 用**vp 原生坐标**（忽略 setTransform）：文档坐标 (sx,sy,sw,sh)
      // 必须除以 density 换算成位图 vp 坐标，才能取到对应物理像素区域——
      // 旧代码直传文档坐标导致捕获区域偏移 density 倍（选区内容错位，2026-12-15 用户反馈修复）。
      const d = DocumentBitmap.density;
      const pm = rc.ctx.getPixelMap(sx / d, sy / d, sw / d, sh / d);
      // 保留当前层透明通道，不把背景烘焙进浮块。
      const source = SelectionSnapshot.capture();
      if (source.path.length >= 6 || source.raster) {
        const mask = SelectionFloat.maskToSelection(pm, source);
        if (mask === null) {
          // 捕获失败时沿用只移动选框的退路，不能把整个矩形当作选中区域。
          pm.release().catch(() => {});
          return false;
        }
        SelectionFloat.sourceMask = mask;
      }
      SelectionFloat.selSnap = source;
      SelectionFloat.image = pm;
      SelectionFloat.srcX = sx;
      SelectionFloat.srcY = sy;
      SelectionFloat.srcW = sw;
      SelectionFloat.srcH = sh;
      SelectionFloat.dx = 0;
      SelectionFloat.dy = 0;
      SelectionFloat.dstW = sw;
      SelectionFloat.dstH = sh;
      SelectionFloat.rot = 0;
      SelectionFloat.active = true;
      return true;
    } catch (e) {
      SelectionFloat.reset();
      return false;
    }
  }

  /** 拖动到目标左上角（画布像素），更新位移 */
  static moveTo(x: number, y: number): void {
    if (!SelectionFloat.active) {
      return;
    }
    SelectionFloat.dx = Math.round(x) - SelectionFloat.srcX;
    SelectionFloat.dy = Math.round(y) - SelectionFloat.srcY;
  }

  /** 缩放到目标尺寸（画布像素；保持左上角跟随选区框） */
  static scaleTo(w: number, h: number): void {
    if (!SelectionFloat.active) {
      return;
    }
    SelectionFloat.dstW = Math.max(1, Math.round(w));
    SelectionFloat.dstH = Math.max(1, Math.round(h));
    // 缩放期间浮块左上角跟随选区框左上角（PaintCanvasArea 同步 paint.selX/Y）
    SelectionFloat.dx = paint.selX - SelectionFloat.srcX;
    SelectionFloat.dy = paint.selY - SelectionFloat.srcY;
  }

  /** 旋转到目标角度（弧度，围绕目标矩形中心） */
  static rotateTo(rot: number): void {
    if (!SelectionFloat.active) {
      return;
    }
    SelectionFloat.rot = rot;
  }

  static renderPreview(ctx: CanvasRenderer): void {
    const source = SelectionFloat.selSnap;
    const pixels = SelectionFloat.image;
    if (!SelectionFloat.active || source === null || pixels === null) { return; }
    drawMove(ctx, source, SelectionFloat.sourceMask, pixels,
      paint.selectionActive ? paint.selX : source.x + SelectionFloat.dx,
      paint.selectionActive ? paint.selY : source.y + SelectionFloat.dy,
      SelectionFloat.dstW, SelectionFloat.dstH, SelectionFloat.rot);
  }

  /** 若仍有浮动内容则落地（点击框外 / Esc / 切换工具 / 撤销重做前调用） */
  static commitIfActive(): boolean {
    if (!SelectionFloat.active) {
      return false;
    }
    return SelectionFloat.commit();
  }

  /** 提交变换（无实际变化则不产生历史）；调用方负责清理预览层 */
  static commit(): boolean {
    if (!SelectionFloat.active || SelectionFloat.image === null) {
      SelectionFloat.reset();
      return false;
    }
    // 渲染保留未裁切的坐标和尺寸（包括负坐标），只有落地后的选框取画布交集。
    const dx = paint.selectionActive ? paint.selX - SelectionFloat.srcX : SelectionFloat.dx;
    const dy = paint.selectionActive ? paint.selY - SelectionFloat.srcY : SelectionFloat.dy;
    const moved = dx !== 0 || dy !== 0
      || SelectionFloat.dstW !== SelectionFloat.srcW || SelectionFloat.dstH !== SelectionFloat.srcH
      || SelectionFloat.rot !== 0;
    if (moved) {
      const command = new MoveSelectionCommand(SelectionFloat.image, SelectionFloat.sourceMask,
        SelectionFloat.selSnap ?? SelectionSnapshot.capture(), SelectionSnapshot.capture().clippedToCanvas(),
        SelectionFloat.srcX + dx, SelectionFloat.srcY + dy,
        SelectionFloat.dstW, SelectionFloat.dstH, SelectionFloat.rot);
      // 转交历史命令，撤销重做仍需使用这两张位图。
      SelectionFloat.sourceMask = null;
      SelectionFloat.image = null;
      SelectionFloat.reset();
      history.execute(command);
      return true;
    }
    SelectionFloat.reset();
    return moved;
  }

  /** 放弃变换（未提交，画布像素未变，只需清预览） */
  static cancel(): void {
    SelectionFloat.reset();
  }

  static cancelTransform(): void {
    const source = SelectionFloat.selSnap;
    SelectionFloat.reset();
    if (source !== null) {
      source.restore();
    }
  }

  private static reset(): void {
    SelectionFloat.active = false;
    SelectionFloat.image?.release().catch(() => {});
    SelectionFloat.image = null;
    SelectionFloat.dx = 0;
    SelectionFloat.dy = 0;
    SelectionFloat.dstW = 0;
    SelectionFloat.dstH = 0;
    SelectionFloat.rot = 0;
    SelectionFloat.transforming = false;
    SelectionFloat.selSnap = null;
    const mask = SelectionFloat.sourceMask;
    SelectionFloat.sourceMask = null;
    if (mask !== null) {
      mask.release().catch(() => {});
    }
  }

  /**
   * 抬起时只遍历一次：浮块清掉未选中的像素，原位遮罩只填白选中的像素。
   * 按提交时相同的像素中心规则取样，不能用浮块的 alpha 推测选区形状。
   */
  private static maskToSelection(pm: image.PixelMap, sel: SelectionSnapshot): image.PixelMap | null {
    try {
      const size = pm.getImageInfoSync().size;
      const pw = size.width;
      const ph = size.height;
      const rowBytes = pm.getBytesNumberPerRow();
      const total = pm.getPixelBytesNumber();
      if (pw <= 0 || ph <= 0 || Math.round(rowBytes / pw) !== 4 || rowBytes < pw * 4 || total < rowBytes * ph) {
        return null;
      }
      const buf = new ArrayBuffer(total);
      pm.readPixelsToBufferSync(buf);
      const bytes = new Uint8Array(buf);
      const mask = new Uint32Array(pw * ph);
      for (let y = 0; y < ph; y++) {
        const docY = sel.y + Math.floor(y * sel.h / ph);
        const row = y * rowBytes;
        for (let x = 0; x < pw; x++) {
          const docX = sel.x + Math.floor(x * sel.w / pw);
          if (SelectionMask.hit(sel, docX, docY)) {
            mask[y * pw + x] = 0xFFFFFFFF;
          } else {
            const i = row + x * 4;
            bytes[i] = 0;
            bytes[i + 1] = 0;
            bytes[i + 2] = 0;
            bytes[i + 3] = 0;
          }
        }
      }
      pm.writeBufferToPixelsSync(buf);
      return image.createPixelMapFromPixelsSync(mask.buffer, { size: size });
    } catch (_e) {
      return null;
    }
  }
}
