/**
 * Copilot 组：垂直居中；L5 时折叠为下拉
 */
import { DropButton, GroupCaption } from '../../Common';
import { CollapsedItem } from '../CollapsedItem';

@ComponentV2
export struct CopilotGroup {
  @Param collapsed: number = 0;

  build() {
    if (this.collapsed < 5) {
      Column() {
        Column() {
          DropButton({
            icon: $r('app.media.paint_copilot'),
            iconSize: 22,
            btnW: 44,
            btnH: 52
          })
        }
        .height(78)
        .justifyContent(FlexAlign.Center)
        Blank()
        GroupCaption({ label: 'Copilot' })
      }
      .height('100%')
    } else {
      Column() {
        CollapsedItem({
          icon: $r('app.media.paint_copilot'),
        })
        Blank()
        GroupCaption({ label: 'Copilot' })
      }
      .height('100%')
    }
  }
}
