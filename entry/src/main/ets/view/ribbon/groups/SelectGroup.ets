/**
 * 选择组：折叠(L1+)时单项下拉
 */
import { paint, PaintTool } from '../../../model/PaintModel';
import { IconButton, GroupCaption } from '../../Common';
import { CollapsedItem } from '../CollapsedItem';

@ComponentV2
export struct SelectGroup {
  @Param collapsed: number = 0;

  build() {
    Column() {
      Blank()
      if (this.collapsed >= 1) {
        CollapsedItem({
          icon: $r('app.media.paint_rectangular_selection_large'),
          onTap: () => {
            paint.setTool(PaintTool.Select);
          }
        })
      } else {
        IconButton({
          icon: $r('app.media.paint_rectangular_selection_large'),
          iconSize: 22,
          btnW: 38,
          btnH: 38,
          selected: paint.tool === PaintTool.Select,
          onTap: () => {
            paint.setTool(PaintTool.Select);
          }
        })
      }
      Blank()
      GroupCaption({ label: '选择' })
    }
    .height('100%')
  }
}
