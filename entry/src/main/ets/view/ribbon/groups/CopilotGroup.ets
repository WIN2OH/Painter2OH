/**
 * Copilot 组：垂直居中；L5 时折叠为下拉
 */
import { DropButton, GroupCaption, TEXT_SUB } from '../../Common';
import { MenuRow } from '../../menubar/MenuRows';
import { enterBlurClear } from '../../../engine/selection/SelectionCommands';
import { removeImageBackground } from '../../../engine/image/BackgroundRemovalHms';
import { CollapsedItem } from '../CollapsedItem';

@ComponentV2
export struct CopilotGroup {
  @Param collapsed: number = 0;
  @Local private menuOpen: boolean = false;

  @Builder
  private copilotMenu() {
    Column() {
      Text('生成').fontSize($r('app.float.paint_font_body')).fontColor(TEXT_SUB)
        .height(33).padding({ left: 10 })
      Text('编辑').fontSize($r('app.float.paint_font_body')).fontColor(TEXT_SUB)
        .height(33).padding({ left: 10 })
      MenuRow({
        icon: $r('app.media.paint_generative_erase'),
        label: '生成式清除',
        onTap: () => {
          this.menuOpen = false;
          enterBlurClear();
        }
      })
      MenuRow({
        icon: $r('app.media.paint_bgremoval'),
        label: '删除背景',
        onTap: () => {
          this.menuOpen = false;
          removeImageBackground(this.getUIContext());
        }
      })
    }
    .alignItems(HorizontalAlign.Start)
    .width(126)
    .padding(4)
  }

  build() {
    Column() {
      Stack() {
        if (this.collapsed < 5) {
          DropButton({
            icon: $r('app.media.paint_copilot'),
            iconSize: 22,
            btnW: 44,
            btnH: 52,
            onTap: () => { this.menuOpen = true; }
          })
        } else {
          CollapsedItem({
            icon: $r('app.media.paint_copilot'),
            onTap: () => { this.menuOpen = true; }
          })
        }
      }
      .margin({ top: this.collapsed < 5 ? 13 : 0 })
      .bindPopup(this.menuOpen, {
        builder: this.copilotMenu,
        placement: Placement.Bottom,
        popupColor: $r('app.color.paint_surface_white'),
        enableArrow: false,
        autoCancel: true,
        onStateChange: (e: PopupStateChangeParam) => {
          if (!e.isVisible) { this.menuOpen = false; }
        }
      })
      Blank()
      GroupCaption({ label: 'Copilot' })
    }
    .height('100%')
  }
}
