/**
 * 选区操作命令与入口（选择工具菜单用）：
 * - DeleteSelectionCommand：删除选区内容（按选区掩码填白，可撤销 → revert 走全量重放）
 * - selectAllPixels：全选（Ctrl+A）
 * - invertSelection：反向选择（菜单项）
 * - deleteSelectionContent：删除当前选区内容
 * 架构守则：新操作 = 新命令类 implement apply/revert，不改 CommandHistory。
 */
import { history, PaintCommand, RenderContext } from '../PaintCommand';
import { paint } from '../../model/PaintModel';
import { PaintTool } from '../../model/PaintTypes';
import { DocumentBitmap } from '../render/DocumentBitmap';
import { Preview } from '../render/Preview';
import { SelectionFloat } from './SelectionFloat';
import { SelectionMask, SelectionSnapshot } from './SelectionMask';
import { ToolRegistry } from '../tools/ToolRegistry';
import { BlurClearSession } from '../image/BlurClearSession';
import { LayerPixelCommand } from '../layers/LayerPixelCommand';

class ChangeSelectionCommand extends PaintCommand {
  readonly modifiesDocument: boolean = false;
  private readonly before: SelectionSnapshot;
  private readonly after: SelectionSnapshot;

  constructor(before: SelectionSnapshot, after: SelectionSnapshot) {
    super();
    this.before = before;
    this.after = after;
    this.label = 'change-selection';
  }

  apply(): void { this.after.restore(); }
  revert(): void { this.before.restore(); }
  replayPixels(): void { }
}

/** 手势已经更新实时选框，只把收口后的最终几何入栈。 */
export function recordSelectionChange(before: SelectionSnapshot): void {
  const after = SelectionSnapshot.capture();
  if (!before.equals(after)) {
    history.commitRendered(new ChangeSelectionCommand(before, after));
  }
}

export function settleSelection(): void {
  if (SelectionFloat.active) {
    SelectionFloat.commit(paint.selection.pastePending);
    Preview.render();
  }
}

export function deselect(): void {
  if (paint.selection.pastePending) {
    // 粘贴和撤掉浮框是同一步操作，不额外记录一次纯选框变化。
    SelectionFloat.commit(true);
    Preview.render();
    return;
  }
  settleSelection();
  const before = SelectionSnapshot.capture();
  paint.selection.clearSelection();
  recordSelectionChange(before);
}

export function switchPaintTool(tool: PaintTool): void {
  if (paint.blurClearMode && tool !== PaintTool.Eraser) {
    BlurClearSession.cancel();
    paint.blurClearMode = false;
    paint.blurClearSubtract = false;
  }
  if (paint.tool === PaintTool.Select && tool !== PaintTool.Select) {
    deselect();
  }
  // 形状工具切走时收口正在绘制的多边形（原版行为：切换工具即应用）。
  ToolRegistry.handlerOf(paint.tool).onDeactivate();
  paint.setTool(tool);
}

/** 橡皮与 Copilot 共用入口，重复进入保留尚未应用的蒙版。 */
export function enterBlurClear(): void {
  if (paint.tool !== PaintTool.Eraser) {
    switchPaintTool(PaintTool.Eraser);
  }
  if (paint.blurClearMode) { return; }
  paint.blurClearMode = true;
  paint.blurClearSubtract = false;
  BlurClearSession.cancel();
  Preview.clear();
}

/** 工具栏与快捷键使用同一入口，未落地的变换先入栈再撤销。 */
export function stepEditHistory(redo: boolean): void {
  if (paint.selection.pastePending) {
    if (!redo) { SelectionFloat.cancelTransform(); Preview.render(); }
    return;
  }
  settleSelection();
  if (redo) {
    history.redo();
  } else {
    history.undo();
  }
}

/** 删除选区内容：按掩码把选中像素填白（矩形/自由格式/反向共用同一路径） */
export class DeleteSelectionCommand extends LayerPixelCommand {
  private readonly sel: SelectionSnapshot;

  constructor(sel: SelectionSnapshot) {
    super();
    this.sel = sel;
    this.label = 'delete-selection';
  }

  apply(): void {
    super.apply();
    this.sel.restore();
  }

  /** 清成透明像素：分层文档里删除 = 露出下面的层（而不是填白）。 */
  paintPixels(): void {
    const rc = RenderContext.instance;
    if (rc.ctx === null) {
      return;
    }
    const d = DocumentBitmap.density > 0 ? DocumentBitmap.density : 1;
    const docW = Math.max(1, Math.round(paint.document.canvasW));
    const docH = Math.max(1, Math.round(paint.document.canvasH));
    let img: ImageData;
    try {
      img = rc.ctx.getImageData(0, 0, docW / d, docH / d);
    } catch (e) {
      return;
    }
    const w = img.width;
    const h = img.height;
    const data = img.data;
    // 选区快照的包围盒始终是实际范围；反向选择已转换成补集范围。
    const x0 = Math.max(0, this.sel.x);
    const y0 = Math.max(0, this.sel.y);
    const x1 = Math.min(docW, this.sel.x + this.sel.w);
    const y1 = Math.min(docH, this.sel.y + this.sel.h);
    for (let y = y0; y < y1; y++) {
      const iy = Math.floor(y * h / docH);
      for (let x = x0; x < x1; x++) {
        if (!SelectionMask.hit(this.sel, x, y)) {
          continue;
        }
        const ix = Math.floor(x * w / docW);
        const i = (iy * w + ix) * 4;
        data[i] = 0;
        data[i + 1] = 0;
        data[i + 2] = 0;
        data[i + 3] = 0;
      }
    }
    rc.ctx.save();
    try {
      rc.ctx.setTransform(1, 0, 0, 1, 0, 0);
      rc.ctx.putImageData(img, 0, 0);
    } finally {
      rc.ctx.restore();
    }
  }

  revert(): void {
    this.sel.restore();
    history.needsReplay = true;
  }
}

/** 全选：切到选择工具并覆盖整个画布（Ctrl+A / 菜单「全选」） */
export function selectAllPixels(): void {
  settleSelection();
  const before = SelectionSnapshot.capture();
  paint.setTool(PaintTool.Select);
  paint.selection.mode = 0;
  paint.selection.setSelectionRect(0, 0, paint.document.canvasW, paint.document.canvasH);
  recordSelectionChange(before);
}

/** 反向选择：把当前选区实际换成画布内的补集（动作本身可撤销，不保留开关状态）。 */
export function invertSelection(): void {
  if (!paint.selection.active) {
    return;
  }
  settleSelection();
  const before = SelectionSnapshot.capture();
  const after = before.complement();
  after.restore();
  recordSelectionChange(before);
}

/** 删除选区内容（历史命令；选区框保留，可继续删除/撤销） */
export function deleteSelectionContent(): void {
  if (paint.selection.pastePending) {
    SelectionFloat.cancelTransform();
    Preview.render();
    return;
  }
  settleSelection();
  if (!paint.selection.active || paint.selection.w <= 0 || paint.selection.h <= 0) {
    return;
  }
  history.execute(new DeleteSelectionCommand(SelectionSnapshot.capture()));
}
