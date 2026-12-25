/**
 * 形状组：展开 = 形状网格（23 种，7 列可竖滚）+ 轮廓 / 填充下拉 + 大小按钮。
 * 折叠(L2+) = 单个下拉项，浮层内容与展开态整组一致（对齐原版折叠组浮层：形状网格与三个下拉
 * 一起收进浮层，不显示组名，选定形状 / 改完设置后自动收起；三个下拉在浮层内为二级弹层）。
 */
import { paint, PaintTool, ShapeItem, SHAPE_ROWS, ShapeFillItem, SHAPE_FILL_ITEMS, SHAPE_OUTLINE_WIDTHS, SHAPE_FILL_SIZES } from '../../../model/PaintModel';
import { switchPaintTool } from '../../../engine/selection/SelectionCommands';
import { shapeTool } from '../../../engine/tools/AllTools';
import { IconButton, CompactDropButton, DropButton, GroupCaption } from '../../Common';
import { CollapsedItem } from '../CollapsedItem';
import { OutlineFlyoutRow, FillFlyoutRow, SizeFlyoutRow } from './ShapesFlyout';

/** 形状网格宽度（7 列 × 26 + 6 × 1 间距 + 左右各 1px 描边 = 190） */
const SHAPE_GRID_W: number = 190;

/** 形状组整组内容（展开态与折叠浮层共用；inFlyout=true 时不画组名、动作后收起浮层） */
@ComponentV2
struct ShapesGroupBody {
  @Param inFlyout: boolean = false;
  @Param onClose: () => void = () => {};
  @Local private outlinePopup: boolean = false;
  @Local private fillPopup: boolean = false;
  @Local private sizePopup: boolean = false;

  private closeAfter(): void {
    if (this.inFlyout) {
      this.onClose();
    }
  }

  private pickShape(item: ShapeItem): void {
    switchPaintTool(PaintTool.Shape);
    paint.shape = item.shape;
    this.closeAfter();
  }

  /** 三弹窗互斥切换 */
  private toggle(kind: string): void {
    if (kind === 'outline') {
      this.outlinePopup = !this.outlinePopup;
      this.fillPopup = false;
      this.sizePopup = false;
    } else if (kind === 'fill') {
      this.fillPopup = !this.fillPopup;
      this.outlinePopup = false;
      this.sizePopup = false;
    } else {
      this.sizePopup = !this.sizePopup;
      this.outlinePopup = false;
      this.fillPopup = false;
    }
  }

  @Builder
  private outlineFlyoutContent() {
    Column({ space: 0 }) {
      ForEach(SHAPE_OUTLINE_WIDTHS, (w: number) => {
        OutlineFlyoutRow({
          lineWidth: w,
          selected: paint.shapeOutlineWidth === w,
          onPick: (picked: number): void => {
            paint.shapeOutlineWidth = picked;
            shapeTool.edit.applyStyle();
            this.outlinePopup = false;
            this.closeAfter();
          }
        })
      }, (w: number) => 'ow' + w.toString())
    }
    .width(241)
    .padding({ top: 2, bottom: 2 })
  }

  @Builder
  private fillFlyoutContent() {
    Column({ space: 0 }) {
      ForEach(SHAPE_FILL_ITEMS, (it: ShapeFillItem) => {
        FillFlyoutRow({
          item: it,
          selected: paint.shapeFillMode === it.mode,
          onPick: (mode: string): void => {
            paint.shapeFillMode = mode;
            shapeTool.edit.applyStyle();
            this.fillPopup = false;
            this.closeAfter();
          }
        })
      }, (it: ShapeFillItem) => it.mode)
    }
    .width(241)
    .padding({ top: 2, bottom: 2 })
  }

  @Builder
  private sizeFlyoutContent() {
    Column({ space: 0 }) {
      ForEach(SHAPE_FILL_SIZES, (sz: number) => {
        SizeFlyoutRow({
          strokeSize: sz,
          selected: paint.shapeFillSize === sz,
          onPick: (picked: number): void => {
            paint.shapeFillSize = picked;
            shapeTool.edit.applyStyle();
            this.sizePopup = false;
            this.closeAfter();
          }
        })
      }, (sz: number) => 'sz' + sz.toString())
    }
    .width(241)
    .padding({ top: 2, bottom: 2 })
  }

