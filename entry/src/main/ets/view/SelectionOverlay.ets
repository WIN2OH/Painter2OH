/**
 * 选区覆盖层：黑白相间选框 + 8 个句柄 + 上方旋转手柄（对齐原版选择态外观）。
 * - 所有选区都显示包围盒轮廓（白实线打底 + 1px 黑虚线叠加）与句柄/旋转手柄；
 * - 自由格式（套索）额外叠加多边形轮廓；
 * - 反向选择额外在整个画布边缘描一圈相间虚线（表示选区 = 轮廓之外）。
 * 全部用声明式组件绘制（不占手势）：整层 hitTestBehavior(Transparent)，鼠标/触摸穿透到画布。
 *
 * 注意：Path 组件的 commands 会被**归一化到自身包围盒原点**绘制，所以多边形轮廓必须
 * 按自身包围盒单独定位（position = 包围盒左上、commands 用相对坐标），否则会向左上角偏移。
 */
@ComponentV2
export struct SelectionOverlay {
  @Param active: boolean = false;
  /** 正在拖拽创建选区：只显示轮廓，暂不显示句柄/旋转按钮 */
  @Param drafting: boolean = false;
  @Param selX: number = 0;
  @Param selY: number = 0;
  @Param selW: number = 0;
  @Param selH: number = 0;
  /** 自由格式顶点（扁平 x,y，文档坐标）；空 = 矩形选区 */
  @Param selPath: number[] = [];
  /** 反向选择：画布边缘也描一圈虚线 */
  @Param inverted: boolean = false;
  /** 选区几何版本（几何不变但语义变化时强制重绘，如反选） */
  @Param maskVersion: number = 0;
  /** 画布文档尺寸（反向选择时描画布边框用） */
  @Param canvasW: number = 0;
  @Param canvasH: number = 0;
  /** 画布缩放（paint.zoom / 100）：画布像素 → 屏幕 vp */
  @Param zoomRatio: number = 1;

  private px(v: number): number {
    return v * this.zoomRatio;
  }

  /** 多边形顶点包围盒（文档坐标）：[minX, minY, w, h] */
  private polyBox(): number[] {
    const p = this.selPath;
    if (p.length < 6) {
      return [0, 0, 0, 0];
    }
    let minX = p[0];
    let maxX = p[0];
    let minY = p[1];
    let maxY = p[1];
    for (let i = 2; i + 1 < p.length; i += 2) {
      if (p[i] < minX) {
        minX = p[i];
      }
      if (p[i] > maxX) {
        maxX = p[i];
      }
      if (p[i + 1] < minY) {
        minY = p[i + 1];
      }
      if (p[i + 1] > maxY) {
        maxY = p[i + 1];
      }
    }
    return [minX, minY, Math.max(1, maxX - minX), Math.max(1, maxY - minY)];
  }

  /**
   * 自由格式轮廓用 Canvas 命令式绘制（ArkUI 的 Path 组件会把 commands 归一化缩放，
   * 造成轮廓缩短/偏移；Canvas 的线宽与点坐标是 1:1 的 vp，可靠）。
   */
  private outlineCtx: CanvasRenderingContext2D = new CanvasRenderingContext2D(new RenderingContextSettings(true));

  private drawOutline(): void {
    const ctx = this.outlineCtx;
    const w = this.px(this.canvasW);
    const h = this.px(this.canvasH);
    ctx.clearRect(0, 0, Math.max(1, w), Math.max(1, h));
    if (!this.active || this.drafting || this.selPath.length < 6) {
      return;
    }
    this.strokePoly(ctx, Color.White, false);
    this.strokePoly(ctx, Color.Black, true);
  }

  /** 描一次多边形：虚线（黑）与实线（白）打底，形成黑白相间轮廓 */
  private strokePoly(ctx: CanvasRenderingContext2D, color: ResourceColor, dashed: boolean): void {
    const p = this.selPath;
    ctx.save();
    ctx.strokeStyle = color as string;
    ctx.lineWidth = 1;
    if (dashed) {
      ctx.setLineDash([4, 4]);
    } else {
      ctx.setLineDash([]);
    }
    ctx.beginPath();
    ctx.moveTo(p[0] * this.zoomRatio, p[1] * this.zoomRatio);
    for (let i = 2; i + 1 < p.length; i += 2) {
      ctx.lineTo(p[i] * this.zoomRatio, p[i + 1] * this.zoomRatio);
    }
    ctx.closePath();
    ctx.stroke();
    ctx.restore();
  }

  /** 选区几何变化时重绘轮廓（自由格式多边形） */
  @Monitor('selPath', 'maskVersion', 'zoomRatio', 'active', 'drafting', 'selX', 'selY', 'selW', 'selH')
  onGeomChanged(): void {
    this.drawOutline();
  }

