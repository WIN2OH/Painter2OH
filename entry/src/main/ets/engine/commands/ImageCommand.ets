/**
 * 图片命令：把一张已解码的 PixelMap 画到画布（打开图片 = 全画布；导入 = 叠加）。
 * 撤销沿用「置 needsReplay 全量重放」语义（与 StrokeCommand 一致）：
 * 像素内容本身保存在命令里，重放时重新 drawImage，不改画布位图。
 */
import { image } from '@kit.ImageKit';
import { history, RenderContext } from '../PaintCommand';
import { LayerPixelCommand } from '../layers/LayerPixelCommand';
import { SelectionSnapshot } from '../selection/SelectionMask';

export class ImageCommand extends LayerPixelCommand {
  private readonly pixelMap: image.PixelMap;
  private readonly dx: number;
  private readonly dy: number;
  private readonly dw: number;
  private readonly dh: number;
  private readonly selectionBefore: SelectionSnapshot | null;

  constructor(pixelMap: image.PixelMap, dx: number, dy: number, dw: number, dh: number,
    selectionBefore: SelectionSnapshot | null = null) {
    super();
    this.pixelMap = pixelMap;
    this.dx = dx;
    this.dy = dy;
    this.dw = dw;
    this.dh = dh;
    this.selectionBefore = selectionBefore;
    this.label = 'image';
  }

  paintPixels(): void {
    this.replayLayerPixels();
    if (this.selectionBefore !== null) {
      new SelectionSnapshot(this.dx, this.dy, this.dw, this.dh, [], false).restore();
    }
  }

  replayLayerPixels(): void {
    const rc = RenderContext.instance;
    if (rc.ctx !== null) {
      rc.ctx.drawImage(this.pixelMap, this.dx, this.dy, this.dw, this.dh);
    }
  }

  revert(): void {
    if (this.selectionBefore !== null) {
      this.selectionBefore.restore();
    }
    history.needsReplay = true;
  }
}
