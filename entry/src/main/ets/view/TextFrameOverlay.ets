/** 文字编辑框：与选区一致的黑白虚线和 8 个控制柄，外加旋转按钮。 */
@ComponentV2
export struct TextFrameOverlay {
  @Param frameX: number = 0;
  @Param frameY: number = 0;
  @Param frameW: number = 240;
  @Param frameH: number = 32;
  @Param frameAngle: number = 0;
  @Param zoomRatio: number = 1;

  private px(v: number): number {
    return v * this.zoomRatio;
  }

  @Builder
  private handle(x: number, y: number) {
    Column()
      .width(7)
      .height(7)
      .backgroundColor(Color.White)
      .border({ width: 1, color: Color.Black })
      .position({ x: this.px(x) - 3.5, y: this.px(y) - 3.5 })
  }

  build() {
    Stack({ alignContent: Alignment.TopStart }) {
      Stack({ alignContent: Alignment.TopStart }) {
        Column()
          .width(this.px(this.frameW))
          .height(this.px(this.frameH))
          .border({ width: 1, color: Color.White })
          .hitTestBehavior(HitTestMode.Transparent)
        Column()
          .width(this.px(this.frameW))
          .height(this.px(this.frameH))
          .border({ width: 1, color: Color.Black, style: BorderStyle.Dashed })
          .hitTestBehavior(HitTestMode.Transparent)
        this.handle(0, 0)
        this.handle(this.frameW / 2, 0)
        this.handle(this.frameW, 0)
        this.handle(0, this.frameH / 2)
        this.handle(this.frameW, this.frameH / 2)
        this.handle(0, this.frameH)
        this.handle(this.frameW / 2, this.frameH)
        this.handle(this.frameW, this.frameH)
        // 旋转按钮：框上缘正中外侧（与选区旋转手柄同一视觉）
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
        .position({ x: this.px(this.frameW / 2) - 11, y: -28 })
      }
      .width(this.px(this.frameW))
      .height(this.px(this.frameH))
      .position({ x: this.px(this.frameX), y: this.px(this.frameY) })
      .rotate({ angle: this.frameAngle })
      .clip(false)
    }
    .width('100%')
    .height('100%')
    .hitTestBehavior(HitTestMode.Transparent)
  }
}
