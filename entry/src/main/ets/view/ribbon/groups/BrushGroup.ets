/**
 * 画笔组：折叠(L3+)时单项下拉；展开为带下拉的画笔按钮
 * 弹窗用系统 bindPopup（Placement.Bottom 紧贴按钮，定位由系统管理，无坐标系换算）。
 */
import { paint, PaintTool, BrushItem, BRUSH_ITEMS } from '../../../model/PaintModel';
import { DropButton, GroupCaption, ACCENT, HOVER_BG, TEXT_MAIN } from '../../Common';
import { CollapsedItem } from '../CollapsedItem';
import { BrushPreview } from '../../widgets/BrushPreview';

/** 弹窗单行：选中指示条 + 文字标签 + 笔触预览（行高 42 对齐原版 SelectableMenuFlyoutItem） */
@ComponentV2
export struct BrushFlyoutRow {
  @Param item: BrushItem = BRUSH_ITEMS[0];
  @Param selected: boolean = false;
  @Param onPick: (it: BrushItem) => void = (_it: BrushItem) => {};
  @Local private hov: boolean = false;

  build() {
    Row() {
      // 选中指示条（3×16 蓝色竖条，原版 SelectionIndicator）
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
      BrushPreview({ kind: this.item.kind })
    }
    .width(237)
    .height(42)
    .borderRadius($r('app.float.paint_radius_control'))
    .backgroundColor(this.selected ? $r('app.color.paint_select_bg_alt') : (this.hov ? HOVER_BG : Color.Transparent))
    .hoverEffect(HoverEffect.None)
    .onHover((h: boolean) => {
      this.hov = h;
    })
    .onClick(() => this.onPick(this.item))
  }
}

@ComponentV2
export struct BrushGroup {
  @Param collapsed: number = 0;
  @Local private brushPopup: boolean = false;

  private pick(it: BrushItem): void {
    paint.brushKind = it.kind;
    paint.setTool(PaintTool.Brush);
    this.brushPopup = false;
  }

  private toggle(): void {
    paint.setTool(PaintTool.Brush);
    this.brushPopup = !this.brushPopup;
  }

  @Builder
  private brushFlyoutContent() {
    Column({ space: 0 }) {
      ForEach(BRUSH_ITEMS, (it: BrushItem) => {
        BrushFlyoutRow({
          item: it,
          selected: paint.brushKind === it.kind,
          onPick: (picked: BrushItem): void => {
            this.pick(picked);
          }
        })
      }, (it: BrushItem) => it.kind.toString())
    }
    .width(241)
    .padding({ top: 2, bottom: 2 })
  }

  build() {
    if (this.collapsed >= 3) {
      Column() {
        Blank()
        Stack() {
          CollapsedItem({
            icon: $r('app.media.paint_brush_icon'),
            onTap: () => {
              this.toggle();
            }
          })
        }
        .bindPopup(this.brushPopup, {
          builder: this.brushFlyoutContent,
          placement: Placement.Bottom,
          popupColor: Color.Transparent,
          backgroundBlurStyle:BlurStyle.Thick,
          enableArrow: false,
          autoCancel: true,
          onStateChange: (e: PopupStateChangeParam) => {
            if (!e.isVisible) {
              this.brushPopup = false;
            }
          }
        })
        Blank()
        GroupCaption({ label: '画笔' })
      }
      .height('100%')
    } else {
      Column() {
        Blank()
        Stack({ alignContent: Alignment.TopStart }) {
          DropButton({
            icon: $r('app.media.paint_brush_icon'),
            iconSize: 22,
            btnW: 44,
            btnH: 52,
            selected: paint.tool === PaintTool.Brush,
            onTap: () => {
              this.toggle();
            }
          })
        }
        .width(44)
        .height(52)
        .bindPopup(this.brushPopup, {
          builder: this.brushFlyoutContent,
          placement: Placement.Bottom,
          popupColor: Color.Transparent,
          backgroundBlurStyle:BlurStyle.Thick,
          enableArrow: false,
          autoCancel: true,
          onStateChange: (e: PopupStateChangeParam) => {
            if (!e.isVisible) {
              this.brushPopup = false;
            }
          }
        })

        Blank()
        GroupCaption({ label: '画笔' })
      }
      .height('100%')
    }
  }
}
