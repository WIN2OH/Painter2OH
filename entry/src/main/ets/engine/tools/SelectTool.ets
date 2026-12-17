/**
 * 选择工具（矩形 + 自由格式）：
 * - 拖拽框选（矩形）/ 按住描边（自由格式）：拖动过程中只画选框（无句柄），松开后显示句柄/旋转按钮；
 * - 选框内按下拖动 = 移动选区内容（像素）：首次移动才捕获像素（浮动选区），松开提交为可撤销命令；
 *   掩码判定按 SelectionMask（自由格式 / 反向选择只搬运真正选中的像素）；
 * - 框外按下 = 取消旧选区并重新框选；框外单击/Esc 取消选区。
 * 选区状态在 paint.selectionActive/selX/selY/selW/selH/selPath/selInverted，覆盖层见 view/SelectionOverlay.ets。
 */
import { ToolEvent, ToolHandler } from './ToolRegistry';
import { paint } from '../../model/PaintModel';
import { SelectionFloat } from '../selection/SelectionFloat';
import { SelectionMask } from '../selection/SelectionMask';
import { Preview } from '../render/Preview';

/** 按下点是否落在当前选区内（矩形/自由格式/反向都按掩码判定） */
function insideSelection(x: number, y: number): boolean {
  return SelectionMask.contains(x, y);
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

  onDown(ev: ToolEvent): void {
    if (insideSelection(ev.x, ev.y)) {
      this.moving = true;
      this.dragging = false;
      this.freeDrawing = false;
      this.floating = false;
      this.frameOnly = false;
      this.moveOffX = ev.x - paint.selX;
      this.moveOffY = ev.y - paint.selY;
      return;
    }
    this.moving = false;
    // 框外按下：先把浮动的选区内容落地，再取消旧选区、开始新框选/描边
    SelectionFloat.commitIfActive();
    paint.clearSelection();
    paint.selDrafting = true;
    this.x0 = ev.x;
    this.y0 = ev.y;
    if (paint.selectionMode === 1) {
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
      // 目标位置先夹到画布内（与 paint.moveSelectionTo 同一规则），选框与内容共用同一个点：
      // 否则越界拖动时选框停在边缘、内容继续跟手，两者错位（用户实测：内容跑到选框外）。
      paint.selMoving = true;
      const cx = Math.max(0, Math.min(paint.canvasW - paint.selW, Math.floor(nx)));
      const cy = Math.max(0, Math.min(paint.canvasH - paint.selH, Math.floor(ny)));
      if (this.floating) {
        SelectionFloat.moveTo(cx, cy);
      }
      paint.moveSelectionTo(cx, cy);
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
      // 采样间距 ≥ 1 像素才记录（避免顶点爆炸）。
      // 注意：拖动中只更新包围盒虚线，**不写 paint.selPath**——每帧给 @Trace 数组赋值会
      // 触发覆盖层整体重绘并中断正在进行的手势；顶点在抬手时一次性提交。
      if (Math.abs(ev.x - lx) + Math.abs(ev.y - ly) >= 1) {
        this.pathPts.push(ev.x, ev.y);
        paint.setSelectionRect(Math.min(this.x0, ev.x), Math.min(this.y0, ev.y),
          Math.abs(ev.x - this.x0), Math.abs(ev.y - this.y0));
      }
      return;
    }
    if (!this.dragging) {
      return;
    }
    // 拖拽中实时预览选区（小于 2×2 像素时 setSelectionRect 会自动清空）
    paint.setSelectionRect(this.x0, this.y0, ev.x - this.x0, ev.y - this.y0);
  }

  onUp(ev: ToolEvent): void {
    if (this.moving) {
      // 松手**不提交**：选区内容继续浮动（原版行为）——只有放下时才落地，
      // 这样反复拖动只保留最初抬起处的空白，不会每拖一次留一个白洞。
      if (this.floating) {
        SelectionFloat.moveTo(paint.selX, paint.selY);
      }
      this.moving = false;
      this.floating = false;
      this.frameOnly = false;
      // 拖动结束：恢复手柄显示
      paint.selMoving = false;
      SelectionFloat.transforming = false;
      // 浮动内容继续显示（松手不提交、也不清预览），放下时才落地
      Preview.render();
      return;
    }
    if (this.freeDrawing) {
      this.freeDrawing = false;
      // 松手收口：把抬手点补进顶点（拖动中只采样了 move 事件），再形成自由格式选区
      if (ev !== null) {
        const n = this.pathPts.length;
        if (n < 2 || Math.abs(ev.x - this.pathPts[n - 2]) + Math.abs(ev.y - this.pathPts[n - 1]) > 0) {
          this.pathPts.push(ev.x, ev.y);
        }
      }
      paint.setFreeSelection(this.pathPts);
      paint.selDrafting = false;
      this.pathPts = [];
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
      // 点击框外 = 放下浮动内容（提交）并取消选区
      SelectionFloat.commitIfActive();
      paint.clearSelection();
      Preview.render();
    }
  }
}
