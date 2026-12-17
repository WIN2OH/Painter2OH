/**
 * 图像组：折叠(L2+)时单项下拉；展开 2行×3列（裁剪/旋转/背景消除/翻转 + 重设大小绝对定位第三列）
 * 功能：裁剪 = 裁剪到选区包围盒；旋转/翻转 = 整幅变换（可撤销）；重设大小 = 打开「重设大小和倾斜」对话框。
 */
import { paint } from '../../../model/PaintModel';
import { IconButton, CompactDropButton, GroupCaption } from '../../Common';
import { CollapsedItem } from '../CollapsedItem';
import { MenuRow } from '../../menubar/MenuRows';
import { ImageTransforms } from '../../../engine/image/ImageTransforms';

@ComponentV2
export struct ImageGroup {
  @Param collapsed: number = 0;
  @Local private rotatePopup: boolean = false;
  @Local private flipPopup: boolean = false;

  /** 旋转菜单（顺时针角度；原版：向右 90° / 向左 90° / 旋转 180°） */
  @Builder
  private rotateMenu() {
    Column() {
      MenuRow({
        label: '向右旋转 90°',
        onTap: () => {
          this.rotatePopup = false;
          ImageTransforms.rotate(90);
        }
      })
      MenuRow({
        label: '向左旋转 90°',
        onTap: () => {
          this.rotatePopup = false;
          ImageTransforms.rotate(270);
        }
      })
      MenuRow({
        label: '旋转 180°',
        onTap: () => {
          this.rotatePopup = false;
          ImageTransforms.rotate(180);
        }
      })
    }
    .width(180)
    .padding({ top: 4, bottom: 4 })
  }

  /** 翻转菜单 */
  @Builder
  private flipMenu() {
    Column() {
      MenuRow({
        label: '水平翻转',
        onTap: () => {
          this.flipPopup = false;
          ImageTransforms.flip(true);
        }
      })
      MenuRow({
        label: '垂直翻转',
        onTap: () => {
          this.flipPopup = false;
          ImageTransforms.flip(false);
        }
      })
    }
    .width(180)
    .padding({ top: 4, bottom: 4 })
  }

  build() {
    if (this.collapsed >= 2) {
      Column() {
        Blank()
        Stack() {
          CollapsedItem({
            icon: $r('app.media.paint_copy_image'),
            onTap: () => {
              this.rotatePopup = !this.rotatePopup;
            }
          })
        }
        .bindPopup(this.rotatePopup, {
          builder: this.rotateMenu,
          placement: Placement.Bottom,
          popupColor: $r('app.color.paint_bar_bg'),
          enableArrow: false,
          autoCancel: true,
          onStateChange: (e: PopupStateChangeParam) => {
            if (!e.isVisible) {
              this.rotatePopup = false;
            }
          }
        })
        Blank()
        GroupCaption({ label: '图像' })
      }
      .height('100%')
    } else {
      Column({ space: 8 }) {
        Row({ space: 8 }) {
          // 裁剪：裁到选区包围盒（无选区时无操作）
          IconButton({
            icon: $r('app.media.paint_crop'),
            iconSize: 17,
            btnW: 32,
            btnH: 32,
            onTap: () => {
              ImageTransforms.crop();
            }
          })
          Stack() {
            CompactDropButton({
              icon: $r('app.media.paint_rotate_right'),
              iconSize: 17,
              onTap: () => {
                this.flipPopup = false;
                this.rotatePopup = !this.rotatePopup;
              }
            })
          }
          .bindPopup(this.rotatePopup, {
            builder: this.rotateMenu,
            placement: Placement.Bottom,
            popupColor: $r('app.color.paint_bar_bg'),
            enableArrow: false,
            autoCancel: true,
            onStateChange: (e: PopupStateChangeParam) => {
              if (!e.isVisible) {
                this.rotatePopup = false;
              }
            }
          })
        }
        Row({ space: 8 }) {
          IconButton({
            icon: $r('app.media.paint_bgremoval'),
            iconSize: 19,
            btnW: 32,
            btnH: 32
          })
          Stack() {
            CompactDropButton({
              icon: $r('app.media.paint_flip'),
              iconSize: 17,
              onTap: () => {
                this.rotatePopup = false;
                this.flipPopup = !this.flipPopup;
              }
            })
          }
          .bindPopup(this.flipPopup, {
            builder: this.flipMenu,
            placement: Placement.Bottom,
            popupColor: $r('app.color.paint_bar_bg'),
            enableArrow: false,
            autoCancel: true,
            onStateChange: (e: PopupStateChangeParam) => {
              if (!e.isVisible) {
                this.flipPopup = false;
              }
            }
          })
        }
        // 重设大小：第三列，绝对定位垂直居中于两行之间（与原版一致）
        IconButton({
          icon: $r('app.media.paint_resize'),
          iconSize: 17,
          btnW: 32,
          btnH: 32,
          onTap: () => {
            paint.resizeOpen = true;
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
