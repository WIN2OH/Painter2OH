/** Common layer edit guards and commit boundary for in-progress tool sessions. */
import { layers } from '../layers/LayerState';
import { DocumentBitmap } from '../render/DocumentBitmap';
import { paint } from '../../model/PaintModel';
import { commitEditingText } from './TextTool';
import { ToolRegistry } from './ToolRegistry';
import { PaintTool } from '../../model/PaintTypes';
import { ShapeTool } from './Freetools';
import { deselect } from '../selection/SelectionCommands';

/** Finish edits that still live in previews before changing the active layer. */
export function finishLayerEditing(): void {
  if (paint.selection.pastePending) { deselect(); }
  if (paint.textEditing) {
    commitEditingText();
  }
  const handler = ToolRegistry.handlerOf(PaintTool.Shape);
  if (handler instanceof ShapeTool) {
    handler.onDeactivate();
  }
}

/** Hidden active layers are read-only; notify once at each rejected interaction. */
export function canEditLayer(): boolean {
  if (layers.active.visible) {
    return true;
  }
  if (DocumentBitmap.ui !== null) {
    try {
      DocumentBitmap.ui.getPromptAction().showToast({ message: '隐藏的图层无法编辑。', duration: 2000 });
    } catch (e) {
    }
  }
  return false;
}
