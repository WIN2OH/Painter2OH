/**
 * 组合框（可复用），对齐 WinUI 3 ComboBox：
 * 数据来源 UI_Dump\组合框.txt/.png（常态 / hover / 按下三态）、
 *           UI_Dump\组合框编辑状态.txt/.png（可编辑 + 聚焦态）。
 *   - 常态：填充 #B3FFFFFF + 1px #29000000 均匀描边、圆角 4（按钮式外观，不加深底边）；
 *   - hover：填充 #80F9F9F9；按下 / 展开：填充 #4DF9F9F9（直接复用 PaintButton 的 hover/按下配色）；
 *   - 可编辑 + 聚焦：填充 #FFFFFF，上/左/右 1px #0F000000，底边 2px #0067C0 下划线（对齐编辑态 dump）；
 *   - 尺寸由调用方给（字体 190×32 / 字号 72×32 / 颜色模式 120×32），右侧固定 26vp 下拉箭头区；
 *   - 菜单由 items 自动生成：选中项文字强调色 + `paint_select_bg`，或菜单式 #14000000 淡底。
 * `open` 由父级持有（V2 @Param + onOpenChange 回传），便于同一工具条内多个下拉互斥。
 */
import { ACCENT, SELECT_BG, TEXT_MAIN } from '../Common';

const CARET_W: number = 26;

@ComponentV2
export struct PaintComboBox {
  @Param value: string = '';
  @Param items: string[] = [];
  /** 菜单里高亮哪一项（通常与 value 相同） */
  @Param selectedValue: string = '';
  /** true = 价值区可输入（字号框），聚焦显示强调色下划线 */
  @Param editable: boolean = false;
  @Param numeric: boolean = false;
  @Param boxWidth: Length = 120;
  @Param boxHeight: number = 32;
  @Param textSize: number = 14;
  @Param padLeft: number = 11;
  /** 菜单几何 / 样式（默认按颜色模式菜单，工具栏另传） */
  @Param menuWidth: number = 120;
  @Param menuPadding: number = 0;
  @Param menuItemHeight: number = 32;
  @Param menuItemPadLeft: number = 11;
  @Param menuItemCenter: boolean = false;
  /** >0 时限高并可滚动（原版字号浮层即如此）；0 = 不限高 */
  @Param menuMaxHeight: number = 0;
  /** true = 窗口灰底无描边（文字格式条旧样式）；false = 白底 + 描边 + 阴影 */
  @Param menuGray: boolean = false;
  /** 选中项：true = 强调色文字 + SELECT_BG；false = 普通文字 + 淡灰底 */
  @Param menuAccentSelected: boolean = false;
  @Param open: boolean = false;
  @Param onOpenChange: (open: boolean) => void = () => {};
  @Param onPick: (item: string) => void = () => {};
  @Param onTextChange: (value: string) => void = () => {};

  @Local private hovered: boolean = false;
  @Local private pressed: boolean = false;
  @Local private focused: boolean = false;

  private isEditing(): boolean {
    return this.editable && this.focused;
  }

  private pickFill(): ResourceColor {
    if (this.isEditing()) {
      return $r('app.color.fluent_solid_bg_quarternary');
    }
    if (this.open || this.pressed) {
      return $r('app.color.fluent_control_fill_tertiary');
    }
    if (this.hovered) {
      return $r('app.color.fluent_control_fill_secondary');
    }
    return $r('app.color.fluent_control_fill_default');
  }

  private sideStroke(): ResourceColor {
    return this.isEditing() ? $r('app.color.fluent_control_stroke_default') : $r('app.color.fluent_control_stroke_secondary');
  }

  private toggle(): void {
    this.pressed = false;
    this.onOpenChange(!this.open);
  }

  private menuItemWidth(): number {
    return this.menuWidth - this.menuPadding * 2;
  }

  @Builder
  private menuRows() {
    ForEach(this.items, (item: string) => {
      Row() {
        Text(item)
          .fontSize(this.textSize)
          .fontColor(this.menuAccentSelected && this.selectedValue === item ? ACCENT : TEXT_MAIN)
          .width('100%')
          .maxLines(1)
          .textAlign(this.menuItemCenter ? TextAlign.Center : TextAlign.Start)
      }
      .width(this.menuItemWidth())
      .height(this.menuItemHeight)
      .padding({ left: this.menuItemCenter ? 0 : this.menuItemPadLeft, right: 4 })
      .backgroundColor(this.selectedValue === item
        ? (this.menuAccentSelected ? SELECT_BG : $r('app.color.paint_menu_selected_bg'))
        : Color.Transparent)
      .onClick(() => {
        this.onOpenChange(false);
        this.onPick(item);
      })
    }, (item: string) => item)
  }

