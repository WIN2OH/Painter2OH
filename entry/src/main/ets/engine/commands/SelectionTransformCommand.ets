/** 选区级旋转/翻转命令：结果是一整幅文档像素，画布尺寸不变。 */
import { history } from '../PaintCommand';
import { LayerPixelCommand } from '../layers/LayerPixelCommand';
import { DocumentBitmap } from '../render/DocumentBitmap';
import { SelectionSnapshot } from '../selection/SelectionMask';

export class SelectionTransformCommand extends LayerPixelCommand {
  private readonly pixels: ImageData;
  private readonly before: SelectionSnapshot;
  private readonly after: SelectionSnapshot;

  constructor(pixels: ImageData, before: SelectionSnapshot, after: SelectionSnapshot, label: string) {
    super();
    this.pixels = pixels;
    this.before = before;
    this.after = after;
    this.label = label;
  }

  apply(): void {
    DocumentBitmap.ensure();
    super.apply();
    this.after.restore();
  }

  paintPixels(): void {
    const ctx = DocumentBitmap.ctx;
    if (ctx === null) {
      return;
    }
    ctx.save();
    try {
      ctx.clearRect(0, 0, DocumentBitmap.docW, DocumentBitmap.docH);
      ctx.setTransform(1, 0, 0, 1, 0, 0);
      ctx.putImageData(this.pixels, 0, 0);
      DocumentBitmap.invalidate(this.layerId);
    } finally {
      ctx.restore();
    }
  }

  revert(): void {
    this.before.restore();
    history.needsReplay = true;
  }
}
