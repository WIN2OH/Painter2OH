/**
 * 文档级图像变换命令（裁剪 / 翻转 / 旋转 / 重设大小与倾斜共用）。
 *
 * 变换结果是**一整幅 ImageData**（新尺寸、文档像素 1:1）。apply 时重建文档位图后
 * 用 `putImageData` 1:1 写回——这条通道与油漆桶填充同源，避免 drawImage 在
 * OffscreenCanvas 上出现的空白/缩放语义问题。replayAll 从「最后一个本类命令」开始重放。
 */
import { history, PaintCommand } from '../PaintCommand';
import { paint } from '../../model/PaintModel';
import { DocumentBitmap } from '../render/DocumentBitmap';
import { CanvasSizeStore } from '../persist/CanvasSizeStore';
import { SelectionSnapshot } from '../selection/SelectionMask';
import { layers } from '../layers/LayerState';

export class DocumentTransformCommand extends PaintCommand {
  /** 变换后的整幅文档像素 */
  private readonly layerIds: number[];
  private readonly pixels: ImageData[];
  private readonly oldW: number;
  private readonly oldH: number;
  private readonly newW: number;
  private readonly newH: number;
  private readonly selectionBefore: SelectionSnapshot;

  constructor(layerIds: number[], pixels: ImageData[], oldW: number, oldH: number, newW: number, newH: number, label: string) {
    super();
    this.layerIds = layerIds;
    this.pixels = pixels;
    this.oldW = oldW;
    this.oldH = oldH;
    this.newW = newW;
    this.newH = newH;
    this.selectionBefore = SelectionSnapshot.capture();
    this.label = label;
  }

  apply(): void {
    paint.canvasW = this.newW;
    paint.canvasH = this.newH;
    paint.selection.clearSelection();
    CanvasSizeStore.save(undefined, this.newW, this.newH);
    // 尺寸变化 → 重建空文档位图，再 1:1 写回像素
    DocumentBitmap.ensure();
    this.replayPixels();
  }

  /** 历史重绘仅写像素，不重置后续修改过的文档尺寸。 */
  replayPixels(): void {
    for (let i = 0; i < this.layerIds.length; i++) {
      const id = this.layerIds[i];
      const ctx = DocumentBitmap.contextFor(id);
      if (ctx === null) { continue; }
      ctx.save();
      try {
        ctx.clearRect(0, 0, DocumentBitmap.docW, DocumentBitmap.docH);
        ctx.setTransform(1, 0, 0, 1, 0, 0);
        ctx.putImageData(this.pixels[i], 0, 0);
        DocumentBitmap.invalidate(id);
      } finally {
        ctx.restore();
      }
    }
    DocumentBitmap.bind(layers.activeId);
  }

  revert(): void {
    paint.canvasW = this.oldW;
    paint.canvasH = this.oldH;
    this.selectionBefore.restore();
    CanvasSizeStore.save(undefined, this.oldW, this.oldH);
    history.needsReplay = true;
  }
}
