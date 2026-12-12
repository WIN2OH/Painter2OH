/**
 * 功能区（Ribbon）：折叠档位计算 + 8 组排列（组内容在各 groups/ 文件）
 * 档位表（对齐原版）：
 *   L0 ≥1080 全展开 | L1 ≥1065 选择折叠 | L2 ≥745 图像+形状折叠
 *   L3 ≥647 工具+画笔折叠 | L4 ≥345 颜色折叠 | L5 <345 全折叠可横滚
 * 外层 Stack 承载折叠态布局（脱离横向 Scroll 裁剪）。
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
import { VDivider } from './Common';
import { paint } from '../model/PaintModel';

@ComponentV2
export struct PaintRibbon {
  /** 折叠档位 */
  @Local collapsed: number = 0;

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
    .width('100%')
    .height(112)
    .scrollable(ScrollDirection.Horizontal)
    .scrollBar(BarState.Off)
    .edgeEffect(EdgeEffect.None)
    .backgroundColor($r('app.color.fluent_layer_bg_default'))
  }

  build() {
    Stack() {
      this.fullRibbon()
    }
    .width('100%')
    .height(112)
    .onAreaChange((_old: Area, nw: Area) => {
      // Ribbon 底缘（文本格式条浮层定位用；y 参照系经 Phase 3 验证可靠）
      paint.ribbonBottom = Number(nw.globalPosition.y) + Number(nw.height);
      // 分级折叠（与原版一致：组从完整态变为下拉单项，全部左对齐）
      const w = Number(nw.width);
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

