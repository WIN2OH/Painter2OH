/**
 * 选区覆盖层：黑白相间选框 + 8 个句柄 + 上方旋转手柄（对齐原版选择态外观）。
 * - 选框 = 白色实线打底 + 1px 黑色虚线叠加（黑白相间，深浅背景都可读）；
 * - 句柄 7×7（白底 + 1px 黑边，中心落在选框角/边中点）；
 * - 旋转手柄 = 22×22 白色圆底 + 18×18 旋转图标，选框上缘外 6vp。
 * 全部用声明式组件绘制（不占手势）：整层 hitTestBehavior(Transparent)，鼠标/触摸穿透到画布。
 */
@ComponentV2
export struct SelectionOverlay {
  @Param active: boolean = false;
  /** 正在拖拽创建选区：只显示虚线框，暂不显示句柄/旋转按钮 */
  @Param drafting: boolean = false;
  @Param selX: number = 0;
  @Param selY: number = 0;
  @Param selW: number = 0;
  @Param selH: number = 0;
  /** 画布缩放（paint.zoom / 100）：画布像素 → 屏幕 vp */
  @Param zoomRatio: number = 1;

  private px(v: number): number {
    return v * this.zoomRatio;
  }

  build() {
    Stack({ alignContent: Alignment.TopStart }) {
      if (this.active && this.selW > 0 && this.selH > 0) {
        // 选框：白色实线打底 + 黑色虚线叠加 → 黑白相间（深/浅背景都清晰可读）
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

        // 句柄与旋转按钮：框选过程中不显示（只保留虚线框），松开后才出现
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