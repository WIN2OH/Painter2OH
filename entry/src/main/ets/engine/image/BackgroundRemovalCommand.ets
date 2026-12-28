import { history } from '../PaintCommand';
import { image } from '@kit.ImageKit';
import { LayerPixelCommand } from '../layers/LayerPixelCommand';
import { DocumentBitmap } from '../render/DocumentBitmap';
import { SelectionMask, SelectionSnapshot } from '../selection/SelectionMask';

/** One-layer foreground replacement; undo/redo use normal document replay. */
export class BackgroundRemovalCommand extends LayerPixelCommand {
  private readonly foreground: image.PixelMap;
  private readonly x: number;
  private readonly y: number;
  private readonly w: number;
  private readonly h: number;
  private readonly selection: SelectionSnapshot | null;

  constructor(foreground: image.PixelMap, x: number, y: number, w: number, h: number,
    selection: SelectionSnapshot | null) {
    super();
    this.foreground = foreground;
    this.x = x;
    this.y = y;
    this.w = w;
    this.h = h;
    this.selection = selection;
    this.label = 'remove-background';
  }

  paintPixels(): void {
    const ctx = DocumentBitmap.ctx;
    if (ctx === null) { return; }
    ctx.save();
    try {
      if (this.selection !== null) {
        ctx.beginPath();
        if (this.selection.raster && this.selection.rowOffsets.length > 1) {
          for (let row = 0; row < this.selection.h; row++) {
            const start = this.selection.rowOffsets[row];
            const end = this.selection.rowOffsets[row + 1];
            for (let i = start; i + 1 < end; i += 2) {
              const left = this.selection.runs[i];
              const right = this.selection.runs[i + 1];
              ctx.rect(this.selection.x + left, this.selection.y + row, right - left, 1);
            }
          }
        } else {
          SelectionMask.buildPath(ctx, this.selection);
        }
        ctx.clip();
      }
      ctx.clearRect(this.x, this.y, this.w, this.h);
      ctx.drawImage(this.foreground, this.x, this.y, this.w, this.h);
    } finally {
      ctx.restore();
    }
    DocumentBitmap.invalidate(this.layerId);
  }

  revert(): void {
    history.needsReplay = true;
  }
}
