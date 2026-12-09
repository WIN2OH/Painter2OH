/**
 * 竖直滑条（自定义，模仿 Win11 画图浮动滑条；从 PaintCanvasArea 抽出）
 */
import { ACCENT } from '../Common';

@ComponentV2
export struct VSlider {
  @Param getValue: () => number = () => 0;
  @Param setValue: (v: number) => void = (v: number) => {};
  /** 滑条长度；容器高度不足时由父级按可用高度传入更小值（自动缩短） */
  @Param len: number = 300;
  @Param fillColor: ResourceColor = ACCENT;
  @Param trackColor: ResourceColor = $r('app.color.paint_slider_track');
  private readonly THUMB: number = 20;  // 白色滑块盘直径
  private readonly DOT: number = 10;    // 盘内强调色圆点直径
  private readonly DOT_HOVER: number = 12;    // 盘内强调色圆点悬浮直径
  private readonly DOT_PRESSED: number = 8;    // 盘内强调色圆点按压直径
  private readonly RAIL: number = 4;    // 轨道宽度
  private readonly CARD_W: number = 40;
  private startVal: number = 0;
  private startY: number = 0;

  @Local private hovered: boolean = false;
  @Local private pressed: boolean = false;

  private clamp(v: number): number {
    return Math.max(0, Math.min(100, v));
  }

  /** 滑块圆心 Y（100 在上，0 在下） */
  private thumbCY(): number {
    return (this.len - this.THUMB) * (1 - this.getValue() / 100) + this.THUMB / 2;
  }

  build() {
    Stack({ alignContent: Alignment.TopStart }) {
      // 未填充轨道（灰，同原版 ControlStrongFillColorDefault）
      Column()
        .width(this.RAIL)
        .height(this.len)
        .backgroundColor(this.trackColor)
        .borderRadius(this.RAIL / 2)
        .position({ x: (this.CARD_W - this.RAIL) / 2, y: 0 })
      // 已填充部分（强调色，自滑块中心向下到底部）
      Column()
        .width(this.RAIL)
        .height(this.len - this.thumbCY())
        .backgroundColor(this.fillColor)
        .borderRadius(this.RAIL / 2)
        .position({ x: (this.CARD_W - this.RAIL) / 2, y: this.thumbCY() })
      // 滑块：白色圆盘 + 强调色圆点（同原版浅色滑条）
      Circle()
        .width(this.THUMB)
        .height(this.THUMB)
        .fill($r('app.color.paint_surface_white'))
        .position({
          x: (this.CARD_W - this.THUMB) / 2,
          y: this.thumbCY() - this.THUMB / 2
        })
        .strokeWidth(1)
        .stroke($r('app.color.fluent_control_stroke_default'))
        .onHover((hovered: boolean) => {
          this.hovered = hovered;
        })
        .onTouch((touch: TouchEvent) => {
          if (touch.type === TouchType.Down) {
            this.pressed = true;
          } else if (touch.type === TouchType.Up) {
            this.pressed = false;
          }
        })
      Circle()
        .width(this.pressed ? this.DOT_PRESSED : this.hovered ? this.DOT_HOVER : this.DOT)
        .height(this.pressed ? this.DOT_PRESSED : this.hovered ? this.DOT_HOVER : this.DOT)
        .animation({ duration: 200, curve: Curve.EaseOut })
        .fill(this.fillColor)
        .position({
          x: this.pressed ? (this.CARD_W - this.DOT_PRESSED) / 2 : this.hovered ? (this.CARD_W - this.DOT_HOVER) / 2 : (this.CARD_W - this.DOT) / 2,
          y: this.pressed ? this.thumbCY() - this.DOT_PRESSED / 2 : this.hovered ? this.thumbCY() - this.DOT_HOVER / 2 : this.thumbCY() - this.DOT / 2
        })
        .onHover((hovered: boolean) => {
          this.hovered = hovered;
        })
        .onTouch((touch: TouchEvent) => {
          if (touch.type === TouchType.Down) {
            this.pressed = true;
          } else if (touch.type === TouchType.Up) {
            this.pressed = false;
          }
        })
    }
    .width(this.CARD_W)
    .height(this.len)
    .gesture(
      PanGesture({ fingers: 1, direction: PanDirection.Vertical, distance: 1 })
        .onActionStart((e: GestureEvent) => {
          this.startVal = this.getValue();
          this.startY = e.fingerList[0].localY;
        })
        .onActionUpdate((e: GestureEvent) => {
          const dy: number = e.fingerList[0].localY - this.startY;
          this.setValue(this.clamp(this.startVal - dy / (this.len - this.THUMB) * 100));
        })
    )
    .onClick((e: ClickEvent) => {
      this.setValue(this.clamp(100 - (e.y - this.THUMB / 2) / (this.len - this.THUMB) * 100));
    })
  }
}
