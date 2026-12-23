/**
 * 选区操作命令与入口（选择工具菜单用）：
 * - DeleteSelectionCommand：删除选区内容（按选区掩码填白，可撤销 → revert 走全量重放）
 * - selectAllPixels：全选（Ctrl+A）
 * - invertSelection：反向选择（菜单项）
 * - deleteSelectionContent：删除当前选区内容
 * 架构守则：新操作 = 新命令类 implement apply/revert，不改 CommandHistory。
 */
import { history, PaintCommand, RenderContext } from '../PaintCommand';
import { paint, PaintTool } from '../../model/PaintModel';
import { DocumentBitmap } from '../render/DocumentBitmap';
import { Preview } from '../render/Preview';
import { SelectionFloat } from './SelectionFloat';
import { SelectionMask, SelectionSnapshot } from './SelectionMask';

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
    SelectionFloat.commit();
    Preview.render();
  }
}

export function deselect(): void {
  settleSelection();
  const before = SelectionSnapshot.capture();
  paint.clearSelection();
  recordSelectionChange(before);
}

export function switchPaintTool(tool: PaintTool): void {
  if (paint.tool === PaintTool.Select && tool !== PaintTool.Select) {
    deselect();
  }
  paint.setTool(tool);
}

/** 工具栏与快捷键使用同一入口，未落地的变换先入栈再撤销。 */
export function stepEditHistory(redo: boolean): void {
  settleSelection();
  if (redo) {
    history.redo();
  } else {
    history.undo();
  }
}

/** 删除选区内容：按掩码把选中像素填白（矩形/自由格式/反向共用同一路径） */
export class DeleteSelectionCommand extends PaintCommand {
  private readonly sel: SelectionSnapshot;

  constructor(sel: SelectionSnapshot) {
    super();
    this.sel = sel;
    this.label = 'delete-selection';
  }

  apply(): void {
    this.replayPixels();
    this.sel.restore();
  }

  replayPixels(): void {
    const rc = RenderContext.instance;
    if (rc.ctx === null) {
      return;
    }
    const d = DocumentBitmap.density > 0 ? DocumentBitmap.density : 1;
    const docW = Math.max(1, Math.round(paint.canvasW));
    const docH = Math.max(1, Math.round(paint.canvasH));
    let img: ImageData;
    try {
      img = rc.ctx.getImageData(0, 0, docW / d, docH / d);
    } catch (e) {
      return;
    }
    const w = img.width;
    const h = img.height;
    const data = img.data;
    // 只遍历选区包围盒（反向选择需要整幅，故按 inverted 决定范围）
    const x0 = this.sel.inverted ? 0 : Math.max(0, this.sel.x);
    const y0 = this.sel.inverted ? 0 : Math.max(0, this.sel.y);
    const x1 = this.sel.inverted ? docW : Math.min(docW, this.sel.x + this.sel.w);
    const y1 = this.sel.inverted ? docH : Math.min(docH, this.sel.y + this.sel.h);
    for (let y = y0; y < y1; y++) {
      const iy = Math.floor(y * h / docH);
      for (let x = x0; x < x1; x++) {
        if (!SelectionMask.hit(this.sel, x, y)) {
          continue;
        }
        const ix = Math.floor(x * w / docW);
        const i = (iy * w + ix) * 4;
        data[i] = 255;
        data[i + 1] = 255;
        data[i + 2] = 255;
        data[i + 3] = 255;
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
  paint.selectionMode = 0;
  paint.setSelectionRect(0, 0, paint.canvasW, paint.canvasH);
  recordSelectionChange(before);
}

/** 反向选择（菜单「反向选择」；无选区时无效） */
export function invertSelection(): void {
  settleSelection();
  const before = SelectionSnapshot.capture();
  paint.invertSelection();
  recordSelectionChange(before);
}

/** 删除选区内容（历史命令；选区框保留，可继续删除/撤销） */
export function deleteSelectionContent(): void {
  settleSelection();
  if (!paint.selectionActive || paint.selW <= 0 || paint.selH <= 0) {
    return;
  }
  history.execute(new DeleteSelectionCommand(SelectionSnapshot.capture()));
}
