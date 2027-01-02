/**
 * 标题栏：应用图标 + 「无标题 - 画图」 + 窗口控制按钮
 */
import { WindowCaptionButton, TITLE_BG } from './Common';
import { paint } from '../model/PaintModel';

@ComponentV2
export struct PaintTitleBar {
  build() {
    Row() {
      Image($r('app.media.paint_app_icon'))
        .width(16)
        .height(16)
        .draggable(false)
        .margin({ left: 14 })
      Text(paint.document.title)
        .fontSize(12)
        .fontColor($r('app.color.paint_text_title'))
        .margin({ left: 9 })
        .maxLines(1)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
      Blank()
      WindowCaptionButton({ kind: 'min' })
      WindowCaptionButton({ kind: 'max' })
      WindowCaptionButton({ kind: 'close' })
    }
    .width('100%')
    .height(40)
    .backgroundColor(Color.Transparent)
    .alignItems(VerticalAlign.Center)
  }
}
