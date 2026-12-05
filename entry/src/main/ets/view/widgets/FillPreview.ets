/**
 * 形状填充效果预览：迷你 Canvas 画填充小方块（填充 flyout 每行右侧）
 * none=斜杠空方块 | solid/oilbrush=实心 | 纹理=clip 后扫描线笔刷铺满（复用渲染引擎）
 */
import { StrokeItem } from '../../model/StrokeItem';
import { StrokeRenderers } from '../../engine/render/RendererRegistry';

@ComponentV2
export struct FillPreview {
  /** 填充模式（同 paint.shapeFillMode 取值） */
  @Param mode: string = 'none';
  @Param previewW: number = 96;
  @Param previewH: number = 40;
  private settings: RenderingContextSettings = new RenderingContextSettings(true);
  private ctx: CanvasRenderingContext2D = new CanvasRenderingContext2D(this.settings);

  private redraw(): void {
    const ctx = this.ctx;
    ctx.clearRect(0, 0, this.previewW, this.previewH);
    const left = 28;
    const right = 68;
    const top = 8;
    const bottom = 32;
    ctx.globalAlpha = 1;
    if (this.mode === 'none') {
      // 无填充：空方块 + 斜杠
      ctx.strokeStyle = '#1B1B1B';
      ctx.lineWidth = 1.5;
      ctx.strokeRect(left, top, right - left, bottom - top);
      ctx.beginPath();
      ctx.moveTo(left + 4, bottom - 4);
      ctx.lineTo(right - 4, top + 4);
      ctx.stroke();
      return;
    }
    if (this.mode === 'solid' || this.mode === 'oilbrush') {
      ctx.fillStyle = '#1B1B1B';
      ctx.fillRect(left, top, right - left, bottom - top);
      return;
    }
    // 纹理填充：clip 方块后扫描线铺满（与主画布 textureFill 同算法）
    ctx.save();
      ctx.beginPath();
      ctx.rect(left, top, right - left, bottom - top);
      ctx.clip();
      const s = new StrokeItem();
      s.kind = 'shape';
      s.fillMode = this.mode;
      s.fillColor = '#1B1B1B';
      s.fillSize = 5;
      s.x0 = left;
      s.y0 = top;
      s.x1 = right;
      s.y1 = bottom;
      StrokeRenderers.textureFill(ctx, s);
    ctx.restore();
  }

  aboutToAppear(): void {
    this.redraw();
  }

  build() {
    Canvas(this.ctx)
      .width(this.previewW)
      .height(this.previewH)
      .onAppear(() => this.redraw())
  }
}
