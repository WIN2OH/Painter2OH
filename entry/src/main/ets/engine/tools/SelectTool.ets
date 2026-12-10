/**
 * 选择工具（矩形选区）：拖拽框选；点击画布空白处清除并重新开始；
 * 在已有选区内按下拖动 = 移动选区框（像素移动/裁剪等待后续功能）。
 * 选区状态在 paint.selectionActive/selX/selY/selW/selH，覆盖层见 view/SelectionOverlay.ets。
 */
import { ToolEvent, ToolHandler } from './ToolRegistry';
import { paint } from '../../model/PaintModel';

/** 按下点是否落在当前选区内 */
function insideSelection(x: number, y: number): boolean {
  return paint.selectionActive
    && x >= paint.selX && x <= paint.selX + paint.selW
    && y >= paint.selY && y <= paint.selY + paint.selH;
}

export class SelectTool extends ToolHandler {
  private x0: number = 0;
  private y0: number = 0;
  /** 正在框选新选区 */
  private dragging: boolean = false;
  /** 在选区内按下：移动选区框 */
  private moving: boolean = false;
  private moveOffX: number = 0;
  private moveOffY: number = 0;

  onDown(ev: ToolEvent): void {
    if (insideSelection(ev.x, ev.y)) {
      this.moving = true;
      this.dragging = false;
      this.moveOffX = ev.x - paint.selX;
      this.moveOffY = ev.y - paint.selY;
      return;
    }
    this.moving = false;
    this.dragging = true;
    // 框外按下：旧选区立即取消，开始新框选
    paint.clearSelection();
    this.x0 = ev.x;
    this.y0 = ev.y;
  }

  onMove(ev: ToolEvent): void {
    if (this.moving) {
      paint.moveSelectionTo(ev.x - this.moveOffX, ev.y - this.moveOffY);
      return;
    }
    if (!this.dragging) {
      return;
    }
    // 拖拽中实时预览选区（小于 2×2 像素时 setSelectionRect 会自动清空）
    paint.setSelectionRect(this.x0, this.y0, ev.x - this.x0, ev.y - this.y0);
  }

  onUp(_ev: ToolEvent): void {
    this.moving = false;
    this.dragging = false;
  }

  /** 单击（未达拖拽阈值）：框外单击取消选区（原版行为） */
  onClick(ev: ToolEvent): void {
    if (!insideSelection(ev.x, ev.y)) {
      paint.clearSelection();
    }
  }
}