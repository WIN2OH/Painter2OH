/**
 * 笔画类命令：pencil / eraser / shape / text（填充见 FillCommand）
 * apply = 渲染到主画布像素；revert = 置 needsReplay 全量重放
 */
import { RenderContext, history } from '../PaintCommand';
import { LayerPixelCommand } from '../layers/LayerPixelCommand';
import { StrokeItem } from '../../model/StrokeItem';
import { StrokeRenderers } from '../render/RendererRegistry';

export class StrokeCommand extends LayerPixelCommand {
  readonly stroke: StrokeItem;

  constructor(stroke: StrokeItem) {
    super();
    this.stroke = stroke;
    this.label = stroke.kind;
  }

  paintPixels(): void {
    const rc = RenderContext.instance;
    if (rc.ctx !== null) {
      StrokeRenderers.render(rc.ctx, this.stroke);
    }
  }

  revert(): void {
    history.needsReplay = true;
  }
}