  /** 自由格式多边形轮廓（Canvas 层；覆盖整个画布区域，事件穿透） */
  @Builder
  private polyOutline() {
    Canvas(this.outlineCtx)
      .width(this.px(this.canvasW))
      .height(this.px(this.canvasH))
      .position({ x: 0, y: 0 })
      .hitTestBehavior(HitTestMode.Transparent)
      .onReady(() => {
        this.drawOutline();
      })
  }

  /** 包围盒选框：白色实线打底 + 黑色虚线叠加（深/浅背景都清晰可读） */
  @Builder
  private boxOutline() {
    Column()
      .width(this.px(this.selW))
      .height(this.px(this.selH))
      .border({ width: 1, color: Color.White })
      .position({ x: this.px(this.selX), y: this.px(this.selY) })
    Column()
      .width(this.px(this.selW))
      .height(this.px(this.selH))
      .border({ width: 1, color: Color.Black, style: BorderStyle.Dashed })
      .position({ x: this.px(this.selX), y: this.px(this.selY) })
  }

  build() {
    Stack({ alignContent: Alignment.TopStart }) {
      // 反向选择：整幅画布边缘的相间虚线（白底 + 黑虚线）
      if (this.active && this.inverted && this.canvasW > 0 && this.canvasH > 0) {
        Column()
          .width(this.px(this.canvasW))
          .height(this.px(this.canvasH))
          .border({ width: 1, color: Color.White })
          .position({ x: 0, y: 0 })
        Column()
          .width(this.px(this.canvasW))
          .height(this.px(this.canvasH))
          .border({ width: 1, color: Color.Black, style: BorderStyle.Dashed })
          .position({ x: 0, y: 0 })
      }
      if (this.active && this.selW > 0 && this.selH > 0) {
        // 包围盒轮廓：矩形与自由格式都显示（自由格式下它是选区范围/句柄基准）
        this.boxOutline()

        // 自由格式：叠加多边形轮廓（Canvas 命令式绘制；拖动中不画，避免遮挡预览）
        if (this.selPath.length >= 6 && !this.drafting) {
          this.polyOutline()
        }

        // 句柄与旋转按钮：框选过程中不显示（只保留轮廓），松开后才出现
        if (!this.drafting) {
          // 8 个缩放句柄（左上 / 上中 / 右上 / 左中 / 右中 / 左下 / 下中 / 右下）
          Column()
            .width(7)
            .height(7)
            .backgroundColor(Color.White)
            .border({ width: 1, color: Color.Black })
            .position({ x: this.px(this.selX) - 3.5, y: this.px(this.selY) - 3.5 })
          Column()
            .width(7)
            .height(7)
            .backgroundColor(Color.White)
            .border({ width: 1, color: Color.Black })
            .position({ x: this.px(this.selX + this.selW / 2) - 3.5, y: this.px(this.selY) - 3.5 })
          Column()
            .width(7)
            .height(7)
            .backgroundColor(Color.White)
            .border({ width: 1, color: Color.Black })
            .position({ x: this.px(this.selX + this.selW) - 3.5, y: this.px(this.selY) - 3.5 })
          Column()
            .width(7)
            .height(7)
            .backgroundColor(Color.White)
            .border({ width: 1, color: Color.Black })
            .position({ x: this.px(this.selX) - 3.5, y: this.px(this.selY + this.selH / 2) - 3.5 })
          Column()
            .width(7)
            .height(7)
            .backgroundColor(Color.White)
            .border({ width: 1, color: Color.Black })
            .position({ x: this.px(this.selX + this.selW) - 3.5, y: this.px(this.selY + this.selH / 2) - 3.5 })
          Column()
            .width(7)
            .height(7)
            .backgroundColor(Color.White)
            .border({ width: 1, color: Color.Black })
            .position({ x: this.px(this.selX) - 3.5, y: this.px(this.selY + this.selH) - 3.5 })
          Column()
            .width(7)
            .height(7)
            .backgroundColor(Color.White)
            .border({ width: 1, color: Color.Black })
            .position({ x: this.px(this.selX + this.selW / 2) - 3.5, y: this.px(this.selY + this.selH) - 3.5 })
          Column()
            .width(7)
            .height(7)
            .backgroundColor(Color.White)
            .border({ width: 1, color: Color.Black })
            .position({ x: this.px(this.selX + this.selW) - 3.5, y: this.px(this.selY + this.selH) - 3.5 })

          // 旋转手柄（选框上缘正中外侧）：白色圆形背景 + 旋转图标（深色画布上也清晰）
          Stack() {
            Image($r('app.media.Paint_Fluent_Icons_Regular_Rotate'))
              .width(18)
              .height(18)
              .draggable(false)
          }
          .width(22)
          .height(22)
          .borderRadius(11)
          .backgroundColor(Color.White)
          .position({ x: this.px(this.selX + this.selW / 2) - 11, y: this.px(this.selY) - 28 })
        }
      }
    }
    .width('100%')
    .height('100%')
    .hitTestBehavior(HitTestMode.Transparent)
  }
}
