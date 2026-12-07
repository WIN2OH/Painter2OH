/**
 * 画布滚动条（复刻原版画图 ScrollBar 外观，见 UI_Dump\滚动条.txt/.png）：
 * - 宽/高 12vp，两端 12×12 三角箭头按钮，中间浅灰轨道，灰色圆角滑块（6vp 粗）
 * - 仅当内容在某一方向超出视口时，由画布区条件渲染该方向滚动条（常驻，不自动隐藏）
 * - 交互：拖拽滑块、点击箭头小幅滚动、点击轨道空白页滚动
 * 纯展示 + 回调，滚动位置由父组件持有的 Scroller 统一管理。
 */

export const SCROLL_BAR_SIZE: number = 12;
const ARROW_SIZE: number = 12;
const THUMB_THICK: number = 6;
const THUMB_MIN: number = 24;
const ARROW_STEP: number = 16;

@Builder
function upTriangle() {
  Path()
    .width(7)
    .height(4)
    .commands('M0 4 L3.5 0 L7 4 Z')
    .hitTestBehavior(HitTestMode.None)
    .fill($r('app.color.paint_slider_track'))
}

@Builder
function downTriangle() {
  Path()
    .width(7)
    .height(4)
    .commands('M0 0 L7 0 L3.5 4 Z')
    .hitTestBehavior(HitTestMode.None)
    .fill($r('app.color.paint_slider_track'))
}

@Builder
function leftTriangle() {
  Path()
    .width(4)
    .height(7)
    .commands('M4 0 L0 3.5 L4 7 Z')
    .hitTestBehavior(HitTestMode.None)
    .fill($r('app.color.paint_slider_track'))
}

@Builder
function rightTriangle() {
  Path()
    .width(4)
    .height(7)
    .commands('M0 0 L4 3.5 L0 7 Z')
    .hitTestBehavior(HitTestMode.None)
    .fill($r('app.color.paint_slider_track'))
}

/** 竖直滚动条 */
@ComponentV2
export struct VScrollBar {
  /** 滚动视口高度（vp，已扣除横向滚动条占用） */
  @Param viewport: number = 0;
  /** 内容高度（vp） */
  @Param content: number = 0;
  /** 当前纵向偏移（vp） */
  @Param scrollOffset: number = 0;
  @Param onScrollTo: (v: number) => void = (_v: number) => {};
  @Local private hovUp: boolean = false;
  @Local private hovDown: boolean = false;
  private dragStartOffset: number = 0;
  private dragStartY: number = 0;

  private maxOffset(): number {
    return Math.max(0, this.content - this.viewport);
  }

  private trackLen(): number {
    return Math.max(0, this.viewport - ARROW_SIZE * 2);
  }

  private thumbLen(): number {
    const tl = this.trackLen();
    if (tl <= 0 || this.content <= 0) {
      return 0;
    }
    const proportional = this.viewport / this.content * tl;
    return Math.max(Math.min(THUMB_MIN, tl), Math.min(tl, proportional));
  }

  private thumbPos(): number {
    const span = this.trackLen() - this.thumbLen();
    const max = this.maxOffset();
    if (span <= 0 || max <= 0) {
      return ARROW_SIZE;
    }
    const o = Math.max(0, Math.min(max, this.scrollOffset));
    return ARROW_SIZE + o / max * span;
  }

  private clampOffset(v: number): number {
    return Math.max(0, Math.min(this.maxOffset(), v));
  }

  build() {
    Stack({ alignContent: Alignment.TopStart }) {
      // 轨道底色（点击空白处翻页；箭头与滑块覆盖其上，由各自处理）
      Column()
        .width(SCROLL_BAR_SIZE)
        .height(this.viewport)
        .backgroundColor($r('app.color.paint_bar_bg'))
        .onClick((e: ClickEvent) => {
          if (this.maxOffset() <= 0) {
            return;
          }
          const p = this.thumbPos();
          const l = this.thumbLen();
          if (e.y < ARROW_SIZE || e.y > this.viewport - ARROW_SIZE) {
            return;
          }
          if (e.y >= p && e.y <= p + l) {
            return;
          }
          if (e.y < p) {
            this.onScrollTo(this.clampOffset(this.scrollOffset - this.viewport));
          } else {
            this.onScrollTo(this.clampOffset(this.scrollOffset + this.viewport));
          }
        })

      // 上箭头
      Column() {
        upTriangle()
      }
      .width(SCROLL_BAR_SIZE)
      .height(ARROW_SIZE)
      .justifyContent(FlexAlign.Center)
      .backgroundColor((this.hovUp ? $r('app.color.paint_hover_bg') : $r('app.color.paint_bar_bg')))
      .onHover((h: boolean) => {
        this.hovUp = h;
      })
      .onClick(() => {
        this.onScrollTo(this.clampOffset(this.scrollOffset - ARROW_STEP));
      })

      // 下箭头
      Column() {
        downTriangle()
      }
      .width(SCROLL_BAR_SIZE)
      .height(ARROW_SIZE)
      .justifyContent(FlexAlign.Center)
      .position({ x: 0, y: Math.max(0, this.viewport - ARROW_SIZE) })
      .backgroundColor((this.hovDown ? $r('app.color.paint_hover_bg') : $r('app.color.paint_bar_bg')))
      .onHover((h: boolean) => {
        this.hovDown = h;
      })
      .onClick(() => {
        this.onScrollTo(this.clampOffset(this.scrollOffset + ARROW_STEP));
      })

      // 滑块
      Row()
        .width(THUMB_THICK)
        .height(this.thumbLen())
        .borderRadius(THUMB_THICK / 2)
        .backgroundColor($r('app.color.paint_slider_track'))
        .position({ x: (SCROLL_BAR_SIZE - THUMB_THICK) / 2, y: this.thumbPos() })
        .gesture(
          PanGesture({ fingers: 1, direction: PanDirection.Vertical, distance: 1 })
            .onActionStart((e: GestureEvent) => {
              this.dragStartOffset = this.scrollOffset;
              this.dragStartY = e.fingerList[0].localY;
            })
            .onActionUpdate((e: GestureEvent) => {
              const span = this.trackLen() - this.thumbLen();
              if (span <= 0) {
                return;
              }
              const dy = e.fingerList[0].localY - this.dragStartY;
              this.onScrollTo(this.clampOffset(this.dragStartOffset + dy / span * this.maxOffset()));
            })
        )
    }
    .width(SCROLL_BAR_SIZE)
    .height(this.viewport)
  }
}

