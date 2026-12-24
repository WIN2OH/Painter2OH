/** 文字编辑框：与选区一致的黑白虚线和 8 个控制柄，外加旋转按钮。 */
@ComponentV2
export struct TextFrameOverlay {
  @Param frameX: number = 0;
  @Param frameY: number = 0;
  @Param frameW: number = 240;
  @Param frameH: number = 32;
  @Param frameAngle: number = 0;
  @Param zoomRatio: number = 1;
  /** 创建文字框过程中只画边框，不显示控制柄/旋转按钮。 */
  @Param drafting: boolean = false;

  private px(v: number): number {
    return v * this.zoomRatio;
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
        if (!this.drafting) {
          // 不能用带参 @Builder 连续调用：多个句柄会叠到第一次位置，
          // 调整尺寸后尤其明显；这里显式写 8 个节点。
          Column().width(7).height(7).backgroundColor(Color.White)
          .border({ width: 1, color: Color.Black })
          .position({ x: this.px(0) - 3.5, y: this.px(0) - 3.5 })
        Column().width(7).height(7).backgroundColor(Color.White)
          .border({ width: 1, color: Color.Black })
          .position({ x: this.px(this.frameW / 2) - 3.5, y: this.px(0) - 3.5 })
        Column().width(7).height(7).backgroundColor(Color.White)
          .border({ width: 1, color: Color.Black })
          .position({ x: this.px(this.frameW) - 3.5, y: this.px(0) - 3.5 })
        Column().width(7).height(7).backgroundColor(Color.White)
          .border({ width: 1, color: Color.Black })
          .position({ x: this.px(0) - 3.5, y: this.px(this.frameH / 2) - 3.5 })
        Column().width(7).height(7).backgroundColor(Color.White)
          .border({ width: 1, color: Color.Black })
          .position({ x: this.px(this.frameW) - 3.5, y: this.px(this.frameH / 2) - 3.5 })
        Column().width(7).height(7).backgroundColor(Color.White)
          .border({ width: 1, color: Color.Black })
          .position({ x: this.px(0) - 3.5, y: this.px(this.frameH) - 3.5 })
        Column().width(7).height(7).backgroundColor(Color.White)
          .border({ width: 1, color: Color.Black })
          .position({ x: this.px(this.frameW / 2) - 3.5, y: this.px(this.frameH) - 3.5 })
        Column().width(7).height(7).backgroundColor(Color.White)
          .border({ width: 1, color: Color.Black })
          .position({ x: this.px(this.frameW) - 3.5, y: this.px(this.frameH) - 3.5 })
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
