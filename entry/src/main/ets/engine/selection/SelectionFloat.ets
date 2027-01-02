/** 浮动时只修改当前层的预览副本；确认后在原图层执行同一变换。 */
import { image } from '@kit.ImageKit';
import { history, RenderContext } from '../PaintCommand';
import { LayerPixelCommand } from '../layers/LayerPixelCommand';
import { paint } from '../../model/PaintModel';
import { layers } from '../layers/LayerState';
import { DocumentBitmap } from '../render/DocumentBitmap';
import { SelectionSnapshot } from './SelectionMask';
import { buildSourcePatch } from './SelectionLift';

/** '#RRGGBB' / '#AARRGGBB' → [r,g,b]；无法解析返回 null */
function parseHexColor(color: string): number[] | null {
  if (color.length < 7 || color.charAt(0) !== '#') {
    return null;
  }
  const body = color.length >= 9 ? color.substring(3) : color.substring(1);
  const value = parseInt(body.substring(0, 6), 16);
  if (isNaN(value)) {
    return null;
  }
  return [(value >> 16) & 0xFF, (value >> 8) & 0xFF, value & 0xFF];
}

/**
 * 坐标均为文档像素。调用方已设置密度变换，不再缩放或回写整块底图。
 * fillColor 为空 = 透明选择：原位擦成透明（露出下层）；否则用背景色（颜色 2）回填原位，
 * 与原版一致——普通模式搬走选区后留下的是背景色，不是白洞也不是空洞。
 */
