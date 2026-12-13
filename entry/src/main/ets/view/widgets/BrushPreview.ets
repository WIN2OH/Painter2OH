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
    s.pts = [10, 20, 15, 24, 20, 28, 25, 30, 30, 30, 35, 28, 40, 24, 45, 20, 50, 16, 55, 12, 60, 10, 65, 10, 70, 12, 75, 16, 80, 20];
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
