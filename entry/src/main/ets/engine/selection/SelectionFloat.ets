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