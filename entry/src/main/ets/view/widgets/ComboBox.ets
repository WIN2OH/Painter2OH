/**
 * 组合框（可复用），对齐 WinUI 3 ComboBox：
 * 数据来源 UI_Dump\组合框.txt/.png（常态 / hover / 按下三态）、
 *           UI_Dump\组合框编辑状态.txt/.png（可编辑 + 聚焦态）。
 *   - 常态：填充 #B3FFFFFF + 1px #29000000 均匀描边、圆角 4（按钮式外观，不加深底边）；
 *   - hover：填充 #80F9F9F9；按下 / 展开：填充 #4DF9F9F9（直接复用 PaintButton 的 hover/按下配色）；
 *   - 可编辑 + 聚焦：填充 #FFFFFF，上/左/右 1px #0F000000，底边 2px #0067C0 下划线（对齐编辑态 dump）；
 *   - 尺寸由调用方给（字体 190×32 / 字号 72×32 / 颜色模式 120×32），右侧固定 26vp 下拉箭头区；
 *   - 菜单由 items 自动生成（行高 37 / 内边距 5）：选中项 = `#09000000` 淡底 + 左侧 3×16 强调色胶囊
 *     （对齐 UI_Dump\选中的菜单项目.txt 的 ComboBoxItem Selector），文字保持 `#E4000000`；
 *   - `menuMaxHeight>0` 时菜单限高滚动（字号 370vp = 10 行，常显 4vp 滚动条）。
 * `open` 由父级持有（V2 @Param + onOpenChange 回传），便于同一工具条内多个下拉互斥。
 */
import { ACCENT, TEXT_MAIN } from '../Common';

const CARET_W: number = 26;

@ComponentV2
export struct PaintComboBox {
  @Param value: string = '';
  /** 只用于显示的尾缀（如缩放框的 `%`）；编辑态隐藏，避免光标/输入被尾缀干扰 */
  @Param valueSuffix: string = '';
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
  @Param menuPadding: number = 5;
  @Param menuItemHeight: number = 37;
  /** >0 时限高并可滚动（原版字号浮层即如此）；0 = 不限高 */
  @Param menuMaxHeight: number = 0;
  /** true = 窗口灰底无描边（文字格式条旧样式）；false = 白底 + 描边 + 阴影 */
  @Param menuGray: boolean = false;
  /** 菜单弹出方向（状态栏缩放框贴窗口底缘，用 Placement.Top 从上方弹出） */
  @Param placement: Placement = Placement.Bottom;
  @Param open: boolean = false;
  @Param onOpenChange: (open: boolean) => void = () => {};
  @Param onPick: (item: string) => void = () => {};
  @Param onTextChange: (value: string) => void = () => {};
  /**
   * 编辑结束（回车 / 失焦）时回传最终文本。
   * 用于「输入过程中不应用、结束编辑才生效」的数值框（如状态栏缩放），
   * 避免每敲一个字符就触发一次重绘/重排。
   */
  @Param onCommitText: (value: string) => void = (_value: string) => {};

  @Local private hovered: boolean = false;
  @Local private pressed: boolean = false;
  @Local private focused: boolean = false;
  /** 编辑中用户实际输入的文本（与外部 value 解耦，避免逐字回传覆盖光标） */
  @Local private draft: string = '';
  @Local private ItemHovered: Array<boolean> = [false];

  private isEditing(): boolean {
    return this.editable && this.focused;
  }

  /** 编辑结束：把草稿交给调用方应用（回车与失焦共用） */
  private commitDraft(): void {
    this.onCommitText(this.draft);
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
        // WinUI ComboBox 选中指示条：3×16 强调色胶囊，左缩进 1、与文字间距 8
        Column()
          .width(3)
          .height(16)
          .borderRadius(2)
          .backgroundColor(this.selectedValue === item ? ACCENT : Color.Transparent)
          .margin({ left: 1, right: 8 })
        Text(item)
          .fontSize(this.textSize)
          .fontColor(TEXT_MAIN)
          .layoutWeight(1)
          .maxLines(1)
      }
      .width(this.menuItemWidth())
      .height(this.menuItemHeight)
      .padding({ right: 4 })
      .borderRadius($r('app.float.paint_radius_control'))
      .backgroundColor(this.selectedValue === item ? $r('app.color.paint_hover_bg') : this.ItemHovered[item] ? $r('app.color.paint_hover_bg') : Color.Transparent)
      .onClick(() => {
        this.onOpenChange(false);
        this.onPick(item);
      })
      .onHover((isHover: boolean) => {
        this.ItemHovered[item] = isHover;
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
          .scrollBar(BarState.On)
          .scrollBarWidth(4)
          .edgeEffect(EdgeEffect.Spring)
        } else {
          this.menuRows()
        }
      }
      .width(this.menuWidth)
      .padding(this.menuPadding)
      .borderRadius($r('app.float.paint_radius_card'))
      .backgroundColor($r('app.color.fluent_solid_bg_tertiary'))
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
          .scrollBar(BarState.On)
          .scrollBarWidth(4)
          .edgeEffect(EdgeEffect.Spring)
        } else {
          this.menuRows()
        }
      }
      .width(this.menuWidth)
      .padding(this.menuPadding)
      .backgroundColor($r('app.color.paint_surface_white'))
      .borderRadius($r('app.float.paint_radius_control'))
      .border({ width: 1, color: $r('app.color.paint_input_border') })
      .shadow({ radius: 12, color: $r('app.color.paint_popup_shadow'), offsetY: 2 })
    }
  }

  build() {
    Stack({ alignContent: Alignment.End }) {
      if (this.editable) {
        TextInput({ text: this.focused ? this.value : this.value + this.valueSuffix })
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
            this.draft = this.value;
          })
          .onBlur(() => {
            this.commitDraft();
            this.focused = false;
          })
          .onChange((value: string) => {
            this.draft = value;
            this.onTextChange(value);
          })
          .onSubmit(() => {
            this.commitDraft();
          })
      } else {
        Row() {
          Text(this.value + this.valueSuffix)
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
    .borderRadius($r('app.float.paint_radius_control'))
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
      placement: this.placement,
      popupColor: this.menuGray ? $r('app.color.fluent_solid_bg_tertiary') : $r('app.color.paint_surface_white'),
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
