import { TEXT_MAIN } from '../Common';

/**
 * 对话框按钮（可复用），外观对齐 WinUI 3 Button / ContentDialog：
 *   - 标准按钮：填充 `#B3FFFFFF`（ControlFillColorDefault）+ 1px `#29000000` 描边，文字 `#E4000000`；
 *     hover 填充 `#80F9F9F9`，按下填充 `#4DF9F9F9`、文字 `#9E000000`；disabled 填充 `#4DF9F9F9`、文字 `#5C000000`。
 *   - 主按钮（primary，如「确定/保存」）：填充强调色 `#0067C0`、白字；disabled 填充 `#37000000`。
 *   - 几何：高 32、圆角 4、字号 14、左右内边距 11（对齐 dump Padding 11,5,11,6 / CornerRadius 4 / FontSize 14）。
 *   - `weight > 0` 时参与父 Row 的等宽分配（原版 ContentDialog 底栏按钮等宽）；否则用 `btnWidth` 固定宽度。
 * 数据来源：UI_Dump\按钮*.txt（标准按钮 #B3FFFFFF / 1px 渐变描边 / 14 号 / Padding 11,5,11,6）、
 *           UI_Dump\图像属性.txt（确定 PrimaryButton 244×32 #0067C0、取消 CloseButton 244×32、默认按钮 98×32）。
 */
@ComponentV2
export struct PaintButton {
  @Param label: string | ResourceStr = '';
  @Param icon: boolean = false;
  @Param iconImg: ResourceStr | undefined = undefined;
  @Param TabStyle: boolean = false;;
  @Param TabActive: boolean = false;
  @Param TransparentMode: boolean = false;
  /** true = 强调色主按钮 */
  @Param primary: boolean = false;
  @Param disabled: boolean = false;
  /** >0 时在父 Row 里按权重等宽分配（ContentDialog 底栏） */
  @Param weight: number = 0;
  /** weight 为 0 时的固定宽度 */
  @Param btnWidth: Length = 120;
  @Param btnHeight: number = 32;
  @Param labelSize: number = 14;
  @Param onTap: () => void = () => {};

  @Local private hover: boolean = false;
  @Local private pressed: boolean = false;

  private pickBg(): ResourceColor {
    if (this.disabled) {
      return this.primary ? $r('app.color.fluent_accent_fill_disabled') : $r('app.color.fluent_control_fill_disabled');
    }
    if (this.primary) {
      return $r('app.color.fluent_accent_fill_default');
    }
    if (this.pressed) {
      return $r('app.color.fluent_control_fill_tertiary');
    }
    return this.hover ? $r('app.color.fluent_control_fill_secondary') : $r('app.color.fluent_control_fill_default');
  }

  private pickBorder(): ResourceColor {
    if (this.disabled) {
      return $r('app.color.fluent_control_stroke_default');
    }
    return this.primary ? Color.Transparent : $r('app.color.fluent_control_stroke_secondary');
  }

  private pickText(): ResourceColor {
    if (this.disabled) {
      return $r('app.color.fluent_text_disabled');
    }
    if (this.primary) {
      return $r('app.color.fluent_text_on_accent');
    }
    return this.pressed ? $r('app.color.fluent_text_secondary') : TEXT_MAIN;
  }

  build() {
    Row() {
      Stack(){
        if (this.icon) {
          Image(this.iconImg)
            .objectFit(ImageFit.Contain)
            .draggable(false)
            .padding(4)
        }
        Text(this.label)
          .fontSize(this.labelSize)
          .fontColor(this.pickText())
          .maxLines(1)
          .textAlign(TextAlign.Center)
          .visibility(this.label !== '' ? Visibility.Visible : Visibility.None)
        if (this.TabStyle){
          Rect()
            .width(20)
            .height(4)
            .radius(2)
            .clip(true)
            .fill(this.TabActive ? $r('app.color.paint_accent') : Color.Transparent)
        }

      }
      .align(Alignment.Bottom)
    }
    .width(this.btnWidth)
    .layoutWeight(this.weight)
    .height(this.btnHeight)
    .justifyContent(FlexAlign.Center)
    .alignItems(VerticalAlign.Center)
    .padding({ left: 11, right: 11 })
    .borderRadius($r('app.float.paint_radius_control'))
    .backgroundColor(this.TransparentMode ? Color.Transparent : this.pickBg())
    .border({ width: 1, color: this.TransparentMode ? Color.Transparent : this.pickBorder() })
    .hoverEffect(HoverEffect.None)
    .enabled(!this.disabled)
    .onHover((h: boolean) => {
      this.hover = h;
    })
    .onTouch((e: TouchEvent) => {
      if (e.type === TouchType.Down) {
        this.pressed = true;
      } else if (e.type === TouchType.Up || e.type === TouchType.Cancel) {
        this.pressed = false;
      }
    })
    .onClick(() => {
      if (!this.disabled) {
        this.onTap();
      }
    })
  }
}
