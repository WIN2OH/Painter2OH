/**
 * 浮动选区（移动选区内容）：把选区内的像素「抬起」，拖动期间由预览层绘制
 * 「原位白色底色 + 目标位置像素图」，松开时以 MoveSelectionCommand 提交（可撤销）。
 * 仅在拖动期间存在：按下选区内不立即捕获像素，首次移动才 getPixelMap（避免单击也做内存拷贝）。
 * 渲染由 Preview.render 追加调用（本文件不依赖 Preview，避免循环导入）。
 */
import { image } from '@kit.ImageKit';
import { history, PaintCommand, RenderContext } from '../PaintCommand';
import { paint } from '../../model/PaintModel';

/** 移动选区内容的可撤销命令：原位填白 + 目标位置还原像素图 */
export class MoveSelectionCommand extends PaintCommand {
  private readonly image: image.PixelMap;
  private readonly sx: number;
  private readonly sy: number;
  private readonly sw: number;
  private readonly sh: number;
  private readonly dx: number;
  private readonly dy: number;

  constructor(img: image.PixelMap, sx: number, sy: number, sw: number, sh: number, dx: number, dy: number) {
    super();
    this.image = img;
    this.sx = sx;
    this.sy = sy;
    this.sw = sw;
    this.sh = sh;
    this.dx = dx;
    this.dy = dy;
    this.label = 'move-selection';
  }

  apply(): void {
    const rc = RenderContext.instance;
    if (rc.ctx === null) {
      return;
    }
    // 原位清空（画布底色白）+ 目标位置绘制
    rc.ctx.fillStyle = '#FFFFFF';
    rc.ctx.fillRect(this.sx, this.sy, this.sw, this.sh);
    rc.ctx.drawImage(this.image, this.dx, this.dy, this.sw, this.sh);
  }

  revert(): void {
    history.needsReplay = true;
  }
}

/** 当前拖动的浮动选区（静止时 active=false） */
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

  /** 抬起当前选区像素；失败返回 false（此时退化为只移动选框框） */
  static begin(): boolean {
    if (!paint.selectionActive || paint.selW <= 0 || paint.selH <= 0) {
      return false;
    }
    const rc = RenderContext.instance;
    if (rc.ctx === null) {
      return false;
    }
    const z = paint.zoom / 100;
    const sx = paint.selX;
    const sy = paint.selY;
    const sw = paint.selW;
    const sh = paint.selH;
    try {
      // getPixelMap 使用画布 vp 坐标（不受画布变换影响），按当前缩放折算
      const pm = rc.ctx.getPixelMap(sx * z, sy * z, sw * z, sh * z);
      // 画布像素本身是透明底（白色来自组件背景）。默认「不透明选择」= 把选区合成到白底上，
      // 移动时连同白色背景一起搬运（会遮挡下层内容）；开启「透明选择」则保留原始透明像素。
      if (!paint.transparentSelection) {
        SelectionFloat.flattenToWhite(pm);
      }
      SelectionFloat.image = pm;
      SelectionFloat.srcX = sx;
      SelectionFloat.srcY = sy;
      SelectionFloat.srcW = sw;
      SelectionFloat.srcH = sh;
      SelectionFloat.dx = 0;
      SelectionFloat.dy = 0;
      SelectionFloat.active = true;
      return true;
    } catch (e) {
      SelectionFloat.image = null;
      SelectionFloat.active = false;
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

  /**
   * 不透明选择：把 PixelMap 合成到白色背景（alpha 全部置 255）。
   * 画布 getPixelMap 的背景是透明像素，不处理的话移动选区会天然「透明」；
   * 原版默认行为是连同白色背景一起搬运 → 这里按 alpha over white 展平。
   * 仅处理 4 字节/像素格式（RGBA/BGRA），其他格式保持原图。
   */
  private static flattenToWhite(pm: image.PixelMap): void {
    try {
      const info = pm.getImageInfoSync();
      const w = info.size.width;
      const h = info.size.height;
      const rowBytes = pm.getBytesNumberPerRow();
      const total = pm.getPixelBytesNumber();
      if (w <= 0 || h <= 0 || rowBytes <= 0 || total <= 0) {
        return;
      }
      const bpp = Math.round(rowBytes / w);
      if (bpp !== 4) {
        return;
      }
      const buf = new ArrayBuffer(total);
      pm.readPixelsToBufferSync(buf);
      const bytes = new Uint8Array(buf);
      for (let y = 0; y < h; y++) {
        const row = y * rowBytes;
        for (let x = 0; x < w; x++) {
          const i = row + x * 4;
          const a = bytes[i + 3];
          if (a < 255) {
            // 预乘/直通 alpha 两种布局下都等价于 src over white
            const inv = 255 - a;
            bytes[i] = Math.min(255, bytes[i] + inv);
            bytes[i + 1] = Math.min(255, bytes[i + 1] + inv);
            bytes[i + 2] = Math.min(255, bytes[i + 2] + inv);
            bytes[i + 3] = 255;
          }
        }
      }
      pm.writeBufferToPixelsSync(buf);
    } catch (_e) {
      // 读取/写入失败时保留原图（退化为透明搬运）
    }
  }

  /** 预览层绘制：原位白底 + 目标位置像素图（ctx 已带缩放变换） */
  static renderPreview(ctx: CanvasRenderer): void {
    if (!SelectionFloat.active || SelectionFloat.image === null) {
      return;
    }
    ctx.fillStyle = '#FFFFFF';
    ctx.fillRect(SelectionFloat.srcX, SelectionFloat.srcY, SelectionFloat.srcW, SelectionFloat.srcH);
    ctx.drawImage(SelectionFloat.image, SelectionFloat.srcX + SelectionFloat.dx, SelectionFloat.srcY + SelectionFloat.dy, SelectionFloat.srcW, SelectionFloat.srcH);
  }

  /** 提交移动（无位移则不产生历史）；调用方负责清理预览层 */
  static commit(): boolean {
    if (!SelectionFloat.active || SelectionFloat.image === null) {
      SelectionFloat.reset();
      return false;
    }
    const moved = SelectionFloat.dx !== 0 || SelectionFloat.dy !== 0;
    if (moved) {
      history.execute(new MoveSelectionCommand(
        SelectionFloat.image, SelectionFloat.srcX, SelectionFloat.srcY, SelectionFloat.srcW, SelectionFloat.srcH,
        SelectionFloat.srcX + SelectionFloat.dx, SelectionFloat.srcY + SelectionFloat.dy));
    }
    SelectionFloat.reset();
    return moved;
  }

  /** 放弃移动（未提交，画布像素未变，只需清预览） */
  static cancel(): void {
    SelectionFloat.reset();
  }

  private static reset(): void {
    SelectionFloat.active = false;
    SelectionFloat.image = null;
    SelectionFloat.dx = 0;
    SelectionFloat.dy = 0;
  }
}