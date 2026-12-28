/**
 * 图像组：展开 = 2 行 × 3 列（裁剪 / 旋转▾，背景消除 / 翻转▾，重设大小定位第三列）。
 * 折叠(L2+) = 单个下拉项，浮层内容与展开态整组一致（对齐原版折叠组浮层：整组图标收进浮层，
 * 不显示组名，任一动作为文档操作后自动收起；旋转 / 翻转在浮层内以二级弹层展开）。
 * 功能：裁剪 = 裁剪到选区包围盒；旋转/翻转 = 有选区时只变换选区内容，无选区时变换整幅画布（可撤销）；重设大小 = 打开「重设大小和倾斜」对话框。
 */
import { paint } from '../../../model/PaintModel';
import { IconButton, CompactDropButton, GroupCaption } from '../../Common';
import { CollapsedItem } from '../CollapsedItem';
import { MenuRow } from '../../menubar/MenuRows';
import { ImageTransforms } from '../../../engine/image/ImageTransforms';
// OpenHarmony branch: replace this import with BackgroundRemovalOhos (no CoreVisionKit dependency).
import { removeImageBackground } from '../../../engine/image/BackgroundRemovalHms';

/** 图像组整组内容（展开态与折叠浮层共用；inFlyout=true 时不画组名、动作后收起浮层） */
@ComponentV2
struct ImageGroupBody {
  @Param inFlyout: boolean = false;
  @Param onClose: () => void = () => {};
  @Local private rotatePopup: boolean = false;
  @Local private flipPopup: boolean = false;

  /** 执行文档动作；浮层模式下动作完成即收起浮层 */
  private act(run: () => void): void {
    run();
    if (this.inFlyout) {
      this.onClose();
    }
  }

  private removeBackground(): void {
    removeImageBackground(this.getUIContext()).then((changed: boolean) => {
      if (changed && this.inFlyout) { this.onClose(); }
    });
  }

  /** 旋转菜单（原版：向右旋转 90° / 向左旋转 90° / 旋转 180° / 旋转自定义；图标为 PaintIcons 字体字形） */
  @Builder
  private rotateMenu() {
    Column() {
      MenuRow({
        icon: $r('app.media.paint_menu_rotate_right'),
        label: '向右旋转 90°',
        onTap: () => {
          this.rotatePopup = false;
          this.act((): void => {
            ImageTransforms.rotate(90);
          });
        }
      })
      MenuRow({
        icon: $r('app.media.paint_menu_rotate_left'),
        label: '向左旋转 90°',
        onTap: () => {
          this.rotatePopup = false;
          this.act((): void => {
            ImageTransforms.rotate(270);
          });
        }
      })
      MenuRow({
        icon: $r('app.media.paint_menu_rotate_180'),
        label: '旋转 180°',
        onTap: () => {
          this.rotatePopup = false;
          this.act((): void => {
            ImageTransforms.rotate(180);
          });
        }
      })
      MenuRow({
        icon: $r('app.media.paint_menu_rotate_custom'),
        label: '旋转自定义',
        onTap: () => {
          this.rotatePopup = false;
          this.act((): void => {
            paint.rotateCustomOpen = true;
          });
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
          this.act((): void => {
            ImageTransforms.flip(true);
          });
        }
      })
      MenuRow({
        label: '垂直翻转',
        onTap: () => {
          this.act((): void => {
            ImageTransforms.flip(false);
          });
        }
      })
    }
    .width(180)
    .padding({ top: 4, bottom: 4 })
  }

  build() {
    Column({ space: 8 }) {
      // 第一行：裁剪 + 旋转（下拉）
      Row({ space: 8 }) {
        IconButton({
          icon: $r('app.media.paint_crop'),
          iconSize: 17,
          btnW: 32,
          btnH: 32,
          onTap: () => {
            this.act((): void => {
              ImageTransforms.crop();
            });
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

      // 第二行：背景消除 + 翻转（下拉）
      Row({ space: 8 }) {
        IconButton({
          icon: $r('app.media.paint_bgremoval'),
          iconSize: 19,
          btnW: 32,
          btnH: 32,
          onTap: () => { this.removeBackground(); }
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
          this.act((): void => {
            paint.resizeOpen = true;
          });
        }
      })
      .position({ x: 102, y: 20 })

      if (!this.inFlyout) {
        Blank()
        GroupCaption({ label: '图像' })
      }
    }
    .width(134)
    .height(this.inFlyout ? 72 : '100%')
  }
}

@ComponentV2
export struct ImageGroup {
  @Param collapsed: number = 0;
  @Local private imagePopup: boolean = false;

  /** 折叠态浮层：内容 = 展开态整组（无组名），动作后收起 */
  @Builder
  private imageFlyoutContent() {
    Column() {
      ImageGroupBody({
        inFlyout: true,
        onClose: (): void => {
          this.imagePopup = false;
        }
      })
    }
    .padding(8)
  }

  build() {
    if (this.collapsed >= 2) {
      Column() {
        Blank()
        Stack() {
          CollapsedItem({
            icon: $r('app.media.paint_copy_image'),
            onTap: () => {
              this.imagePopup = !this.imagePopup;
            }
          })
        }
        .bindPopup(this.imagePopup, {
          builder: this.imageFlyoutContent,
          placement: Placement.Bottom,
          popupColor: $r('app.color.fluent_solid_bg_tertiary'),
          radius: $r('app.float.paint_radius_card'),
          enableArrow: false,
          autoCancel: true,
          onStateChange: (e: PopupStateChangeParam) => {
            if (!e.isVisible) {
              this.imagePopup = false;
            }
          }
        })
        Blank()
        GroupCaption({ label: '图像' })
      }
      .height('100%')
    } else {
      ImageGroupBody({ inFlyout: false })
    }
  }
}
