/**
 * 水平滑条（与左侧浮动滑条 VSlider 同一视觉语言：灰轨 + 强调色已填充段 + 白色圆盘 + 强调色圆点）。
 * 供状态栏缩放滑条等水平场景复用。
 */
import { ACCENT } from '../Common';

@ComponentV2
export struct HSlider {
  @Param getValue: () => number = () => 0;
  @Param setValue: (v: number) => void = (v: number) => {};
  @Param len: number = 130;
  @Param minValue: number = 0;
  @Param maxValue: number = 100;
  /** >0 时取值吸附到该步长 */
  @Param step: number = 0;
  @Param fillColor: ResourceColor = ACCENT;
  @Param trackColor: ResourceColor = $r('app.color.paint_slider_track');
  private readonly THUMB: number = 20;  // 白色滑块盘直径
  private readonly DOT: number = 10;    // 盘内强调色圆点直径
  private readonly DOT_HOVER: number = 12;    // 盘内强调色圆点悬浮直径
  private readonly DOT_PRESSED: number = 8;    // 盘内强调色圆点按压直径
  private readonly RAIL: number = 4;    // 轨道厚度
  private readonly H: number = 24;      // 组件高度
  private startVal: number = 0;
  private startX: number = 0;

  @Local private hovered: boolean = false;
  @Local private pressed: boolean = false;

  private clamp(v: number): number {
    return Math.max(this.minValue, Math.min(this.maxValue, v));
  }

  private ratio(): number {
    const span = this.maxValue - this.minValue;
    if (span <= 0) {
      return 0;
    }
    return Math.max(0, Math.min(1, (this.getValue() - this.minValue) / span));
  }

  /** 滑块圆心 X（0 在左，100% 在右） */
  private thumbCX(): number {
    return (this.len - this.THUMB) * this.ratio() + this.THUMB / 2;
  }

  private emit(v: number): void {
    let x = this.clamp(v);
    if (this.step > 0) {
      x = Math.round(x / this.step) * this.step;
      x = this.clamp(x);
    }
    this.setValue(x);
  }

  build() {
    Stack({ alignContent: Alignment.TopStart }) {
      // 未填充轨道
      Row()
        .width(this.len)
        .height(this.RAIL)
        .backgroundColor(this.trackColor)
        .borderRadius(this.RAIL / 2)
        .position({ x: 0, y: (this.H - this.RAIL) / 2 })
      // 已填充段（左端到滑块中心）
      Row()
        .width(this.thumbCX())
        .height(this.RAIL)
        .backgroundColor(this.fillColor)
        .borderRadius(this.RAIL / 2)
        .position({ x: 0, y: (this.H - this.RAIL) / 2 })
      // 滑块：白色圆盘 + 强调色圆点
      Circle()
        .width(this.THUMB)
        .height(this.THUMB)
        .fill($r('app.color.paint_surface_white'))
        .position({ x: this.thumbCX() - this.THUMB / 2, y: (this.H - this.THUMB) / 2 })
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
          x: this.pressed ? this.thumbCX() - this.DOT_PRESSED / 2 : this.hovered ? this.thumbCX() - this.DOT_HOVER / 2 : this.thumbCX() - this.DOT / 2,
          y: this.pressed ? (this.H - this.DOT_PRESSED) / 2 : this.hovered ? (this.H - this.DOT_HOVER) / 2 : (this.H - this.DOT) / 2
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
    .width(this.len)
    .height(this.H)
    .gesture(
      PanGesture({ fingers: 1, direction: PanDirection.Horizontal, distance: 1 })
        .onActionStart((e: GestureEvent) => {
          this.startVal = this.getValue();
          this.startX = e.fingerList[0].localX;
        })
        .onActionUpdate((e: GestureEvent) => {
          const dx: number = e.fingerList[0].localX - this.startX;
          const span = this.maxValue - this.minValue;
          this.emit(this.startVal + dx / (this.len - this.THUMB) * span);
        })
    )
    .onClick((e: ClickEvent) => {
      const span = this.maxValue - this.minValue;
      this.emit(this.minValue + (e.x - this.THUMB / 2) / (this.len - this.THUMB) * span);
    })
  }
}
