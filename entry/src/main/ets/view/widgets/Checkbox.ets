/**
 * 复选框（可复用），外观严格对齐 Win11 画图 / WinUI 3 CheckBox：
 *   - 方框 20×20、圆角 4、1px 描边；
 *   - 未选中：填充 #06000000（fluent_control_alt_fill_secondary）+ 描边 #72000000（fluent_control_strong_stroke）；
 *   - 选中：强调色 #0067C0 填充 + 白色对勾；半选：强调色填充 + 白色横线；
 *   - 标签 14fp、文本色 #E4000000，方框与文字间距 8（对齐 Padding 8,5,0,0 的 ContentPresenter 左边距）；
 *   - 整行高 32、整行可点（点文字同样切换），指针悬停时方框转为 #80F9F9F9。
 * 数据来源：UI_Dump\复选框.txt（NormalRectangle 20×20 / Fill #06000000 / Stroke #72000000 / StrokeThickness 1，
 *           文案 FontSize 14 / Foreground #E4000000 / MinWidth 120 / MinHeight 32）
 *           UI_Dump\文字编辑.txt「背景填充」CheckBox（120×32、方框 (855,165)20×20、文字 (883,163)）。
 */
import { TEXT_MAIN } from '../Common';

@ComponentV2
export struct PaintCheckbox {
  /** 选中态 */
  @Param checked: boolean = false;
  /** 半选态（优先于 checked，显示横线） */
  @Param indeterminate: boolean = false;
  /** 标签文字；为空则只渲染方框 */
  @Param label: string = '';
  /** 方框边长（原版 20） */
  @Param boxSize: number = 20;
  /** 标签字号（原版 14） */
  @Param labelSize: number = 14;
  /** 行宽（原版 MinWidth 120） */
  @Param rowW: number = 120;
  /** 行高（原版 MinHeight 32） */
  @Param rowH: number = 32;
  @Param disabled: boolean = false;
  /** 切换回调：传出切换后的目标值（取反由父级决定也可，这里已取反） */
  @Param onToggle: (v: boolean) => void = (_v: boolean) => {};

  @Local private hov: boolean = false;

  build() {
    Row({ space: 8 }) {
      // 方框 + 勾选符号
      Stack() {
        Column()
          .width(this.boxSize)
          .height(this.boxSize)
          .borderRadius($r('app.float.paint_radius_control'))
          .backgroundColor(this.pickFill())
          .border({ width: 1, color: this.pickStroke() })
        if (this.indeterminate) {
          // 半选横线（系统 minus 字形，Stack 自动居中）
          SymbolGlyph($r('sys.symbol.minus'))
            .fontSize(this.boxSize * 0.9)
            .fontWeight(FontWeight.Medium)
            .fontColor([this.pickGlyph()])
        } else if (this.checked) {
          // 对勾（系统 checkmark 字形，Stack 自动居中；Path 在 Stack 里会贴左上角，故不用）
          SymbolGlyph($r('sys.symbol.checkmark'))
            .fontSize(this.boxSize * 0.9)
            .fontWeight(FontWeight.Medium)
            .fontColor([this.pickGlyph()])
        }
      }
      .width(this.boxSize)
      .height(this.boxSize)

      if (this.label.length > 0) {
        Text(this.label)
          .fontSize(this.labelSize)
          .fontColor(this.disabled ? $r('app.color.fluent_text_disabled') : TEXT_MAIN)
          .maxLines(1)
      }
    }
    .width(this.rowW)
    .height(this.rowH)
    .alignItems(VerticalAlign.Center)
    .hoverEffect(HoverEffect.None)
    .onHover((h: boolean) => {
      this.hov = h && !this.disabled;
    })
    .onClick(() => {
      if (!this.disabled) {
        this.onToggle(!this.checked);
      }
    })
  }

  /** 方框填充色 */
  private pickFill(): ResourceColor {
    if (this.disabled) {
      return $r('app.color.fluent_control_alt_fill_secondary');
    }
    if (this.checked || this.indeterminate) {
      return $r('app.color.fluent_accent_fill_default');
    }
    return this.hov ? $r('app.color.fluent_control_fill_secondary') : $r('app.color.fluent_control_alt_fill_secondary');
  }

  /** 方框描边色 */
  private pickStroke(): ResourceColor {
    if (this.disabled) {
      return $r('app.color.fluent_control_stroke_secondary');
    }
    if (this.checked || this.indeterminate) {
      return $r('app.color.fluent_accent_fill_default');
    }
    return $r('app.color.fluent_control_strong_stroke');
  }

  /** 勾选/半选符号色 */
  private pickGlyph(): ResourceColor {
    return this.disabled ? $r('app.color.fluent_text_disabled') : $r('app.color.fluent_text_on_accent');
  }
}