function drawMove(ctx: CanvasRenderer, source: SelectionSnapshot | null, mask: image.PixelMap | null,
  pixels: image.PixelMap, x: number, y: number, w: number, h: number, angle: number,
  fillColor: string): void {
  ctx.save();
  try {
    ctx.globalAlpha = 1;
    ctx.imageSmoothingEnabled = false;
    // 粘贴没有画布来源；仅普通搬移需要在源位置回填或擦除。
    if (source !== null && mask === null) {
      if (fillColor === '') {
        ctx.clearRect(source.x, source.y, source.w, source.h);
      } else {
        ctx.fillStyle = fillColor;
        ctx.fillRect(source.x, source.y, source.w, source.h);
      }
    } else if (source !== null && mask !== null) {
      // 不能用 destination-over 填整个外接框，否则轮廓外的透明像素也会被染色。
      ctx.globalCompositeOperation = fillColor === '' ? 'destination-out' : 'source-over';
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
  private readonly paste: boolean;
  private readonly target: SelectionSnapshot;
  private readonly x: number;
  private readonly y: number;
  private readonly w: number;
  private readonly h: number;
  private readonly angle: number;
  /** 原位回填色；空串 = 透明选择（原位留透明，露出下层） */
  private readonly fillColor: string;

  constructor(pixels: image.PixelMap, mask: image.PixelMap | null, source: SelectionSnapshot,
    target: SelectionSnapshot, x: number, y: number, w: number, h: number, angle: number,
    fillColor: string, paste: boolean) {
    super();
    this.paste = paste;
    this.label = paste ? 'paste' : 'move-selection';
    this.pixels = pixels;
    this.mask = mask;
    this.source = source;
    this.target = target;
    this.x = x;
    this.y = y;
    this.w = w;
    this.h = h;
    this.angle = angle;
    this.fillColor = fillColor;
  }

  apply(): void {
    super.apply();
    this.target.restore();
  }

  paintPixels(): void {
    const ctx = RenderContext.instance.ctx;
    if (ctx !== null) {
      drawMove(ctx, this.paste ? null : this.source, this.mask, this.pixels, this.x, this.y, this.w, this.h, this.angle,
        this.fillColor);
    }
  }

  revert(): void {
    this.source.restore();
    if (this.paste) {
      paint.selection.pastePending = false;
    }
    history.needsReplay = true;
  }
}

export class SelectionFloat {
  static active: boolean = false;
  static image: image.PixelMap | null = null;
  /** 粘贴浮块借用剪贴板图像，不拥有它的释放权。 */
  static borrowed: boolean = false;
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
  /** 原位回填色：普通模式取颜色 2，透明选择留空串（原位透明） */
  static fillColor: string = '#FFFFFF';
  /** 原位补片：选中处为副色或擦除掩码，其余透明。矩形无需补片。 */
  private static sourceMask: image.PixelMap | null = null;

  /** 借用剪贴板位图，只读不释放；先前的选框仅用于取消和撤销，不是像素来源。 */
  static beginPaste(pm: image.PixelMap, w: number, h: number): void {
    if (SelectionFloat.active) { SelectionFloat.cancel(); }
    SelectionFloat.selSnap = SelectionSnapshot.capture();
    new SelectionSnapshot(0, 0, w, h, []).restore();
    paint.selection.pastePending = true;
    SelectionFloat.image = pm;
    SelectionFloat.borrowed = true;
    SelectionFloat.srcX = 0;
    SelectionFloat.srcY = 0;
    SelectionFloat.srcW = w;
    SelectionFloat.srcH = h;
    SelectionFloat.dstW = w;
    SelectionFloat.dstH = h;
    SelectionFloat.active = true;
  }

  /** 抬起当前选区像素；失败返回 false（此时退化为只移动选框框） */
  static begin(): boolean {
    if (!paint.selection.active || paint.selection.w <= 0 || paint.selection.h <= 0) {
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
    const sx = paint.selection.x;
    const sy = paint.selection.y;
    const sw = paint.selection.w;
    const sh = paint.selection.h;
    try {
      // 渲染目标是文档位图（OffscreenCanvas，物理像素 = 文档像素×density，vp 尺寸 = w/d）。
      // getPixelMap 用**vp 原生坐标**（忽略 setTransform）：文档坐标 (sx,sy,sw,sh)
      // 必须除以 density 换算成位图 vp 坐标，才能取到对应物理像素区域——
      // 旧代码直传文档坐标导致捕获区域偏移 density 倍（选区内容错位，2026-12-15 用户反馈修复）。
      const d = DocumentBitmap.density;
      const pm = rc.ctx.getPixelMap(sx / d, sy / d, sw / d, sh / d);
      // 保留当前层透明通道，不把背景烘焙进浮块。
      const source = SelectionSnapshot.capture();
      // 原版语义（对齐 Win11 画图）：
      // - 普通模式：选区像素原样搬运，**原位用颜色 2（背景色）回填**——所以搬走后原地留背景色；
      // - 透明选择：搬运时把与颜色 2 一致的像素抠掉，原位也不回填（留透明，露出下层内容）；
      // - 图层背景设为透明（背景层隐藏）：没有可回填的背景色，同样留透明，
      //   否则在有透明区域的图片上搬动会把白洞糊进去。
      const backgroundTransparent = !layers.backgroundVisible;
      SelectionFloat.fillColor = (paint.selection.transparent || backgroundTransparent) ? '' : paint.color2;
      if (paint.selection.transparent) {
        SelectionFloat.keyOutBackground(pm, paint.color2);
      }
      if (source.path.length >= 6 || source.raster) {
        const mask = SelectionFloat.maskToSelection(pm, source, SelectionFloat.fillColor);
        if (mask === null) {
          // 捕获失败时沿用只移动选框的退路，不能把整个矩形当作选中区域。
          pm.release().catch(() => {});
          return false;
        }
        SelectionFloat.sourceMask = mask;
      }
      SelectionFloat.selSnap = source;
      SelectionFloat.image = pm;
      SelectionFloat.borrowed = false;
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

  /**
   * 透明选择：把浮块里与 keyColor 精确一致的**不透明**像素置为透明。
   * 只动匹配色（容差 0），透明像素与其它颜色原样保留；
   * 非 4 字节/像素或读写失败时保持原图（退化成普通搬运，不会丢内容）。
   */
  private static keyOutBackground(pm: image.PixelMap, keyColor: string): void {
    const rgb = parseHexColor(keyColor);
    if (rgb === null) {
      return;
    }
    try {
      const size = pm.getImageInfoSync().size;
      const w = size.width;
      const h = size.height;
      const rowBytes = pm.getBytesNumberPerRow();
      const total = pm.getPixelBytesNumber();
      if (w <= 0 || h <= 0 || rowBytes < w * 4 || total < rowBytes * h) {
        return;
      }
      const buf = new ArrayBuffer(total);
      pm.readPixelsToBufferSync(buf);
      const bytes = new Uint8Array(buf);
      for (let y = 0; y < h; y++) {
        const row = y * rowBytes;
        for (let x = 0; x < w; x++) {
          const i = row + x * 4;
          // 已是透明的像素不做处理（避免把全透明像素"点亮"）
          if (bytes[i + 3] === 0) {
            continue;
          }
          if (bytes[i] === rgb[0] && bytes[i + 1] === rgb[1] && bytes[i + 2] === rgb[2]) {
            bytes[i] = 0;
            bytes[i + 1] = 0;
            bytes[i + 2] = 0;
            bytes[i + 3] = 0;
          }
        }
      }
      pm.writeBufferToPixelsSync(buf);
    } catch (e) {
      // 失败时保持原图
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
    // 缩放期间浮块左上角跟随选区框左上角（PaintCanvasArea 同步 paint.selection.x/y）
    SelectionFloat.dx = paint.selection.x - SelectionFloat.srcX;
    SelectionFloat.dy = paint.selection.y - SelectionFloat.srcY;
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
    drawMove(ctx, paint.selection.pastePending ? null : source, SelectionFloat.sourceMask, pixels,
      paint.selection.active ? paint.selection.x : SelectionFloat.srcX + SelectionFloat.dx,
      paint.selection.active ? paint.selection.y : SelectionFloat.srcY + SelectionFloat.dy,
      SelectionFloat.dstW, SelectionFloat.dstH, SelectionFloat.rot, SelectionFloat.fillColor);
  }

  /** 若仍有浮动内容则落地（点击框外 / Esc / 切换工具 / 撤销重做前调用） */
  static commitIfActive(): boolean {
    if (!SelectionFloat.active) {
      return false;
    }
    return SelectionFloat.commit();
  }

  /** 提交变换（无实际变化则不产生历史）；调用方负责清理预览层 */
  static commit(dismiss: boolean = false): boolean {
    if (!SelectionFloat.active || SelectionFloat.image === null) {
      SelectionFloat.reset();
      return false;
    }
    // 渲染保留未裁切的坐标和尺寸（包括负坐标），只有落地后的选框取画布交集。
    const dx = paint.selection.active ? paint.selection.x - SelectionFloat.srcX : SelectionFloat.dx;
    const dy = paint.selection.active ? paint.selection.y - SelectionFloat.srcY : SelectionFloat.dy;
    const moved = dx !== 0 || dy !== 0
      || SelectionFloat.dstW !== SelectionFloat.srcW || SelectionFloat.dstH !== SelectionFloat.srcH
      || SelectionFloat.rot !== 0;
    const paste = paint.selection.pastePending;
    if (paste || moved) {
      const target = dismiss ? new SelectionSnapshot(0, 0, 0, 0, []) : SelectionSnapshot.capture().clippedToCanvas();
      const command = new MoveSelectionCommand(SelectionFloat.image, SelectionFloat.sourceMask,
        SelectionFloat.selSnap ?? SelectionSnapshot.capture(), target,
        SelectionFloat.srcX + dx, SelectionFloat.srcY + dy,
        SelectionFloat.dstW, SelectionFloat.dstH, SelectionFloat.rot, SelectionFloat.fillColor, paste);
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
    const pasted = paint.selection.pastePending;
    SelectionFloat.reset();
    if (source !== null) {
      source.restore();
      if (pasted) { paint.selection.pastePending = false; }
    }
  }

  private static reset(): void {
    SelectionFloat.active = false;
    if (!SelectionFloat.borrowed) { SelectionFloat.image?.release().catch(() => {}); }
    SelectionFloat.borrowed = false;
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
    paint.selection.pastePending = false;
  }

  private static maskToSelection(pm: image.PixelMap, sel: SelectionSnapshot, fillColor: string): image.PixelMap | null {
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
      const mask = buildSourcePatch(new Uint8Array(buf), rowBytes, pw, ph, sel, fillColor);
      pm.writeBufferToPixelsSync(buf);
      return image.createPixelMapFromPixelsSync(mask.buffer, {
        size: size, srcPixelFormat: image.PixelMapFormat.RGBA_8888
      });
    } catch (_e) {
      return null;
    }
  }
}
