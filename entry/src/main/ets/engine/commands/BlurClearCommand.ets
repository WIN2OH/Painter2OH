import { LayerPixelCommand } from '../layers/LayerPixelCommand';
import { DocumentBitmap } from '../render/DocumentBitmap';
import { history } from '../PaintCommand';

/** Applies one feathered blur replacement to the active layer; undo uses layer replay. */
export class BlurClearCommand extends LayerPixelCommand {
  private readonly pixels: ImageData;

  constructor(pixels: ImageData) {
    super();
    this.pixels = pixels;
    this.label = 'blur-clear-region';
  }

  paintPixels(): void {
    const ctx = DocumentBitmap.contextFor(this.layerId);
    if (ctx === null) { return; }
    ctx.save();
    try {
      ctx.setTransform(1, 0, 0, 1, 0, 0);
      ctx.putImageData(this.pixels, 0, 0);
    } finally {
      ctx.restore();
    }
    DocumentBitmap.invalidate(this.layerId);
  }

  revert(): void {
    history.needsReplay = true;
  }
}
