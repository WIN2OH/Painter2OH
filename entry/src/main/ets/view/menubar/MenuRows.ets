/**
 * 命令栏菜单通用行组件（对齐原版 MenuFlyout 几何：面板宽 220、行高 33、图标 16、快捷键右对齐）
 */
import { HOVER_BG, TEXT_MAIN, TEXT_SUB, DIVIDER } from '../Common';

/** 普通菜单行：图标 + 文字 + 快捷键 +（可选）子菜单箭头 */
@ComponentV2
export struct MenuRow {
  @Param icon: Resource | null = null;
  @Param label: string = '';
  @Param shortcut: string = '';
  @Param hasSub: boolean = false;
  @Param disabled: boolean = false;
  @Param onTap: () => void = () => {};
  @Local private hov: boolean = false;

  build() {
    Row() {
      if (this.icon !== null) {
        Image(this.icon)
          .width(16)
          .height(16)
          .draggable(false)
          .opacity(this.disabled ? 0.38 : 1)
          .margin({ left: 2 })
      } else {
        Row().width(18)
      }
      Text(this.label)
        .fontSize(13)
        .fontColor(this.disabled ? TEXT_SUB : TEXT_MAIN)
        .opacity(this.disabled ? 0.55 : 1)
        .maxLines(1)
        .margin({ left: 10 })
      Blank()
      if (this.shortcut !== '') {
        Text(this.shortcut)
          .fontSize(12)
          .fontColor(TEXT_SUB)
          .opacity(this.disabled ? 0.55 : 1)
          .margin({ left: 12 })
      }
      if (this.hasSub) {
        SymbolGlyph($r('sys.symbol.chevron_right'))
          .fontSize(12)
          .fontColor([this.disabled ? TEXT_SUB : TEXT_MAIN])
          .opacity(this.disabled ? 0.55 : 1)
          .margin({ left: 8 })
      }
    }
    .width('100%')
    .height(33)
    .padding({ left: 10, right: 10 })
    .borderRadius($r('app.float.paint_radius_control'))
    .backgroundColor(this.hov && !this.disabled ? HOVER_BG : Color.Transparent)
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

/** 勾选菜单行（查看菜单：状态栏 / 工具栏等开关项） */
@ComponentV2
export struct MenuCheckRow {
  @Param label: string = '';
  @Param shortcut: string = '';
  @Param checked: boolean = false;
  @Param disabled: boolean = false;
  @Param onTap: () => void = () => {};
  @Local private hov: boolean = false;

  build() {
    Row() {
      if (this.checked) {
        SymbolGlyph($r('sys.symbol.checkmark'))
          .fontSize(14)
          .fontColor([TEXT_MAIN])
          .width(18)
      } else {
        Row().width(18)
      }
      Text(this.label)
        .fontSize(13)
        .fontColor(this.disabled ? TEXT_SUB : TEXT_MAIN)
        .opacity(this.disabled ? 0.55 : 1)
        .maxLines(1)
        .margin({ left: 10 })
      Blank()
      if (this.shortcut !== '') {
        Text(this.shortcut)
          .fontSize(12)
          .fontColor(TEXT_SUB)
          .opacity(this.disabled ? 0.55 : 1)
          .margin({ left: 12 })
      }
    }
    .width('100%')
    .height(33)
    .padding({ left: 10, right: 10 })
    .borderRadius($r('app.float.paint_radius_control'))
    .backgroundColor(this.hov && !this.disabled ? HOVER_BG : Color.Transparent)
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

/** 菜单分隔线 */
@ComponentV2
export struct MenuSep {
  build() {
    Row()
      .width('100%')
      .height(1)
      .backgroundColor(DIVIDER)
      .margin({ top: 4, bottom: 4 })
  }
}
