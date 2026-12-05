/**
 * 命令栏：文件 / 编辑 / 查看 + 保存 / 复制图像 / 撤销 / 重做 … 反馈 / 设置
 */
import { paint } from '../model/PaintModel';
import { history } from '../engine/PaintCommand';
import { IconButton, TextMenuButton, VDivider, BAR_BG } from './Common';

@ComponentV2
export struct PaintCommandBar {
  build() {
    Row() {
      TextMenuButton({ label: '文件' })
      TextMenuButton({ label: '编辑' })
      TextMenuButton({ label: '查看' })

      VDivider({ lineHeight: 22 }).margin({ left: 10, right: 4 })

      IconButton({ icon: $r('app.media.paint_save'), iconSize: 18, btnW: 34, btnH: 32 })
      IconButton({ icon: $r('app.media.paint_share'), iconSize: 18, btnW: 34, btnH: 32 })
      IconButton({
        icon: $r('app.media.paint_undo'),
        iconSize: 18,
        btnW: 34,
        btnH: 32,
        disabled: !history.canUndo,
        onTap: () => history.undo()
      })
      IconButton({
        icon: $r('app.media.paint_redo'),
        iconSize: 18,
        btnW: 34,
        btnH: 32,
        disabled: !history.canRedo,
        onTap: () => history.redo()
      })

      Blank()

      IconButton({ icon: $r('app.media.paint_feedback'), iconSize: 18, btnW: 34, btnH: 32 })
      IconButton({ icon: $r('app.media.paint_settings'), iconSize: 18, btnW: 34, btnH: 32 })
    }
    .width('100%')
    .height(38)
    .padding({ left: 8, right: 8 })
    .backgroundColor(Color.Transparent)
    .alignItems(VerticalAlign.Center)
  }
}
