/**
 * 预览层渲染：活跃笔画（ToolSession.preview）绘制到透明覆盖 Canvas
 * 由 PaintCanvasArea 注入 previewCtx 与缩放；工具每次变更后调用 render()。
 */
import { ToolSession, RenderContext } from '../PaintCommand';
import { StrokeRenderers } from './RendererRegistry';
import { SelectionFloat } from '../selection/SelectionFloat';
import { paint } from '../../model/PaintModel';

export class Preview {
  static ctx: CanvasRenderingContext2D | null = null;

  /** 清空预览层并重绘当前预览笔画（含缩放变换）；浮动选区（移动内容）叠加绘制 */
  static render(): void {
    const ctx = Preview.ctx;
    if (ctx === null) {
      return;
    }
    const z = paint.zoom / 100;
    ctx.setTransform(z, 0, 0, z, 0, 0);
    ctx.clearRect(0, 0, paint.canvasW, paint.canvasH);
    if (ToolSession.preview !== null) {
      StrokeRenderers.render(ctx, ToolSession.preview);
    }
    SelectionFloat.renderPreview(ctx);
  }

  /** 清空预览层（笔画已提交到主画布后调用） */
  static clear(): void {
    ToolSession.preview = null;
    Preview.render();
  }
}
