/**
 * 形状组：折叠(L2+)时单项下拉；展开为形状网格(可竖滚) + 轮廓/填充 + 大小按钮
 * 三个下拉按钮用系统 bindPopup（Placement.Bottom，定位由系统管理）。
 */
import { paint, PaintTool, ShapeItem, SHAPE_ROWS, ShapeFillItem, SHAPE_FILL_ITEMS, SHAPE_OUTLINE_WIDTHS, SHAPE_FILL_SIZES } from '../../../model/PaintModel';
import { IconButton, CompactDropButton, DropButton, GroupCaption, ACCENT, HOVER_BG, TEXT_MAIN } from '../../Common';
import { CollapsedItem } from '../CollapsedItem';
import { LinePreview } from '../../widgets/LinePreview';
import { FillPreview } from '../../widgets/FillPreview';

/** 轮廓弹窗单行：指示条 + 文字 + 线宽预览 */
@ComponentV2
export struct OutlineFlyoutRow {
  @Param lineWidth: number = 3;
  @Param selected: boolean = false;
  @Param onPick: (w: number) => void = (_w: number) => {};
  @Local private hov: boolean = false;

  private label(): string {
    return this.lineWidth <= 0 ? '无轮廓' : `${this.lineWidth}px`;
  }

  build() {
    Row() {
      Column()
        .width(3)
        .height(16)
        .borderRadius(2)
        .backgroundColor(this.selected ? ACCENT : Color.Transparent)
        .margin({ left: 6, right: 10 })
      Text(this.label())
        .fontSize($r('app.float.paint_font_body'))
        .fontColor(TEXT_MAIN)
        .constraintSize({ minWidth: 62 })
        .textAlign(TextAlign.Start)
      Blank()
      LinePreview({ lineWidth: this.lineWidth })
    }
    .width(237)
    .height(42)
    .borderRadius($r('app.float.paint_radius_control'))
    .backgroundColor(this.selected ? $r('app.color.paint_select_bg_alt') : (this.hov ? HOVER_BG : Color.Transparent))
    .hoverEffect(HoverEffect.None)
    .onHover((h: boolean) => {
      this.hov = h;
    })
    .onClick(() => this.onPick(this.lineWidth))
  }
}

/** 填充弹窗单行：指示条 + 文字 + 填充效果预览 */
@ComponentV2
export struct FillFlyoutRow {
  @Param item: ShapeFillItem = SHAPE_FILL_ITEMS[0];
  @Param selected: boolean = false;
  @Param onPick: (mode: string) => void = (_mode: string) => {};
  @Local private hov: boolean = false;

  build() {
    Row() {
      Column()
        .width(3)
        .height(16)
        .borderRadius(2)
        .backgroundColor(this.selected ? ACCENT : Color.Transparent)
        .margin({ left: 6, right: 10 })
      Text(this.item.label)
        .fontSize($r('app.float.paint_font_body'))
        .fontColor(TEXT_MAIN)
        .constraintSize({ minWidth: 62 })
        .textAlign(TextAlign.Start)
      Blank()
      FillPreview({ mode: this.item.mode })
    }
    .width(237)
    .height(42)
    .borderRadius($r('app.float.paint_radius_control'))
    .backgroundColor(this.selected ? $r('app.color.paint_select_bg_alt') : (this.hov ? HOVER_BG : Color.Transparent))
    .hoverEffect(HoverEffect.None)
    .onHover((h: boolean) => {
      this.hov = h;
    })
    .onClick(() => this.onPick(this.item.mode))
  }
}

/** 大小弹窗单行：指示条 + 文字 + 线宽预览（size 与基类冲突，用 strokeSize） */
@ComponentV2
export struct SizeFlyoutRow {
  @Param strokeSize: number = 3;
  @Param selected: boolean = false;
  @Param onPick: (sz: number) => void = (_sz: number) => {};
  @Local private hov: boolean = false;

  build() {
    Row() {
      Column()
        .width(3)
        .height(16)
        .borderRadius(2)
        .backgroundColor(this.selected ? ACCENT : Color.Transparent)
        .margin({ left: 6, right: 10 })
      Text(`${this.strokeSize}px`)
        .fontSize($r('app.float.paint_font_body'))
        .fontColor(TEXT_MAIN)
        .constraintSize({ minWidth: 62 })
        .textAlign(TextAlign.Start)
      Blank()
      LinePreview({ lineWidth: this.strokeSize })
    }
    .width(237)
    .height(42)
    .borderRadius($r('app.float.paint_radius_control'))
    .backgroundColor(this.selected ? $r('app.color.paint_select_bg_alt') : (this.hov ? HOVER_BG : Color.Transparent))
    .hoverEffect(HoverEffect.None)
    .onHover((h: boolean) => {
      this.hov = h;
    })
    .onClick(() => this.onPick(this.strokeSize))
  }
}

@ComponentV2
export struct ShapesGroup {
  @Param collapsed: number = 0;
  @Local private outlinePopup: boolean = false;
  @Local private fillPopup: boolean = false;
  @Local private sizePopup: boolean = false;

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
            this.outlinePopup = false;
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
            this.fillPopup = false;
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
            this.sizePopup = false;
          }
        })
      }, (sz: number) => 'sz' + sz.toString())
    }
    .width(241)
    .padding({ top: 2, bottom: 2 })
  }

  build() {
    if (this.collapsed >= 2) {
      Column() {
        Blank()
        CollapsedItem({
          icon: $r('app.media.paint_shapes'),
          onTap: () => {
            paint.setTool(PaintTool.Shape);
          }
        })
        Blank()
        GroupCaption({ label: '形状' })
      }
      .height('100%')
    } else {
      Column() {
        Row({ space: 6 }) {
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
                        paint.setTool(PaintTool.Shape);
                        paint.shape = item.shape;
                      }
                    })
                  })
                }
              })
            }
            .alignItems(HorizontalAlign.Start)
          }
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

        Blank()
        GroupCaption({ label: '形状' })
      }
      .height('100%')
    }
  }
}