  @Builder
  private menuContent() {
    if (this.menuGray) {
      Column() {
        if (this.menuMaxHeight > 0) {
          Scroll() {
            Column() {
              this.menuRows()
            }
          }
          .width(this.menuItemWidth())
          .height(this.menuMaxHeight)
          .scrollBar(BarState.Auto)
          .edgeEffect(EdgeEffect.Spring)
        } else {
          this.menuRows()
        }
      }
      .width(this.menuWidth)
      .padding(this.menuPadding)
      .borderRadius(8)
      .backgroundColor($r('app.color.window_background'))
    } else {
      Column() {
        if (this.menuMaxHeight > 0) {
          Scroll() {
            Column() {
              this.menuRows()
            }
          }
          .width(this.menuItemWidth())
          .height(this.menuMaxHeight)
          .scrollBar(BarState.Auto)
          .edgeEffect(EdgeEffect.Spring)
        } else {
          this.menuRows()
        }
      }
      .width(this.menuWidth)
      .padding(this.menuPadding)
      .backgroundColor($r('app.color.paint_surface_white'))
      .borderRadius(4)
      .border({ width: 1, color: $r('app.color.paint_input_border') })
      .shadow({ radius: 12, color: $r('app.color.paint_popup_shadow'), offsetY: 2 })
    }
  }

  build() {
    Stack({ alignContent: Alignment.End }) {
      if (this.editable) {
        TextInput({ text: this.value })
          .width('100%')
          .height('100%')
          .fontSize(this.textSize)
          .fontColor(TEXT_MAIN)
          .caretColor(TEXT_MAIN)
          .selectedBackgroundColor($r('app.color.fluent_accent_selected_text_bg'))
          .type(this.numeric ? InputType.Number : InputType.Normal)
          .padding({ left: this.padLeft, right: CARET_W, top: 5, bottom: 6 })
          .backgroundColor(Color.Transparent)
          .borderRadius(0)
          .onFocus(() => {
            this.focused = true;
          })
          .onBlur(() => {
            this.focused = false;
          })
          .onChange((value: string) => {
            this.onTextChange(value);
          })
      } else {
        Row() {
          Text(this.value)
            .fontSize(this.textSize)
            .fontColor(TEXT_MAIN)
            .maxLines(1)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
            .layoutWeight(1)
        }
        .width('100%')
        .height('100%')
        .padding({ left: this.padLeft, right: CARET_W })
        .alignItems(VerticalAlign.Center)
        .onClick(() => {
          this.toggle();
        })
      }

      // 下拉箭头区（26×全高，点击展开/收起）
      Row() {
        SymbolGlyph($r('sys.symbol.chevron_down'))
          .fontSize(10)
          .fontColor([TEXT_MAIN])
      }
      .width(CARET_W)
      .height('100%')
      .justifyContent(FlexAlign.Center)
      .onClick(() => {
        this.toggle();
      })
    }
    .width(this.boxWidth)
    .height(this.boxHeight)
    .borderRadius(4)
    .backgroundColor(this.pickFill())
    .border({
      width: { left: 1, right: 1, top: 1, bottom: this.isEditing() ? 2 : 1 },
      color: {
        left: this.sideStroke(),
        right: this.sideStroke(),
        top: this.sideStroke(),
        bottom: this.isEditing() ? ACCENT : $r('app.color.fluent_control_stroke_secondary')
      }
    })
    .hoverEffect(HoverEffect.None)
    .onHover((isHover: boolean) => {
      this.hovered = isHover;
    })
    .onTouch((e: TouchEvent) => {
      if (e.type === TouchType.Down) {
        this.pressed = true;
      } else if (e.type === TouchType.Up || e.type === TouchType.Cancel) {
        this.pressed = false;
      }
    })
    .bindPopup(this.open, {
      builder: this.menuContent,
      placement: Placement.Bottom,
      popupColor: this.menuGray ? $r('app.color.window_background') : $r('app.color.paint_surface_white'),
      radius: this.menuGray ? 8 : 4,
      enableArrow: false,
      autoCancel: true,
      onStateChange: (e: PopupStateChangeParam) => {
        if (!e.isVisible) {
          this.onOpenChange(false);
        }
      }
    })
  }
}