/**
 * 笔刷笔触预览：迷你 Canvas 上用 BrushStrokes 引擎画一条样例曲线
 * 用于画笔 flyout 每行右侧预览（对齐原版 96×40 WriteableBitmap 位图）
 */
import { BrushKind } from '../../model/PaintModel';
import { StrokeItem } from '../../model/StrokeItem';
import { StrokeRenderers } from '../../engine/render/RendererRegistry';

@ComponentV2
export struct BrushPreview {
  @Param kind: BrushKind = BrushKind.Round;
  @Param previewW: number = 96;
  @Param previewH: number = 40;
  private settings: RenderingContextSettings = new RenderingContextSettings(true);
  private ctx: CanvasRenderingContext2D = new CanvasRenderingContext2D(this.settings);

  /** 样例 S 曲线（逻辑坐标，覆盖 96×40 画布） */
  private sampleStroke(): StrokeItem {
    const s = new StrokeItem();
    s.kind = 'pencil';
    s.style = 'brush';
    s.brushKind = this.kind;
    s.color = '#1B1B1B';
    s.alpha = 1;
    s.width = 9;
    s.pts = [10, 28, 20, 12, 30, 30, 42, 10, 54, 30, 66, 12, 78, 24, 88, 20];
    return s;
  }

  aboutToAppear(): void {
    this.redraw();
  }

  /** V2 @Param 变化不触发重绘回调时兜底（flyout 每行 kind 固定，一般无需） */
  private redraw(): void {
    const ctx = this.ctx;
    ctx.clearRect(0, 0, this.previewW, this.previewH);
    StrokeRenderers.render(ctx, this.sampleStroke());
  }

  build() {
    Canvas(this.ctx)
      .width(this.previewW)
      .height(this.previewH)
      .onAppear(() => this.redraw())
  }
}
