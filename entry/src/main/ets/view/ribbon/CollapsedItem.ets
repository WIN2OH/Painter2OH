/**
 * 单个折叠图标项（下拉样式：图标 + 小箭头；组名由底部统一 GroupCaption 显示）
 */
@ComponentV2
export struct CollapsedItem {
  @Param icon: Resource = $r('app.media.paint_caret');
  @Param onTap: () => void = () => {};
  @Local private hov: boolean = false;

  build() {
    Column({ space: 2 }) {
      Image(this.icon)
        .width(22)
        .height(22)
        .draggable(false)
      Image($r('app.media.paint_caret'))
        .width(10)
        .height(10)
        .draggable(false)
        .opacity(0.7)
    }
    .align(Alignment.Center)
    .width(52)
    .padding({ top: 10, bottom: 12 })
    .borderRadius(5)
    .backgroundColor(this.hov ? $r('app.color.paint_hover_bg') : Color.Transparent)
    .hoverEffect(HoverEffect.None)
    .onHover((h: boolean) => {
      this.hov = h;
    })
    .onClick(() => this.onTap())
  }
}
