/**
 * 选择组：矩形选择按钮 + 下方下拉箭头（菜单）；折叠(L1+)时单项下拉。
 * 菜单对齐 UI_Dump\选择.txt/.png：矩形 / 自由格式 / ─ / 全选 Ctrl+A / 反向选择 / 透明选择 / 删除。
 * 自由格式（套索）与反向选择均已实现；透明选择接入状态（勾选可见）。
 */
import { paint } from '../../../model/PaintModel';
import { PaintTool } from '../../../model/PaintTypes';
import { IconButton, GroupCaption, SplitButtonFrame, ACCENT, HOVER_BG, SURFACE, TEXT_MAIN, TEXT_SUB, DIVIDER } from '../../Common';
import { CollapsedItem } from '../CollapsedItem';
import { deselect, selectAllPixels, deleteSelectionContent, invertSelection, switchPaintTool } from '../../../engine/selection/SelectionCommands';

/** 选择菜单行（对齐 UI_Dump\选择.txt：面板 176、行宽 174、图标 20 @x30、文字 @x58、无右侧对勾） */
@ComponentV2
export struct SelectMenuRow {
  @Param icon: Resource | null = null;
  @Param label: string = '';
  @Param shortcut: string = '';
  /** 行高（dump：矩形/自由格式 30、透明选择 28、其余 33） */
  @Param rowH: number = 33;
  /** 现役项：左侧 3×16 强调色胶囊 + 淡灰底（原版 SelectableMenuFlyoutItem） */
  @Param selected: boolean = false;
  /** 开关项勾选态（透明选择） */
  @Param checked: boolean = false;
  /** 左侧小对勾槽（替代图标位） */
  @Param checkIcon: boolean = false;
  @Param disabled: boolean = false;
  @Param onTap: () => void = () => {};
  @Local private hov: boolean = false;

  build() {
    Stack({ alignContent: Alignment.TopStart }) {
      Row() {
        if (this.checkIcon) {
          // 开关项：勾选时显示 12×12 对勾（原版 MenuFlyoutItem 的勾选槽）
          Column() {
            if (this.checked) {
              SymbolGlyph($r('sys.symbol.checkmark'))
                .fontSize(12)
                .fontColor([TEXT_MAIN])
            }
          }
          .width(20)
          .height(20)
          .justifyContent(FlexAlign.Center)
        } else if (this.icon !== null) {
          Image(this.icon)
            .width(20)
            .height(20)
            .draggable(false)
            .opacity(this.disabled ? 0.38 : 1)
        } else {
          Column().width(20).height(20)
        }
        Text(this.label)
          .fontSize($r('app.float.paint_font_body'))
          .fontColor(this.disabled ? TEXT_SUB : TEXT_MAIN)
          .opacity(this.disabled ? 0.55 : 1)
          .maxLines(1)
          .margin({ left: 8 })
        Blank()
        if (this.shortcut !== '') {
          Text(this.shortcut)
            .fontSize(12)
            .fontColor(TEXT_SUB)
            .opacity(this.disabled ? 0.55 : 1)
            .margin({ left: 10 })
        }
      }
      .width('100%')
      .height(this.rowH)
      // 行内边距对齐 dump：面板 12→行 13（1px），行内左 17 → 图标 30；右侧 14 → 快捷键右缘 173
      .padding({ left: 17, right: 14 })
      .borderRadius($r('app.float.paint_radius_control'))
      // hover / 选中都带 4vp 圆角
      .backgroundColor(this.selected ? HOVER_BG : (this.hov && !this.disabled ? HOVER_BG : Color.Transparent))
      // 选中指示条：3×16 强调色胶囊（dump：行左缘外 5px、垂直居中）
      if (this.selected) {
        Column()
          .width(3)
          .height(16)
          .borderRadius(2)
          .backgroundColor(ACCENT)
          .position({ x: 5, y: (this.rowH - 16) / 2 })
      }
    }
    .width('100%')
    .height(this.rowH)
    .hoverEffect(HoverEffect.None)
    .onHover((h: boolean) => {
      this.hov = h;
    })
    .onClick(() => {
      if (!this.disabled) {
        this.onTap();
      }
    })
  }
}

@ComponentV2
export struct SelectGroup {
  @Param collapsed: number = 0;
  @Local private selectPopup: boolean = false;
  @Local private caretHov: boolean = false;

  /** 矩形选择：切到选择工具 + 矩形方式 */
  private pickRect(): void {
    paint.selection.mode = 0;
    switchPaintTool(PaintTool.Select);
    this.selectPopup = false;
  }

  /** 自由格式（套索）选择：切到选择工具 + 自由格式方式 */
  private pickFree(): void {
    deselect();
    paint.selection.mode = 1;
    switchPaintTool(PaintTool.Select);
    this.selectPopup = false;
  }

