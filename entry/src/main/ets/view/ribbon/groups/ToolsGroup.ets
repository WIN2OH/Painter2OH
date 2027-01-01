/**
 * 工具组：展开 = 2 行 × 3 列（铅笔 / 填充 / 文本，橡皮擦 / 颜色选取器 / 放大镜）。
 * 折叠(L3+) = 单个下拉项，浮层内容与展开态整组一致（对齐原版折叠组浮层：整组图标收进浮层，
 * 不显示组名，选定工具后自动收起）。
 */
import { paint } from '../../../model/PaintModel';
import { PaintTool } from '../../../model/PaintTypes';
import { switchPaintTool } from '../../../engine/selection/SelectionCommands';
import { IconButton, GroupCaption } from '../../Common';
import { CollapsedItem } from '../CollapsedItem';

/** 工具组整组内容（展开态与折叠浮层共用；inFlyout=true 时不画组名、选工具后收起浮层） */
@ComponentV2
struct ToolsGroupBody {
  @Param inFlyout: boolean = false;
  @Param onClose: () => void = () => {};

  private pick(tool: PaintTool): void {
    switchPaintTool(tool);
    if (this.inFlyout) {
      this.onClose();
    }
  }

  build() {
    Column({ space: 2 }) {
      Row({ space: 2 }) {
        IconButton({
          icon: $r('app.media.paint_pencil_tool'),
          iconSize: 17,
          btnW: 36,
          btnH: 40,
          selected: paint.tool === PaintTool.Pencil,
          onTap: () => {
            this.pick(PaintTool.Pencil);
          }
        })
        IconButton({
          icon: $r('app.media.paint_fill_tool'),
          iconSize: 17,
          btnW: 36,
          btnH: 40,
          selected: paint.tool === PaintTool.Fill,
          onTap: () => {
            this.pick(PaintTool.Fill);
          }
        })
        IconButton({
          icon: $r('app.media.paint_text_tool'),
          iconSize: 17,
          btnW: 36,
          btnH: 40,
          selected: paint.tool === PaintTool.Text,
          onTap: () => {
            this.pick(PaintTool.Text);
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
            this.pick(PaintTool.Eraser);
          }
        })
        IconButton({
          icon: $r('app.media.paint_color_picker_tool'),
          iconSize: 17,
          btnW: 36,
          btnH: 40,
          selected: paint.tool === PaintTool.Picker,
          onTap: () => {
            this.pick(PaintTool.Picker);
          }
        })
        IconButton({
          icon: $r('app.media.paint_magnifier_tool'),
          iconSize: 17,
          btnW: 36,
          btnH: 40,
          selected: paint.tool === PaintTool.Magnifier,
          onTap: () => {
            this.pick(PaintTool.Magnifier);
          }
        })
      }
      if (!this.inFlyout) {
        Blank()
        GroupCaption({ label: '工具' })
      }
    }
    .height(this.inFlyout ? 82 : '100%')
  }
}

@ComponentV2
export struct ToolsGroup {
  @Param collapsed: number = 0;
  @Local private toolsPopup: boolean = false;

  /** 折叠态浮层：内容 = 展开态整组（无组名），选定工具后收起 */
  @Builder
  private toolsFlyoutContent() {
    Column() {
      ToolsGroupBody({
        inFlyout: true,
        onClose: (): void => {
          this.toolsPopup = false;
        }
      })
    }
    .padding(8)
  }

  build() {
    if (this.collapsed >= 3) {
      Column() {
        Blank()
        Stack() {
          CollapsedItem({
            icon: $r('app.media.paint_tools'),
            selected: paint.tool === PaintTool.Pencil || paint.tool === PaintTool.Fill ||
              paint.tool === PaintTool.Text || paint.tool === PaintTool.Eraser ||
              paint.tool === PaintTool.Picker || paint.tool === PaintTool.Magnifier,
            onTap: () => {
              this.toolsPopup = !this.toolsPopup;
            }
          })
        }
        .bindPopup(this.toolsPopup, {
          builder: this.toolsFlyoutContent,
          placement: Placement.Bottom,
          popupColor: $r('app.color.fluent_solid_bg_tertiary'),
          radius: $r('app.float.paint_radius_card'),
          enableArrow: false,
          autoCancel: true,
          onStateChange: (e: PopupStateChangeParam) => {
            if (!e.isVisible) {
              this.toolsPopup = false;
            }
          }
        })
        Blank()
        GroupCaption({ label: '工具' })
      }
      .height('100%')
    } else {
      ToolsGroupBody({ inFlyout: false })
    }
  }
}
