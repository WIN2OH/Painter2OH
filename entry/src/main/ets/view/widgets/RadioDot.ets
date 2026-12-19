/**
 * 单选圆点 + 单选项（可复用）。
 * 外观对齐 Win11 画图「映像属性」：未选中=白底灰环；选中=实心强调色厚环 + 白色内孔（无独立圆点）。
 */
import { ACCENT } from '../Common';

/** 纯圆点：checked 控制样式 */
@Component
export struct RadioDot {
  @Prop checked: boolean = false;
  diameter: number = 20;

  build() {
    Stack() {
      Circle({ width: this.diameter, height: this.diameter })
        .fill(this.checked ? ACCENT : $r('app.color.paint_surface_white'))
        .stroke(this.checked ? ACCENT : $r('app.color.paint_radio_border'))
        .strokeWidth(this.checked ? 0 : 1.5)
      if (this.checked) {
        // 内孔：直径约一半 → 形成原版的粗蓝环
        Circle({ width: this.diameter * 0.5, height: this.diameter * 0.5 })
          .fill($r('app.color.paint_surface_white'))
      }
    }
    .width(this.diameter)
    .height(this.diameter)
  }
}

/** 单选项：圆点 + 文字，整行可点 */
@Component
export struct RadioOption {
  label: string = '';
  @Prop checked: boolean = false;
  onTap: () => void = () => {};

  build() {
    Row({ space: 8 }) {
      RadioDot({ checked: this.checked })
      Text(this.label)
        .fontSize($r('app.float.paint_font_body'))
        .fontColor($r('app.color.paint_text_main'))
    }
    .width('100%')
    .height(32)
    .onClick(() => this.onTap())
  }
}
