/**
 * 图像组：折叠(L2+)时单项下拉；展开 2行×3列（裁剪/旋转/背景消除/翻转 + 重设大小绝对定位第三列）
 */
import { paint, PaintTool } from '../../../model/PaintModel';
import { IconButton, CompactDropButton, GroupCaption } from '../../Common';
import { CollapsedItem } from '../CollapsedItem';

@ComponentV2
export struct ImageGroup {
  @Param collapsed: number = 0;

  build() {
    if (this.collapsed >= 2) {
      Column() {
        Blank()
        CollapsedItem({
          icon: $r('app.media.paint_copy_image'),
        })
        Blank()
        GroupCaption({ label: '图像' })
      }
      .height('100%')
    } else {
      Column({ space: 8 }) {
        Row({ space: 8 }) {
          IconButton({
            icon: $r('app.media.paint_crop'),
            iconSize: 17,
            btnW: 32,
            btnH: 32,
            onTap: () => {
              paint.setTool(PaintTool.Crop);
            }
          })
          CompactDropButton({
            icon: $r('app.media.paint_rotate_right'),
            iconSize: 17
          })
        }
        Row({ space: 8 }) {
          IconButton({
            icon: $r('app.media.paint_bgremoval'),
            iconSize: 19,
            btnW: 32,
            btnH: 32
          })
          CompactDropButton({
            icon: $r('app.media.paint_flip'),
            iconSize: 17
          })
        }
        // 重设大小：第三列，绝对定位垂直居中于两行之间（与原版一致）
        IconButton({
          icon: $r('app.media.paint_resize'),
          iconSize: 17,
          btnW: 32,
          btnH: 32,
          onTap: () => {
            paint.setTool(PaintTool.Resize);
          }
        })
        .position({ x: 102, y: 20 })
        Blank()
        GroupCaption({ label: '图像' })
      }
      .width(134)
      .height('100%')
    }
  }
}
