/**
 * 选择工具（矩形 + 自由格式）：
 * - 拖动时矩形显示选框，自由格式显示已描过的轮廓；松开后显示句柄/旋转按钮；
 * - 选框内按下拖动 = 移动选区内容（像素）：首次移动才捕获像素（浮动选区），松开提交为可撤销命令；
 *   掩码判定按 SelectionMask（自由格式 / 反向选择只搬运真正选中的像素）；
 * - 框外按下 = 取消旧选区并重新框选；框外单击/Esc 取消选区。
 * 选区状态在 paint.selection（active/x/y/w/h/path/raster），覆盖层见 view/SelectionOverlay.ets。
 */
import { ToolEvent, ToolHandler } from './ToolRegistry';
import { paint } from '../../model/PaintModel';
import { SelectionFloat } from '../selection/SelectionFloat';
import { SelectionMask, SelectionSnapshot } from '../selection/SelectionMask';
import { deselect, recordSelectionChange, settleSelection } from '../selection/SelectionCommands';
import { Preview } from '../render/Preview';

/** 按下点是否落在当前选区内（矩形/自由格式/反向都按掩码判定） */
function insideSelection(x: number, y: number): boolean {
  return SelectionMask.contains(x, y);
}

/** 反选补集的包围盒内按下也按拖动选区处理（孔洞区域不应把操作变成新建选区）。 */
function insideRasterBounds(x: number, y: number): boolean {
  return paint.selection.active && paint.selection.raster && paint.selection.w > 0 && paint.selection.h > 0
    && x >= paint.selection.x && x < paint.selection.x + paint.selection.w
    && y >= paint.selection.y && y < paint.selection.y + paint.selection.h;
}

export class SelectTool extends ToolHandler {
  private x0: number = 0;
  private y0: number = 0;
  /** 正在框选新选区（矩形） */
  private dragging: boolean = false;
  /** 正在描边（自由格式） */
  private freeDrawing: boolean = false;
  /** 自由格式顶点（扁平 x,y，文档坐标） */
  private pathPts: number[] = [];
  /** 在选区内按下：拖动移动选区内容 */
  private moving: boolean = false;
  private moveOffX: number = 0;
  private moveOffY: number = 0;
  /** 本次移动是否已开始浮动（首次移动时创建） */
  private floating: boolean = false;
  /** 像素捕获失败时只移动选框框 */
  private frameOnly: boolean = false;
  private before: SelectionSnapshot = SelectionSnapshot.capture();

  onDown(ev: ToolEvent): void {
    if (insideSelection(ev.x, ev.y) || insideRasterBounds(ev.x, ev.y)) {
      this.moving = true;
      this.dragging = false;
      this.freeDrawing = false;
      this.floating = false;
      this.frameOnly = false;
      this.before = SelectionSnapshot.capture();
      this.moveOffX = ev.x - paint.selection.x;
      this.moveOffY = ev.y - paint.selection.y;
      return;
    }
    this.moving = false;
    // 框外按下：先把浮动的选区内容落地，再取消旧选区、开始新框选/描边
    settleSelection();
    this.before = SelectionSnapshot.capture();
    paint.selection.clearSelection();
    paint.selection.drafting = true;
    this.x0 = ev.x;
    this.y0 = ev.y;
    if (paint.selection.mode === 1) {
      this.freeDrawing = true;
      this.dragging = false;
      this.pathPts = [ev.x, ev.y];
      return;
    }
    this.dragging = true;
    this.freeDrawing = false;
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
      // 浮块允许越界；像素捕获失败时没有可拖回的浮块，仅移动画布内选框。
      paint.selection.moving = true;
      paint.selection.moveSelectionTo(this.floating ? nx : Math.max(0, Math.min(paint.document.canvasW - paint.selection.w, nx)),
        this.floating ? ny : Math.max(0, Math.min(paint.document.canvasH - paint.selection.h, ny)));
      if (this.floating) {
        SelectionFloat.moveTo(paint.selection.x, paint.selection.y);
      }
      Preview.render();
      return;
    }
    if (this.freeDrawing) {
      const n = this.pathPts.length;
      if (n < 2) {
        return;
      }
      const lx = this.pathPts[n - 2];
      const ly = this.pathPts[n - 1];
      // 与最终选区使用相同的边界；放大时按屏幕间距采样，避免轮廓落后于指针。
      const x = Math.max(0, Math.min(paint.document.canvasW, ev.x));
      const y = Math.max(0, Math.min(paint.document.canvasH, ev.y));
      if (Math.abs(x - lx) + Math.abs(y - ly) >= Math.min(1, 100 / paint.viewport.zoom)) {
        this.pathPts.push(x, y);
        Preview.previewLasso(this.pathPts);
      }
      return;
    }
    if (!this.dragging) {
      return;
    }
    // 拖拽中实时预览选区（小于 2×2 像素时 setSelectionRect 会自动清空）
    paint.selection.setSelectionRect(this.x0, this.y0, ev.x - this.x0, ev.y - this.y0);
  }

  onUp(ev: ToolEvent): void {
    if (this.moving) {
      // 松手**不提交**：选区内容继续浮动（原版行为）——只有放下时才落地，
      // 这样反复拖动只保留最初抬起处的空白，不会每拖一次留一个白洞。
      if (this.floating) {
        SelectionFloat.moveTo(paint.selection.x, paint.selection.y);
      } else if (this.frameOnly) {
        recordSelectionChange(this.before);
      }
      this.moving = false;
      this.floating = false;
      this.frameOnly = false;
      // 拖动结束：恢复手柄显示
      paint.selection.moving = false;
      SelectionFloat.transforming = false;
      // 浮动内容继续显示（松手不提交、也不清预览），放下时才落地
      Preview.render();
      return;
    }
    if (this.freeDrawing) {
      this.freeDrawing = false;
      Preview.endLasso();
      // 松手收口：把抬手点补进顶点（拖动中只采样了 move 事件），再形成自由格式选区
      if (ev !== null) {
        const n = this.pathPts.length;
        if (n < 2 || Math.abs(ev.x - this.pathPts[n - 2]) + Math.abs(ev.y - this.pathPts[n - 1]) > 0) {
          this.pathPts.push(ev.x, ev.y);
        }
      }
      paint.selection.setFreeSelection(this.pathPts);
      paint.selection.drafting = false;
      this.pathPts = [];
      recordSelectionChange(this.before);
      return;
    }
    if (this.dragging) {
      this.dragging = false;
      // 框选结束：显示句柄/旋转按钮
      paint.selection.drafting = false;
      recordSelectionChange(this.before);
    }
  }

  /** 单击（未达拖拽阈值）：框外单击取消选区（原版行为） */
  onClick(ev: ToolEvent): void {
    if (!insideSelection(ev.x, ev.y)) {
      // 点击框外 = 放下浮动内容（提交）并取消选区
      deselect();
    }
  }
}
