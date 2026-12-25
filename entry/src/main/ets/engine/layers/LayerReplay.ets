import { history, PaintCommand } from '../PaintCommand';
import { DocumentTransformCommand } from '../commands/DocumentTransformCommand';
import { DocumentBitmap } from '../render/DocumentBitmap';
import { layers } from './LayerState';

/** 结构命令的 apply/revert 已恢复当前层序；这里只还原仍存在的各层像素。 */
export function replayLayers(): void {
  DocumentBitmap.ensure();
  for (const layer of layers.items) {
    const ctx = DocumentBitmap.contextFor(layer.id);
    if (ctx === null) { continue; }
    const d = DocumentBitmap.density;
    ctx.setTransform(1 / d, 0, 0, 1 / d, 0, 0);
    ctx.clearRect(0, 0, DocumentBitmap.docW, DocumentBitmap.docH);
    DocumentBitmap.invalidate(layer.id);
  }
  let start = 0;
  for (let i = history.undoStack.length - 1; i >= 0; i--) {
    if (history.undoStack[i] instanceof DocumentTransformCommand) {
      start = i;
      break;
    }
  }
  for (let i = start; i < history.undoStack.length; i++) {
    (history.undoStack[i] as PaintCommand).replayPixels();
  }
  DocumentBitmap.bind(layers.activeId);
}
