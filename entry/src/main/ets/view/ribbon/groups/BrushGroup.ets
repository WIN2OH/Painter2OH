/**
 * 画笔组：展开 = 画笔图标按钮（点=只切换到画笔工具）+ 下方独立下拉箭头条（点=开画笔样式菜单），
 * 与选择组同款拆分逻辑（用户要求：主按钮不弹菜单）；折叠(L3+)时单项下拉（点=开菜单，选中笔刷即切工具）。
 * 弹窗用系统 bindPopup（Placement.Bottom 紧贴箭头，定位由系统管理，无坐标系换算）。
 */
import { paint } from '../../../model/PaintModel';
import { PaintTool } from '../../../model/PaintTypes';
import { BrushItem, BRUSH_ITEMS } from '../../../model/BrushCatalog';
import { switchPaintTool } from '../../../engine/selection/SelectionCommands';
import { IconButton, GroupCaption, SplitButtonFrame, ACCENT, HOVER_BG, SURFACE, TEXT_MAIN } from '../../Common';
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
    switchPaintTool(PaintTool.Brush);
    this.brushPopup = false;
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

  /** 拆分按钮内容：画笔图标（上）+ 下拉箭头条（下），由 SplitButtonFrame 统一描边 */
  @Builder
  private brushSplitContent() {
    // 主按钮：只切换到画笔工具（不弹菜单，与选择组同款逻辑）
    IconButton({
      icon: $r('app.media.paint_brush_icon'),
      iconSize: 22,
      btnW: 38,
      btnH: 38,
      selected: paint.tool === PaintTool.Brush,
      bare: true,
      onTap: () => {
        switchPaintTool(PaintTool.Brush);
      }
    })
    // 下拉箭头条：点开画笔样式菜单（独立下拉按钮，与选择组同款）
    Row() {
      Image($r('app.media.paint_caret'))
        .width(12)
        .height(8)
        .draggable(false)
        .opacity(0.9)
    }
    .justifyContent(FlexAlign.Center)
    .width(38)
    .height(18)
    .borderRadius($r('app.float.paint_radius_control'))
    .backgroundColor(Color.Transparent)
    .hoverEffect(HoverEffect.None)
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
    .onClick(() => {
      // 与系统 light-dismiss 互斥：菜单打开时点外部收起后，第二下才重新展开
      this.brushPopup = !this.brushPopup;
    })
  }

  build() {
    if (this.collapsed >= 3) {
      Column() {
        Blank()
        Stack() {
          CollapsedItem({
            icon: $r('app.media.paint_brush_icon'),
            selected: paint.tool === PaintTool.Brush,
            onTap: () => {
              // 折叠态单项：点=开菜单（选中笔刷即切工具），不直接切工具
              this.brushPopup = !this.brushPopup;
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
        // 拆分按钮整体（图标 + 下拉箭头）：选中态对整个组合描边（对齐原版选择/画笔组），
        // 描边由底部 SplitButtonFrame 背景层绘制（@Param 传选中态，build 内直读 paint.tool 不刷新，坑 7）
        Stack() {
          SplitButtonFrame({
            selected: paint.tool === PaintTool.Brush,
            frameW: 38,
            frameH: 56
          })
          Column() {
            this.brushSplitContent()
          }
        }
        Blank()
        GroupCaption({ label: '画笔' })
      }
      .height('100%')
    }
  }
}
