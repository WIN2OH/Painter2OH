/**
 * 线宽预览：迷你 Canvas 画一条对应宽度的水平线（轮廓/大小 flyout 每行右侧）
 * width=0（无轮廓）画左下-右上斜杠，对齐原版"禁止"示意。
 */
@ComponentV2
export struct LinePreview {
  /** 线宽档位（0=无） */
  @Param lineWidth: number = 3;
  @Param previewW: number = 96;
  @Param previewH: number = 40;
  private settings: RenderingContextSettings = new RenderingContextSettings(true);
  private ctx: CanvasRenderingContext2D = new CanvasRenderingContext2D(this.settings);

  private redraw(): void {
    const ctx = this.ctx;
    ctx.clearRect(0, 0, this.previewW, this.previewH);
    ctx.globalAlpha = 1;
    if (this.lineWidth <= 0) {
      // 无轮廓：斜杠示意
      ctx.strokeStyle = '#1B1B1B';
      ctx.lineWidth = 2;
      ctx.lineCap = 'round';
      ctx.beginPath();
      ctx.moveTo(30, 30);
      ctx.lineTo(66, 10);
      ctx.stroke();
      return;
    }
    ctx.strokeStyle = '#1B1B1B';
    ctx.lineWidth = this.lineWidth;
    ctx.lineCap = 'round';
    ctx.beginPath();
    ctx.moveTo(24, 20);
    ctx.lineTo(72, 20);
    ctx.stroke();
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
