/**
 * 状态栏：画布尺寸 + 旋转画布 / 缩放百分比 / 缩放滑条 / 缩放按钮
 */
import { paint } from '../model/PaintModel';
import { IconButton } from './Common';
import { HSlider } from './widgets/HSlider';

@ComponentV2
export struct PaintStatusBar {
  build() {
    Row() {
      Image($r('app.media.paint_canvas_size'))
        .width(13)
        .height(13)
        .draggable(false)
      Text(`${paint.canvasW} × ${paint.canvasH}像素`)
        .fontSize(12)
        .fontColor($r('app.color.paint_text_status'))
        .margin({ left: 7 })

      Blank()

      IconButton({
        icon: $r('app.media.paint_rotate_right'),
        iconSize: 15,
        btnW: 30,
        btnH: 28,
        onTap: () => {
          const w = paint.canvasW;
          paint.canvasW = paint.canvasH;
          paint.canvasH = w;
        }
      })

      // 缩放百分比框
      Row() {
        Text(`${Math.round(paint.zoom)}%`)
          .fontSize(12)
          .fontColor($r('app.color.paint_text_status_secondary'))
        Image($r('app.media.paint_caret'))
          .width(8)
          .height(8)
          .draggable(false)
          .margin({ left: 5 })
      }
      .height(26)
      .padding({ left: 10, right: 8 })
      .borderRadius(5)
      .border({ width: 1, color: $r('app.color.paint_input_border') })
      .backgroundColor($r('app.color.paint_surface_white'))
      .margin({ left: 8 })
      .alignItems(VerticalAlign.Center)

      IconButton({
        icon: $r('app.media.paint_zoom_out'),
        iconSize: 15,
        btnW: 30,
        btnH: 28,
        disabled: paint.zoom <= 10,
        onTap: () => {
          paint.zoom = Math.max(10, paint.zoom - 10);
        }
      })

      // 缩放滑条（自定义组件，与左侧浮动滑条同一视觉）
      HSlider({
        getValue: (): number => paint.zoom,
        setValue: (v: number): void => {
          paint.zoom = Math.round(v);
        },
        len: 130,
        minValue: 10,
        maxValue: 500,
        step: 5
      })
        .margin({ left: 4, right: 4 })

      IconButton({
        icon: $r('app.media.paint_zoom_in'),
        iconSize: 15,
        btnW: 30,
        btnH: 28,
        disabled: paint.zoom >= 500,
        onTap: () => {
          paint.zoom = Math.min(500, paint.zoom + 10);
        }
      })
    }
    .width('100%')
    .height(38)
    .padding({ left: 14, right: 14 })
    .backgroundColor(Color.Transparent)
    .border({ width: { top: 1 }, color: $r('app.color.paint_status_border') })
    .alignItems(VerticalAlign.Center)
  }
}
