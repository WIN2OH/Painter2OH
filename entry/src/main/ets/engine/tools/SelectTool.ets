/**
 * 选择工具（矩形选区）：
 * - 拖拽框选：拖动过程中只画虚线框（无句柄），松开后显示句柄/旋转按钮；
 * - 框内按下拖动 = 移动选区内容（像素）：首次移动才捕获像素（浮动选区），松开提交为可撤销命令；
 * - 框外按下 = 取消旧选区并重新框选；框外单击/Esc 取消选区。
 * 选区状态在 paint.selectionActive/selX/selY/selW/selH，覆盖层见 view/SelectionOverlay.ets。
 */
import { ToolEvent, ToolHandler } from './ToolRegistry';
import { paint } from '../../model/PaintModel';
import { SelectionFloat } from '../selection/SelectionFloat';
import { Preview } from '../render/Preview';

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
  /** 在选区内按下：拖动移动选区内容 */
  private moving: boolean = false;
  private moveOffX: number = 0;
  private moveOffY: number = 0;
  /** 本次移动是否已开始浮动（首次移动时创建） */
  private floating: boolean = false;
  /** 像素捕获失败时只移动选框框 */
  private frameOnly: boolean = false;

  onDown(ev: ToolEvent): void {
    if (insideSelection(ev.x, ev.y)) {
      this.moving = true;
      this.dragging = false;
      this.floating = false;
      this.frameOnly = false;
      this.moveOffX = ev.x - paint.selX;
      this.moveOffY = ev.y - paint.selY;
      return;
    }
    this.moving = false;
    this.dragging = true;
    // 框外按下：旧选区立即取消，开始新框选（拖动中不显示句柄）
    paint.clearSelection();
    paint.selDrafting = true;
    this.x0 = ev.x;
    this.y0 = ev.y;
  }

  onMove(ev: ToolEvent): void {
    if (this.moving) {
      const nx = ev.x - this.moveOffX;
      const ny = ev.y - this.moveOffY;
      if (!this.floating && !this.frameOnly) {
        // 首次移动才捕获像素（单击/微动不做内存拷贝）
        this.floating = SelectionFloat.begin();
        if (!this.floating) {
          this.frameOnly = true;
        }
      }
      if (this.floating) {
        SelectionFloat.moveTo(nx, ny);
      }
      paint.moveSelectionTo(nx, ny);
      Preview.render();
      return;
    }
    if (!this.dragging) {
      return;
    }
    // 拖拽中实时预览选区（小于 2×2 像素时 setSelectionRect 会自动清空）
    paint.setSelectionRect(this.x0, this.y0, ev.x - this.x0, ev.y - this.y0);
  }

  onUp(_ev: ToolEvent): void {
    if (this.moving) {
      if (this.floating) {
        SelectionFloat.commit();
      }
      this.moving = false;
      this.floating = false;
      this.frameOnly = false;
      Preview.clear();
      return;
    }
    if (this.dragging) {
      this.dragging = false;
      // 框选结束：显示句柄/旋转按钮
      paint.selDrafting = false;
    }
  }

  /** 单击（未达拖拽阈值）：框外单击取消选区（原版行为） */
  onClick(ev: ToolEvent): void {
    if (!insideSelection(ev.x, ev.y)) {
      paint.clearSelection();
    }
  }
}
