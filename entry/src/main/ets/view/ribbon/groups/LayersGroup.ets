/**
 * 层组：垂直居中；L5 时折叠为下拉
 */
import { paint, PaintTool } from '../../../model/PaintModel';
import { IconButton, GroupCaption } from '../../Common';
import { CollapsedItem } from '../CollapsedItem';

@ComponentV2
export struct LayersGroup {
  @Param collapsed: number = 0;

  build() {
    if (this.collapsed < 5) {
      Column() {
        Column() {
          IconButton({
            icon: $r('app.media.paint_layers'),
            iconSize: 22,
            btnW: 38,
            btnH: 38
          })
        }
        .height(78)
        .justifyContent(FlexAlign.Center)
        Blank()
        GroupCaption({ label: '层' })
      }
      .height('100%')
    } else {
      Column() {
        CollapsedItem({
          icon: $r('app.media.paint_layers'),
        })
        Blank()
        GroupCaption({ label: '层' })
      }
      .height('100%')
    }
  }
}