  private pickAll(): void {
    selectAllPixels();
    this.selectPopup = false;
  }

  private toggleTransparent(): void {
    paint.selection.transparent = !paint.selection.transparent;
    this.selectPopup = false;
  }

  private deleteSel(): void {
    deleteSelectionContent();
    this.selectPopup = false;
  }

  @Builder
  private selectMenuContent() {
    Column() {
      SelectMenuRow({
        icon: $r('app.media.paint_rectangular_selection_large'),
        label: '矩形',
        rowH: 30,
        selected: paint.tool === PaintTool.Select && paint.selection.mode === 0,
        onTap: () => {
          this.pickRect();
        }
      })
      SelectMenuRow({
        icon: $r('app.media.paint_free_form_selection_large'),
        label: '自由格式',
        rowH: 30,
        selected: paint.tool === PaintTool.Select && paint.selection.mode === 1,
        onTap: () => {
          this.pickFree();
        }
      })
      // 分隔线（原版：自由格式与全选之间）
      Row()
        .width('100%')
        .height(1)
        .backgroundColor(DIVIDER)
        .margin({ top: 1, bottom: 1 })
      SelectMenuRow({
        icon: $r('app.media.paint_select_all'),
        label: '全选',
        shortcut: 'Ctrl+A',
        onTap: () => {
          this.pickAll();
        }
      })
      SelectMenuRow({
        icon: $r('app.media.paint_invert_selection'),
        label: '反向选择',
        disabled: !paint.selection.active,
        onTap: () => {
          invertSelection();
          this.selectPopup = false;
        }
      })
      SelectMenuRow({
        label: '透明选择',
        rowH: 28,
        checkIcon: true,
        checked: paint.selection.transparent,
        onTap: () => {
          this.toggleTransparent();
        }
      })
      SelectMenuRow({
        icon: $r('app.media.paint_delete_selection'),
        label: '删除',
        shortcut: '删除',
        disabled: !paint.selection.active,
        onTap: () => {
          this.deleteSel();
        }
      })
    }
    .width(176)
    .padding({ top: 6, bottom: 6, left: 1, right: 1 })
  }

  /** 拆分按钮内容：图标按钮（左）+ 下拉箭头条（右/下），由 SplitButtonFrame 统一描边 */
  @Builder
  private selectSplitContent() {
    IconButton({
      icon: $r('app.media.paint_rectangular_selection_large'),
      iconSize: 22,
      btnW: 38,
      btnH: 38,
      selected: paint.tool === PaintTool.Select,
      bare: true,
      onTap: () => {
        paint.selection.mode = 0;
        switchPaintTool(PaintTool.Select);
      }
    })
    // 下拉箭头条：原版「选择」组图标下方的独立下拉按钮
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
    .onHover((h: boolean) => {
      this.caretHov = h;
    })
    .bindPopup(this.selectPopup, {
      builder: this.selectMenuContent,
      placement: Placement.Bottom,
      popupColor: Color.Transparent,
      backgroundBlurStyle:BlurStyle.Thick,
      enableArrow: false,
      autoCancel: true,
      onStateChange: (e: PopupStateChangeParam) => {
        if (!e.isVisible) {
          this.selectPopup = false;
        }
      }
    })
    .onClick(() => {
      // 与系统 light-dismiss 互斥：菜单打开时点外部收起后，第二下才重新展开
      this.selectPopup = !this.selectPopup;
    })
  }

  build() {
    if (this.collapsed >= 1) {
      Column() {
        Blank()
        Stack() {
          CollapsedItem({
            icon: $r('app.media.paint_rectangular_selection_large'),
            selected: paint.tool === PaintTool.Select,
            onTap: () => {
              this.selectPopup = !this.selectPopup;
            }
          })
        }
        .bindPopup(this.selectPopup, {
          builder: this.selectMenuContent,
          placement: Placement.Bottom,
          popupColor: SURFACE,
          enableArrow: false,
          autoCancel: true,
          onStateChange: (e: PopupStateChangeParam) => {
            if (!e.isVisible) {
              this.selectPopup = false;
            }
          }
        })
        Blank()
        GroupCaption({ label: '选择' })
      }
      .height('100%')
    } else {
      Column() {
        Blank()
        // 拆分按钮整体（图标 + 下拉箭头）：选中态对整个组合描边（对齐原版），
        // 描边由底部 SplitButtonFrame 背景层绘制（@Param 传选中态，build 内直读 paint.tool 不刷新，坑 7）
        Stack() {
          SplitButtonFrame({
            selected: paint.tool === PaintTool.Select,
            frameW: 38,
            frameH: 56
          })
          Column() {
            this.selectSplitContent()
          }
        }
        Blank()
        GroupCaption({ label: '选择' })
      }
      .height('100%')
    }
  }
}