  build() {
    Column() {
      Row({ space: 6 }) {
        // 形状网格：7 列，超出 3 行可竖滚（与展开态一致）
        Scroll() {
          Column({ space: 1 }) {
            ForEach(SHAPE_ROWS, (row: ShapeItem[]) => {
              Row({ space: 1 }) {
                ForEach(row, (item: ShapeItem) => {
                  IconButton({
                    icon: item.icon,
                    iconSize: 14,
                    btnW: 26,
                    btnH: 26,
                    radius: 4,
                    selected: paint.tool === PaintTool.Shape && paint.shape === item.shape,
                    onTap: () => {
                      this.pickShape(item);
                    }
                  })
                })
              }
            })
          }
          .alignItems(HorizontalAlign.Start)
        }
        .width(SHAPE_GRID_W)
        .borderRadius($r('app.float.paint_radius_control'))
        .borderWidth(1)
        .borderColor($r('sys.color.comp_divider'))
        .height(81)
        .align(Alignment.Top)
        .scrollable(ScrollDirection.Vertical)
        .scrollBar(BarState.Off)
        .edgeEffect(EdgeEffect.None)

        Column({ space: 8 }) {
          CompactDropButton({
            icon: $r('app.media.paint_outline'),
            iconSize: 17,
            disabled: paint.tool !== PaintTool.Shape,
            onTap: () => {
              this.toggle('outline');
            }
          })
          .bindPopup(this.outlinePopup, {
            builder: this.outlineFlyoutContent,
            placement: Placement.Bottom,
            popupColor: $r('app.color.paint_surface_white'),
            enableArrow: false,
            autoCancel: true,
            onStateChange: (e: PopupStateChangeParam) => {
              if (!e.isVisible) {
                this.outlinePopup = false;
              }
            }
          })
          CompactDropButton({
            icon: $r('app.media.paint_fillmode'),
            iconSize: 17,
            disabled: paint.tool !== PaintTool.Shape,
            onTap: () => {
              this.toggle('fill');
            }
          })
          .bindPopup(this.fillPopup, {
            builder: this.fillFlyoutContent,
            placement: Placement.Bottom,
            popupColor: $r('app.color.paint_surface_white'),
            enableArrow: false,
            autoCancel: true,
            onStateChange: (e: PopupStateChangeParam) => {
              if (!e.isVisible) {
                this.fillPopup = false;
              }
            }
          })
        }
        .margin({ top: 3 })

        // 大小按钮：竖跨两行（图标+箭头），仅选中形状工具时可用
        DropButton({
          icon: $r('app.media.paint_shapes_stroke_size'),
          iconSize: 24,
          btnW: 37,
          btnH: 72,
          disabled: paint.tool !== PaintTool.Shape,
          onTap: () => {
            this.toggle('size');
          }
        })
        .margin({ top: 3 })
        .bindPopup(this.sizePopup, {
          builder: this.sizeFlyoutContent,
          placement: Placement.Bottom,
          popupColor: $r('app.color.paint_surface_white'),
          enableArrow: false,
          autoCancel: true,
          onStateChange: (e: PopupStateChangeParam) => {
            if (!e.isVisible) {
              this.sizePopup = false;
            }
          }
        })
      }
      .alignItems(VerticalAlign.Top)

      if (!this.inFlyout) {
        Blank()
        GroupCaption({ label: '形状' })
      }
    }
    .height(this.inFlyout ? 81 : '100%')
  }
}

@ComponentV2
export struct ShapesGroup {
  @Param collapsed: number = 0;
  @Local private shapesPopup: boolean = false;

  /** 折叠态浮层：内容 = 展开态整组（无组名），选定形状 / 改完设置后收起 */
  @Builder
  private shapesFlyoutContent() {
    Column() {
      ShapesGroupBody({
        inFlyout: true,
        onClose: (): void => {
          this.shapesPopup = false;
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
            icon: $r('app.media.paint_shapes'),
            selected: paint.tool === PaintTool.Shape,
            onTap: () => {
              this.shapesPopup = !this.shapesPopup;
            }
          })
        }
        .bindPopup(this.shapesPopup, {
          builder: this.shapesFlyoutContent,
          placement: Placement.Bottom,
          popupColor: $r('app.color.fluent_solid_bg_tertiary'),
          radius: $r('app.float.paint_radius_card'),
          enableArrow: false,
          autoCancel: true,
          onStateChange: (e: PopupStateChangeParam) => {
            if (!e.isVisible) {
              this.shapesPopup = false;
            }
          }
        })
        Blank()
        GroupCaption({ label: '形状' })
      }
      .height('100%')
    } else {
      ShapesGroupBody({ inFlyout: false })
    }
  }
}
