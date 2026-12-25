/**
 * 层组：垂直居中；L5 时折叠为下拉。点击图标切换右侧图层面板。
 */
import { layers } from '../../../engine/layers/LayerState';
import { IconButton, GroupCaption } from '../../Common';
import { CollapsedItem } from '../CollapsedItem';
/** 面板开关 */
function togglePanel(): void {
  layers.open = !layers.open;
}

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
            btnH: 38,
            selected: layers.open,
            onTap: () => togglePanel()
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
          selected: layers.open,
          onTap: () => togglePanel()
        })
        Blank()
        GroupCaption({ label: '层' })
      }
      .height('100%')
    }
  }
}
