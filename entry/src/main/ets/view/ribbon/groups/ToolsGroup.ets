/**
 * 工具组：折叠(L3+)时单项下拉；展开 2行×3列
 */
import { paint, PaintTool } from '../../../model/PaintModel';
import { IconButton, GroupCaption } from '../../Common';
import { CollapsedItem } from '../CollapsedItem';

@ComponentV2
export struct ToolsGroup {
  @Param collapsed: number = 0;

  build() {
    if (this.collapsed >= 3) {
      Column() {
        Blank()
        CollapsedItem({
          icon: $r('app.media.paint_tools'),
        })
        Blank()
        GroupCaption({ label: '工具' })
      }
      .height('100%')
    } else {
      Column({ space: 2 }) {
        Row({ space: 2 }) {
          IconButton({
            icon: $r('app.media.paint_pencil_tool'),
            iconSize: 17,
            btnW: 36,
            btnH: 40,
            selected: paint.tool === PaintTool.Pencil,
            onTap: () => {
              paint.setTool(PaintTool.Pencil);
            }
          })
          IconButton({
            icon: $r('app.media.paint_fill_tool'),
            iconSize: 17,
            btnW: 36,
            btnH: 40,
            selected: paint.tool === PaintTool.Fill,
            onTap: () => {
              paint.setTool(PaintTool.Fill);
            }
          })
          IconButton({
            icon: $r('app.media.paint_text_tool'),
            iconSize: 17,
            btnW: 36,
            btnH: 40,
            selected: paint.tool === PaintTool.Text,
            onTap: () => {
              paint.setTool(PaintTool.Text);
            }
          })
        }
        Row({ space: 2 }) {
          IconButton({
            icon: $r('app.media.paint_eraser_tool'),
            iconSize: 17,
            btnW: 36,
            btnH: 40,
            selected: paint.tool === PaintTool.Eraser,
            onTap: () => {
              paint.setTool(PaintTool.Eraser);
            }
          })
          IconButton({
            icon: $r('app.media.paint_color_picker_tool'),
            iconSize: 17,
            btnW: 36,
            btnH: 40,
            selected: paint.tool === PaintTool.Picker,
            onTap: () => {
              paint.setTool(PaintTool.Picker);
            }
          })
          IconButton({
            icon: $r('app.media.paint_magnifier_tool'),
            iconSize: 17,
            btnW: 36,
            btnH: 40,
            selected: paint.tool === PaintTool.Magnifier,
            onTap: () => {
              paint.setTool(PaintTool.Magnifier);
            }
          })
        }
        Blank()
        GroupCaption({ label: '工具' })
      }
      .height('100%')
    }
  }
}
