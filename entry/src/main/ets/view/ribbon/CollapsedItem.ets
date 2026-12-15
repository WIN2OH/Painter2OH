/**
 * 单个折叠图标项（下拉样式：图标 + 小箭头；组名由底部统一 GroupCaption 显示）
 * `selected`：整组选中态（选择 / 画笔组——折叠后仍是该工具入口，选中时同样整组描边，
 * 对齐展开态 SplitButtonFrame；经 @Param 传入，避免 build 修饰符直读跨组件 @Trace 不刷新）。
 */
import { ACCENT, SURFACE } from '../Common';

@ComponentV2
export struct CollapsedItem {
  @Param icon: Resource = $r('app.media.paint_caret');
  @Param selected: boolean = false;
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
    // 选中 = 淡底 + 1px 强调色描边（同展开态整组框 SplitButtonFrame）；hover 叠加淡灰底
    .backgroundColor(this.selected ? SURFACE : (this.hov ? $r('app.color.paint_hover_bg') : Color.Transparent))
    .border({
      width: this.selected ? 1 : 0,
      color: this.selected ? ACCENT : Color.Transparent
    })
    .hoverEffect(HoverEffect.None)
    .onHover((h: boolean) => {
      this.hov = h;
    })
    .onClick(() => this.onTap())
  }
}
