/**
 * 对话框文本框（可复用），外观对齐 WinUI 3 TextBox：
 * 数据来源 UI_Dump\文本框.txt / 文本框hover.txt / 文本框激活.txt / 文本框.png：
 *   - 几何：高 33（Rect 120×33 / 170×33）、圆角 4、字号 14、内容内边距 10,5,6,6
 *     （dump Padding 10,5,6,6 / FontSize 14 / CornerRadius 4）；
 *   - 常态：填充 #B3FFFFFF，上/左/右 1px #0F000000 描边，底边 1px #72000000 加深；
 *   - hover：填充 #80F9F9F9（dump TextControlBackgroundPointerOver）；
 *   - 聚焦：填充 #FFFFFF（dump TextControlBackgroundFocused），底边 2px 强调色 #0067C0 下划线；
 *   - 错误态：整框 1px 红色描边（聚焦时底边 2px），用于「内容无效」提示（原版 NumberBox 空值红框）；
 *   - 文字 #E4000000、占位符 #9E000000、选区 #0078D4（对齐 dump Foreground/SelectionHighlightColor）；
 *   - `clearable`：右侧清空按钮（原版 NumberBox 的 DeleteButton：40×33 热区、12×12 ✕ #9E000000，
 *     仅当文本非空时显示；数据来源 UI_Dump\旋转自定义对话框.txt）。
 * 尺寸/数字输入由调用方决定；视图只负责外观与输入转发。
 */
import { ACCENT, TEXT_MAIN } from '../Common';

/** 清空按钮热区宽（dump：DeleteButton 40×33，✕ 图形 12×12 居中） */
const CLEAR_W: number = 40;

@ComponentV2
export struct PaintTextBox {
  /** 当前文本（父级状态变化如切换单位时回填） */
  @Param text: string = '';
  @Param placeholder: string = '';
  /** 宽度可传数值或 '100%'（对话框内拉伸填满） */
  @Param boxWidth: Length = 120;
  @Param boxHeight: number = 33;
  /** true 时仅允许整数（RGB/HSV 数值框）；宽度/高度等可能含小数的框保持 false */
  @Param numeric: boolean = false;
  /** 错误态：整框红描边（内容无效时由调用方置位） */
  @Param invalid: boolean = false;
  /** 右侧清空按钮（原版 NumberBox DeleteButton）；文本非空时出现在框内右端 */
  @Param clearable: boolean = false;
  @Param onTextChange: (value: string) => void = () => {};
  /** 点击清空按钮（调用方负责清空自身状态） */
  @Param onClear: () => void = () => {};
  /** 获得焦点回调（自定义组件不能靠外部挂 .onFocus，必须在内部转发） */
  @Param onFocusChange: (focused: boolean) => void = (_f: boolean) => {};

  @Local private hovered: boolean = false;
  @Local private focused: boolean = false;
  @Local private clearHovered: boolean = false;

  private pickFill(): ResourceColor {
    if (this.focused) {
      return $r('app.color.fluent_solid_bg_quarternary');
    }
    return this.hovered ? $r('app.color.fluent_control_fill_secondary') : $r('app.color.fluent_control_fill_default');
  }

  private pickBottomStroke(): ResourceColor {
    if (this.invalid) {
      return $r('app.color.paint_input_error_border');
    }
    return this.focused ? ACCENT : $r('app.color.fluent_control_strong_stroke');
  }

  private pickSideStroke(): ResourceColor {
    return this.invalid ? $r('app.color.paint_input_error_border') : $r('app.color.fluent_control_stroke_default');
  }

  /** 输入框本体（清空按钮存在时右侧留出 30 的避让空间） */
  @Builder
  private inputField() {
    TextInput({ text: this.text, placeholder: this.placeholder })
      .width(this.clearable ? '100%' : this.boxWidth)
      .height(this.boxHeight)
      .fontSize($r('app.float.paint_font_body'))
      .fontColor(TEXT_MAIN)
      .placeholderColor($r('app.color.fluent_text_secondary'))
      .caretColor(TEXT_MAIN)
      .selectedBackgroundColor($r('app.color.fluent_accent_selected_text_bg'))
      .type(this.numeric ? InputType.Number : InputType.Normal)
      .padding({ left: 10, right: this.clearable ? 30 : 6, top: 5, bottom: 6 })
      .borderRadius($r('app.float.paint_radius_control'))
      .backgroundColor(this.pickFill())
      .border({
        width: { left: 1, right: 1, top: 1, bottom: this.focused || this.invalid ? 2 : 1 },
        color: {
          left: this.pickSideStroke(),
          right: this.pickSideStroke(),
          top: this.pickSideStroke(),
          bottom: this.pickBottomStroke()
        }
      })
      .hoverEffect(HoverEffect.None)
      .onHover((isHover: boolean) => {
        this.hovered = isHover;
      })
      .onFocus(() => {
        this.focused = true;
        this.onFocusChange(true);
      })
      .onBlur(() => {
        this.focused = false;
        this.onFocusChange(false);
      })
      .onChange((value: string) => {
        this.onTextChange(value);
      })
  }

  /** 清空按钮（原版 NumberBox DeleteButton：40×33 热区，12×12 ✕ 次级文字色） */
  @Builder
  private clearButton() {
    Row() {
      SymbolGlyph($r('sys.symbol.xmark'))
        .fontSize(12)
        .fontColor([$r('app.color.fluent_text_secondary')])
    }
    .width(CLEAR_W)
    .height(this.boxHeight)
    .justifyContent(FlexAlign.Center)
    .borderRadius($r('app.float.paint_radius_control'))
    .backgroundColor(this.clearHovered ? $r('app.color.fluent_subtle_fill_secondary') : Color.Transparent)
    .hoverEffect(HoverEffect.None)
    .onHover((h: boolean) => {
      this.clearHovered = h;
    })
    .onClick(() => this.onClear())
  }

  build() {
    if (this.clearable) {
      Stack({ alignContent: Alignment.End }) {
        this.inputField()
        if (this.text.length > 0) {
          this.clearButton()
        }
      }
      .width(this.boxWidth)
      .height(this.boxHeight)
    } else {
      this.inputField()
    }
  }
}
