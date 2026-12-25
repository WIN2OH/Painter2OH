import { PaintCommand } from '../PaintCommand';
import { DocumentBitmap } from '../render/DocumentBitmap';
import { layers } from './LayerState';

/** 重放只切换渲染目标，不改变面板选中项；已删除的层不参与重放。 */
export abstract class LayerPixelCommand extends PaintCommand {
  readonly layerId: number = layers.activeId;

  abstract paintPixels(): void;

  replayLayerPixels(): void {
    this.paintPixels();
  }

  apply(): void {
    this.renderOnTarget(false);
  }

  replayPixels(): void {
    this.renderOnTarget(true);
  }

  private renderOnTarget(replay: boolean): void {
    if (layers.indexOf(this.layerId) < 0) { return; }
    if (DocumentBitmap.contextFor(this.layerId) === null) {
      DocumentBitmap.ensure();
    }
    DocumentBitmap.bind(this.layerId);
    try {
      if (replay) {
        this.replayLayerPixels();
      } else {
        this.paintPixels();
      }
      DocumentBitmap.invalidate(this.layerId);
    } finally {
      DocumentBitmap.bind(layers.activeId);
    }
  }
}
