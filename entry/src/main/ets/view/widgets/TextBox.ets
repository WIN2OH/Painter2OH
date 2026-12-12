/**
 * 对话框文本框（可复用），外观对齐 WinUI 3 TextBox：
 * 数据来源 UI_Dump\文本框.txt / 文本框hover.txt / 文本框激活.txt / 文本框.png：
 *   - 几何：高 33（Rect 120×33 / 170×33）、圆角 4、字号 14、内容内边距 10,5,6,6
 *     （dump Padding 10,5,6,6 / FontSize 14 / CornerRadius 4）；
 *   - 常态：填充 #B3FFFFFF，上/左/右 1px #0F000000 描边，底边 1px #72000000 加深；
 *   - hover：填充 #80F9F9F9（dump TextControlBackgroundPointerOver）；
 *   - 聚焦：填充 #FFFFFF（dump TextControlBackgroundFocused），底边 2px 强调色 #0067C0 下划线；
 *   - 文字 #E4000000、占位符 #9E000000、选区 #0078D4（对齐 dump Foreground/SelectionHighlightColor）。
 * 尺寸/数字输入由调用方决定；视图只负责外观与输入转发。
 */
import { ACCENT, TEXT_MAIN } from '../Common';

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
  @Param onTextChange: (value: string) => void = () => {};

  @Local private hovered: boolean = false;
  @Local private focused: boolean = false;

  private pickFill(): ResourceColor {
    if (this.focused) {
      return $r('app.color.fluent_solid_bg_quarternary');
    }
    return this.hovered ? $r('app.color.fluent_control_fill_secondary') : $r('app.color.fluent_control_fill_default');
  }

  private pickBottomStroke(): ResourceColor {
    return this.focused ? ACCENT : $r('app.color.fluent_control_strong_stroke');
  }

  build() {
    TextInput({ text: this.text, placeholder: this.placeholder })
      .width(this.boxWidth)
      .height(this.boxHeight)
      .fontSize($r('app.float.paint_font_body'))
      .fontColor(TEXT_MAIN)
      .placeholderColor($r('app.color.fluent_text_secondary'))
      .caretColor(TEXT_MAIN)
      .selectedBackgroundColor($r('app.color.fluent_accent_selected_text_bg'))
      .type(this.numeric ? InputType.Number : InputType.Normal)
      .padding({ left: 10, right: 6, top: 5, bottom: 6 })
      .borderRadius($r('app.float.paint_radius_control'))
      .backgroundColor(this.pickFill())
      .border({
        width: { left: 1, right: 1, top: 1, bottom: this.focused ? 2 : 1 },
        color: {
          left: $r('app.color.fluent_control_stroke_default'),
          right: $r('app.color.fluent_control_stroke_default'),
          top: $r('app.color.fluent_control_stroke_default'),
          bottom: this.pickBottomStroke()
        }
      })
      .hoverEffect(HoverEffect.None)
      .onHover((isHover: boolean) => {
        this.hovered = isHover;
      })
      .onFocus(() => {
        this.focused = true;
      })
      .onBlur(() => {
        this.focused = false;
      })
      .onChange((value: string) => {
        this.onTextChange(value);
      })
  }
}