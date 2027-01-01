import { paint } from '../../model/PaintModel';
import { PaintTool } from '../../model/PaintTypes';
import { Preview } from '../../engine/render/Preview';
import { MainCanvas } from '../../engine/render/MainCanvas';
import { enterBlurClear } from '../../engine/selection/SelectionCommands';
import { VSlider } from '../widgets/VSlider';
import { SCROLL_BAR_SIZE } from '../widgets/CanvasScrollBar';
import { ACCENT } from '../Common';
import { BlurClearSession } from '../../engine/image/BlurClearSession';
/** 浮动滑条：最大长度（vp，原版卡片 366 高 = 316 + 固定占用 50） */
const SLIDER_MAX_LEN = 316;
/** 浮动滑条卡片除滑条外的固定占用：上下内边距 12+14 + 图标 16 + 图标下间距 8 */
const SLIDER_CARD_CHROME = 50;
/** 橡皮「生成式清除」按钮块（28 高 + 6 上间距）：仅橡皮的大小卡需要，另一张卡用留白补齐等高 */
const SLIDER_MAGIC_BTN_BLOCK = 34;
/** 滑条卡片与画布视口上下的留白总量（vp）；最小长度略大于滑块盘直径，保证滑块仍可拖动 */
const SLIDER_VIEW_GAP = 12;
const SLIDER_MIN_LEN = 24;

export function hasCanvasSliders(tool: PaintTool): boolean {
  return tool === PaintTool.Pencil || tool === PaintTool.Brush || tool === PaintTool.Eraser || tool === PaintTool.Fill;
}

@ComponentV2
export struct CanvasSliders {
  @Param areaH: number = 0;
  @Param horizontalBar: boolean = false;
  @Param tool: PaintTool = PaintTool.Pencil;

  /**
   * 浮动滑条长度：画布区足够高时保持原版 316；不足时随容器缩短
   * （扣除卡片固定占用、上下留白，并避开横向滚动条），避免卡片上下被裁剪。
   * 首帧 areaH 尚未上报时按最大长度渲染，布局完成后自动收敛。
   */
  private sliderLen(): number {
    if (this.areaH <= 0) {
      return SLIDER_MAX_LEN;
    }
    const reserved = SLIDER_CARD_CHROME + SLIDER_VIEW_GAP
      + (paint.tool === PaintTool.Eraser ? SLIDER_MAGIC_BTN_BLOCK : 0)
      + (this.horizontalBar ? SCROLL_BAR_SIZE : 0);
    return Math.max(SLIDER_MIN_LEN, Math.min(SLIDER_MAX_LEN, Math.floor(this.areaH - reserved)));
  }
  private cancelBlurClear(): void {
    BlurClearSession.cancel();
    paint.blurClearMode = false;
    paint.blurClearSubtract = false;
    Preview.clear();
    MainCanvas.refresh();
  }

  build() {
    Row({ space: 8 }) {
      if (this.tool === PaintTool.Fill) {
          Column() {
            Image($r('app.media.paint_fill_tool'))
              .width(16)
              .height(16)
              .draggable(false)
              .margin({ bottom: 8 })
              .opacity(0.75)
            VSlider({
              getValue: (): number => paint.fillTolerance,
              setValue: (v: number): void => {
                paint.fillTolerance = Math.round(v);
              },
              len: this.sliderLen()
            })
          }
          .padding({ top: 12, bottom: 14 })
          .backgroundColor($r('app.color.paint_slider_card_bg'))
          .backgroundBlurStyle(BlurStyle.Thick)
          .borderRadius($r('app.float.paint_radius_slider_card'))
          .shadow({ radius: 6, color: $r('app.color.paint_slider_card_shadow'), offsetY: 1 })
      } else {
          Column() {
            Image($r('app.media.paint_size_button_icon'))
              .width(16)
              .height(16)
              .draggable(false)
              .margin({ bottom: 8 })
              .opacity(0.75)
            VSlider({
              getValue: (): number => paint.sizeOfTool(paint.tool),
              setValue: (v: number): void => {
                paint.setSizeOfTool(paint.tool, Math.round(v));
              },
              len: paint.tool === PaintTool.Eraser ? this.sliderLen() - SLIDER_MAGIC_BTN_BLOCK : this.sliderLen()
            })
            Blank()
            if (paint.tool === PaintTool.Eraser) {
              // 原版 magicEraserButton 位于大小卡内部、滑轨下方（28×28，无底色）。
              Button() {
                Image($r('app.media.paint_generative_erase')).width(16).height(16)
              }
              .width(28)
              .height(28)
              .margin({ top: 6 })
              .type(ButtonType.Normal)
              .backgroundColor(paint.blurClearMode ? $r('app.color.fluent_subtle_fill_secondary') : Color.Transparent)
              .border({ width: 1, color: paint.blurClearMode ? ACCENT : Color.Transparent })
              .clip(true)
              .borderRadius($r('app.float.paint_radius_control'))
              .stateEffect(true)
              .accessibilityText('生成式清除')
              .onClick(() => {
                  if (paint.blurClearMode) {
                    this.cancelBlurClear();
                  } else {
                    enterBlurClear();
                  }
              })
            }
          }
          .padding({ top: 12, bottom: 14 })
          .backgroundColor($r('app.color.paint_slider_card_bg'))
          .backgroundBlurStyle(BlurStyle.Thick)
          .borderRadius($r('app.float.paint_radius_slider_card'))
          .shadow({ radius: 6, color: $r('app.color.paint_slider_card_shadow'), offsetY: 1 })
        if (!(this.tool === PaintTool.Eraser && paint.blurClearMode)) {
            Column() {
              Image($r('app.media.paint_opacity_icon'))
                .width(16)
                .height(16)
                .draggable(false)
                .margin({ bottom: 8 })
                .opacity(0.75)
              VSlider({
                getValue: (): number => paint.opacityOfTool(paint.tool),
                setValue: (v: number): void => {
                  paint.setOpacityOfTool(paint.tool, Math.round(v));
                },
                len: this.sliderLen()
              })
            }
            .padding({ top: 12, bottom: 14 })
            .backgroundColor($r('app.color.paint_slider_card_bg'))
            .backgroundBlurStyle(BlurStyle.Thick)
            .borderRadius($r('app.float.paint_radius_slider_card'))
            .shadow({ radius: 6, color: $r('app.color.paint_slider_card_shadow'), offsetY: 1 })
        }
      }
    }
    .height('100%')
    .alignItems(VerticalAlign.Center)
    .padding({ left: 12 })
      // 避免空白部分遮挡绘图区
    .hitTestBehavior(HitTestMode.Transparent)
  }
}
