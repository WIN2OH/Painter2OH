/** 选区级旋转/翻转命令：结果是一整幅文档像素，画布尺寸不变。 */
import { history, PaintCommand } from '../PaintCommand';
import { DocumentBitmap } from '../render/DocumentBitmap';
import { SelectionSnapshot } from '../selection/SelectionMask';

export class SelectionTransformCommand extends PaintCommand {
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
    this.replayPixels();
    this.after.restore();
  }

  replayPixels(): void {
    const ctx = DocumentBitmap.ctx;
    if (ctx === null) {
      return;
    }
    ctx.save();
    try {
      ctx.clearRect(0, 0, DocumentBitmap.docW, DocumentBitmap.docH);
      ctx.setTransform(1, 0, 0, 1, 0, 0);
      ctx.putImageData(this.pixels, 0, 0);
    } finally {
      ctx.restore();
    }
  }

  revert(): void {
    this.before.restore();
    history.needsReplay = true;
  }
}
