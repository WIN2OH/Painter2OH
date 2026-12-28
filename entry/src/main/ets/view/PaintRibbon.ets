/**
 * 功能区（Ribbon）：折叠档位计算 + 8 组排列（组内容在各 groups/ 文件）
 * 档位表（对齐原版）：
 *   L0 ≥1080 全展开 | L1 ≥1065 选择折叠 | L2 ≥745 图像+形状折叠
 *   L3 ≥647 工具+画笔折叠 | L4 ≥345 颜色折叠 | L5 <345 全折叠可横滚
 * 档位宽度不含右侧固定的显示模式按钮。
 * 弹窗已改用系统 bindPopup（挂在各组按钮容器上）。
 */
import { SelectGroup } from './ribbon/groups/SelectGroup';
import { ImageGroup } from './ribbon/groups/ImageGroup';
import { ToolsGroup } from './ribbon/groups/ToolsGroup';
import { BrushGroup } from './ribbon/groups/BrushGroup';
import { ShapesGroup } from './ribbon/groups/ShapesGroup';
import { ColorsGroup } from './ribbon/groups/ColorsGroup';
import { CopilotGroup } from './ribbon/groups/CopilotGroup';
import { LayersGroup } from './ribbon/groups/LayersGroup';
import { IconButton, VDivider } from './Common';
import { MenuCheckRow } from './menubar/MenuRows';
import { paint } from '../model/PaintModel';

export const RIBBON_HEIGHT: number = 112;
const MODE_WIDTH: number = 28;

@ComponentV2
export struct PaintRibbon {
  /** 折叠档位 */
  @Local collapsed: number = 0;
  @Local private modeOpen: boolean = false;

  private chooseMode(autoHide: boolean): void {
    this.modeOpen = false;
    paint.setRibbonAutoHide(autoHide);
  }

  @Builder
  private modeMenu() {
    Column() {
      MenuCheckRow({ label: '始终显示工具栏', checked: !paint.ribbonAutoHide, onTap: () => this.chooseMode(false) })
      MenuCheckRow({ label: '自动隐藏工具栏', checked: paint.ribbonAutoHide, onTap: () => this.chooseMode(true) })
    }.width(164).padding(4)
  }

  @Builder
  private fullRibbon() {
    Scroll() {
      Row() {
        SelectGroup({ collapsed: this.collapsed })
        VDivider({ marginH: 6 })
        ImageGroup({ collapsed: this.collapsed })
        VDivider({ marginH: 6 })
        ToolsGroup({ collapsed: this.collapsed })
        VDivider({ marginH: 6 })
        BrushGroup({ collapsed: this.collapsed })
        VDivider({ marginH: 6 })
        ShapesGroup({ collapsed: this.collapsed })
        // 形状与颜色之间：折叠态（L3/L4/L5）也保留分割线
        VDivider({ marginH: 6 })
        ColorsGroup({ collapsed: this.collapsed })
        if (this.collapsed < 5) {
          VDivider({ marginH: 6 })
        }
        CopilotGroup({ collapsed: this.collapsed })
        if (this.collapsed < 5) {
          VDivider({ marginH: 6 })
        }
        LayersGroup({ collapsed: this.collapsed })
      }
      .alignItems(VerticalAlign.Top)
      .padding({ left: 10, right: 10, top: 8, bottom: 4 })
      .constraintSize({ minWidth: '100%' })
    }
    .layoutWeight(1)
    .height(RIBBON_HEIGHT)
    .scrollable(ScrollDirection.Horizontal)
    .scrollBar(BarState.Off)
    .edgeEffect(EdgeEffect.None)
  }

  build() {
    Row() {
      this.fullRibbon()
      Row() {
        IconButton({ icon: $r('app.media.paint_caret'), iconSize: 12, btnW: MODE_WIDTH, btnH: 26,
          onTap: () => { this.modeOpen = !this.modeOpen; } })
      }
      .accessibilityText('工具栏显示选项')
      .bindPopup(this.modeOpen, {
        builder: this.modeMenu, placement: Placement.BottomRight, enableArrow: false, autoCancel: true,
        radius: $r('app.float.paint_radius_card'), popupColor: $r('app.color.paint_bar_bg'),
        onStateChange: (e: PopupStateChangeParam) => { this.modeOpen = e.isVisible; }
      })
    }
    .alignItems(VerticalAlign.Bottom)
    .backgroundColor(paint.ribbonFloating ? $r('app.color.paint_bar_bg') : $r('app.color.fluent_layer_bg_default'))
    .width('100%')
    .height(RIBBON_HEIGHT)
    .onAreaChange((_old: Area, nw: Area) => {
      // 分级折叠（与原版一致：组从完整态变为下拉单项，全部左对齐）
      const w = Number(nw.width) - MODE_WIDTH;
      if (w >= 1080) {
        this.collapsed = 0; // 全展开（内容约 1074vp）
      } else if (w >= 1065) {
        this.collapsed = 1; // 选择折叠（内容约 1061vp）
      } else if (w >= 745) {
        this.collapsed = 2; // 图像+形状折叠（内容约 741vp）
      } else if (w >= 647) {
        this.collapsed = 3; // 工具+画笔折叠（内容约 643vp）
      } else if (w >= 345) {
        this.collapsed = 4; // 颜色折叠（内容约 343vp）
      } else {
        this.collapsed = 5; // 全部折叠（8 个下拉项约 365vp，可横向滚动）
      }
    })
  }
}