/** 水平滚动条 */
@ComponentV2
export struct HScrollBar {
  /** 滚动视口宽度（vp，已扣除竖向滚动条占用） */
  @Param viewport: number = 0;
  /** 内容宽度（vp） */
  @Param content: number = 0;
  /** 当前横向偏移（vp） */
  @Param scrollOffset: number = 0;
  @Param onScrollTo: (v: number) => void = (_v: number) => {};
  @Local private hovLeft: boolean = false;
  @Local private hovRight: boolean = false;
  private dragStartOffset: number = 0;
  private dragStartX: number = 0;

  private maxOffset(): number {
    return Math.max(0, this.content - this.viewport);
  }

  private trackLen(): number {
    return Math.max(0, this.viewport - ARROW_SIZE * 2);
  }

  private thumbLen(): number {
    const tl = this.trackLen();
    if (tl <= 0 || this.content <= 0) {
      return 0;
    }
    const proportional = this.viewport / this.content * tl;
    return Math.max(Math.min(THUMB_MIN, tl), Math.min(tl, proportional));
  }

  private thumbPos(): number {
    const span = this.trackLen() - this.thumbLen();
    const max = this.maxOffset();
    if (span <= 0 || max <= 0) {
      return ARROW_SIZE;
    }
    const o = Math.max(0, Math.min(max, this.scrollOffset));
    return ARROW_SIZE + o / max * span;
  }

  private clampOffset(v: number): number {
    return Math.max(0, Math.min(this.maxOffset(), v));
  }

  build() {
    Stack({ alignContent: Alignment.TopStart }) {
      // 轨道底色（点击空白处翻页；箭头与滑块覆盖其上，由各自处理）
      Row()
        .width(this.viewport)
        .height(SCROLL_BAR_SIZE)
        .backgroundColor($r('app.color.paint_bar_bg'))
        .onClick((e: ClickEvent) => {
          if (this.maxOffset() <= 0) {
            return;
          }
          const p = this.thumbPos();
          const l = this.thumbLen();
          if (e.x < ARROW_SIZE || e.x > this.viewport - ARROW_SIZE) {
            return;
          }
          if (e.x >= p && e.x <= p + l) {
            return;
          }
          if (e.x < p) {
            this.onScrollTo(this.clampOffset(this.scrollOffset - this.viewport));
          } else {
            this.onScrollTo(this.clampOffset(this.scrollOffset + this.viewport));
          }
        })

      // 左箭头
      Row() {
        leftTriangle()
      }
      .width(ARROW_SIZE)
      .height(SCROLL_BAR_SIZE)
      .justifyContent(FlexAlign.Center)
      .backgroundColor((this.hovLeft ? $r('app.color.paint_hover_bg') : $r('app.color.paint_bar_bg')))
      .onHover((h: boolean) => {
        this.hovLeft = h;
      })
      .onClick(() => {
        this.onScrollTo(this.clampOffset(this.scrollOffset - ARROW_STEP));
      })

      // 右箭头
      Row() {
        rightTriangle()
      }
      .width(ARROW_SIZE)
      .height(SCROLL_BAR_SIZE)
      .justifyContent(FlexAlign.Center)
      .position({ x: Math.max(0, this.viewport - ARROW_SIZE), y: 0 })
      .backgroundColor((this.hovRight ? $r('app.color.paint_hover_bg') : $r('app.color.paint_bar_bg')))
      .onHover((h: boolean) => {
        this.hovRight = h;
      })
      .onClick(() => {
        this.onScrollTo(this.clampOffset(this.scrollOffset + ARROW_STEP));
      })

      // 滑块
      Column()
        .width(this.thumbLen())
        .height(THUMB_THICK)
        .borderRadius(THUMB_THICK / 2)
        .backgroundColor($r('app.color.paint_slider_track'))
        .position({ x: this.thumbPos(), y: (SCROLL_BAR_SIZE - THUMB_THICK) / 2 })
        .gesture(
          PanGesture({ fingers: 1, direction: PanDirection.Horizontal, distance: 1 })
            .onActionStart((e: GestureEvent) => {
              this.dragStartOffset = this.scrollOffset;
              this.dragStartX = e.fingerList[0].localX;
            })
            .onActionUpdate((e: GestureEvent) => {
              const span = this.trackLen() - this.thumbLen();
              if (span <= 0) {
                return;
              }
              const dx = e.fingerList[0].localX - this.dragStartX;
              this.onScrollTo(this.clampOffset(this.dragStartOffset + dx / span * this.maxOffset()));
            })
        )
    }
    .width(this.viewport)
    .height(SCROLL_BAR_SIZE)
  }
}
