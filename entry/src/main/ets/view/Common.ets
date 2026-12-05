/**
 * 通用小组件：图标按钮 / 带下拉箭头按钮 / 分组标题 / 分隔线 / 文字菜单
 * 全部 @ComponentV2：@ObservedV2 模型只能在 V2 组件里触发重渲染（V1 混用不更新）
 */
import { common } from '@kit.AbilityKit';
import { window } from '@kit.ArkUI';
import { paint } from '../model/PaintModel';

export const ACCENT = '#0067C0';
export const HOVER_BG = '#E9E9E9';
export const SELECT_BG = '#CFE4F8';
export const TEXT_MAIN = '#1B1B1B';
export const TEXT_SUB = '#5D5D5D';
export const DIVIDER = '#E3E3E3';
export const BAR_BG = '#FAFAFC';
export const TITLE_BG = '#F3F7FC';
export const CANVAS_BG = '#F1F1F1';

/** 方形图标按钮（悬停高亮；选中态 = 白底 + 1px 强调色描边，与原版一致） */
@ComponentV2
export struct IconButton {
  @Param icon: Resource = $r('app.media.paint_caret');
  @Param iconSize: number = 18;
  @Param btnW: number = 34;
  @Param btnH: number = 34;
  @Param radius: number = 5;
  @Param selected: boolean = false;
  @Param disabled: boolean = false;
  /** 点击回调（透传 ClickEvent，可从 e.target.area.globalPosition 读锚点；无参写法仍兼容） */
  @Param onTap: (e: ClickEvent) => void = (_e: ClickEvent) => {};
  @Local private hov: boolean = false;

  build() {
    Stack() {
      Image(this.icon)
        .width(this.iconSize)
        .height(this.iconSize)
        .draggable(false)
        .opacity(this.disabled ? 0.38 : 1)
    }
    .width(this.btnW)
    .height(this.btnH)
    .borderRadius(this.radius)
    .backgroundColor(this.selected ? '#FFFFFF' : (this.hov && !this.disabled ? HOVER_BG : Color.Transparent))
    .border({
      width: this.selected ? 1 : 0,
      color: this.selected ? ACCENT : Color.Transparent
    })
    .hoverEffect(HoverEffect.None)
    .onHover((h: boolean) => {
      this.hov = h;
    })
    .onClick((e: ClickEvent) => {
      if (!this.disabled) {
        this.onTap(e);
      }
    })
  }
}

/** 图标在上 + 小箭头在下的按钮（画笔 / Copilot / 形状"大小" 等） */
@ComponentV2
export struct DropButton {
  @Param icon: Resource = $r('app.media.paint_caret');
  @Param iconSize: number = 20;
  @Param btnW: number = 38;
  @Param btnH: number = 48;
  @Param selected: boolean = false;
  @Param disabled: boolean = false;
  /** 点击回调（透传 ClickEvent；无参写法仍兼容） */
  @Param onTap: (e: ClickEvent) => void = (_e: ClickEvent) => {};
  @Local private hov: boolean = false;

  build() {
    Column() {
      Image(this.icon)
        .width(this.iconSize)
        .height(this.iconSize)
        .draggable(false)
        .opacity(this.disabled ? 0.38 : 1)
      Image($r('app.media.paint_caret'))
        .width(8)
        .height(8)
        .draggable(false)
        .margin({ top: 3 })
        .opacity(this.disabled ? 0.38 : 0.85)
    }
    .justifyContent(FlexAlign.Center)
    .width(this.btnW)
    .height(this.btnH)
    .borderRadius(5)
    .backgroundColor(this.selected ? '#FFFFFF' : (this.hov && !this.disabled ? HOVER_BG : Color.Transparent))
    .border({
      width: this.selected ? 1 : 0,
      color: this.selected ? ACCENT : Color.Transparent
    })
    .hoverEffect(HoverEffect.None)
    .onHover((h: boolean) => {
      this.hov = h;
    })
    .onClick((e: ClickEvent) => {
      if (!this.disabled) {
        this.onTap(e);
      }
    })
  }
}

/** 横向紧凑下拉按钮：图标 + 右侧箭头（形状轮廓 / 形状填充 / 旋转 / 翻转，54×32 与原版一致） */
@ComponentV2
export struct CompactDropButton {
  @Param icon: Resource = $r('app.media.paint_caret');
  @Param iconSize: number = 16;
  @Param btnW: number = 54;
  @Param btnH: number = 32;
  @Param disabled: boolean = false;
  /** 点击回调（透传 ClickEvent；无参写法仍兼容） */
  @Param onTap: (e: ClickEvent) => void = (_e: ClickEvent) => {};
  @Local private hov: boolean = false;

  build() {
    Row({ space: 5 }) {
      Image(this.icon)
        .width(this.iconSize)
        .height(this.iconSize)
        .draggable(false)
        .opacity(this.disabled ? 0.38 : 1)
      Image($r('app.media.paint_caret'))
        .width(8)
        .height(8)
        .draggable(false)
        .opacity(this.disabled ? 0.38 : 0.85)
    }
    .justifyContent(FlexAlign.Center)
    .width(this.btnW)
    .height(this.btnH)
    .borderRadius(5)
    .backgroundColor(this.hov && !this.disabled ? HOVER_BG : Color.Transparent)
    .hoverEffect(HoverEffect.None)
    .onHover((h: boolean) => {
      this.hov = h;
    })
    .onClick((e: ClickEvent) => {
      if (!this.disabled) {
        this.onTap(e);
      }
    })
  }
}

/** 功能区分组标题（灰色小字） */
@ComponentV2
export struct GroupCaption {
  @Param label: string = '';

  build() {
    Text(this.label)
      .fontSize(11)
      .fontColor(TEXT_SUB)
      .margin({ top: 4 })
  }
}

/** 功能组之间的竖分隔线 */
@ComponentV2
export struct VDivider {
  @Param lineHeight: number = 74;

  build() {
    Column()
      .width(1)
      .height(this.lineHeight)
      .backgroundColor(DIVIDER)
      .margin({ left: 7, right: 7 })
  }
}

/** 命令栏文字菜单（文件 / 编辑 / 查看） */
@ComponentV2
export struct TextMenuButton {
  @Param label: string = '';
  @Param onTap: () => void = () => {};
  @Local private hov: boolean = false;

  build() {
    Text(this.label)
      .fontSize(13)
      .fontColor(TEXT_MAIN)
      .padding({ left: 10, right: 10 })
      .height(30)
      .borderRadius(5)
      .backgroundColor(this.hov ? HOVER_BG : Color.Transparent)
      .hoverEffect(HoverEffect.None)
      .onHover((h: boolean) => {
        this.hov = h;
      })
      .onClick(() => this.onTap())
  }
}

/** 标题栏窗口控制按钮（最小化 / 最大化·还原 / 关闭，使用鸿蒙系统 Symbol 图标） */
@ComponentV2
export struct WindowCaptionButton {
  @Param kind: string = 'min';
  @Local private hov: boolean = false;

  private iconRes(): Resource {
    if (this.kind === 'min') {
      return $r('sys.symbol.minus');
    }
    if (this.kind === 'close') {
      return $r('sys.symbol.xmark');
    }
    // V2 + @ObservedV2 单例：build 内直接读 paint.maximized 即响应
    return paint.maximized ? $r('sys.symbol.rectangle_on_rectangle') : $r('sys.symbol.square');
  }

  private iconColor(): string {
    if (this.kind === 'close' && this.hov) {
      return '#FFFFFF';
    }
    return this.hov ? '#000000' : '#1B1B1B';
  }

  build() {
    Stack() {
      SymbolGlyph(this.iconRes())
        .fontSize(13)
        .fontColor([this.iconColor()])
        .fontWeight(FontWeight.Regular)
        .draggable(false)
    }
    .width(44)
    .height(40)
    .backgroundColor(this.kind === 'close' && this.hov ? '#C42B1C' : (this.hov ? '#0000001A' : Color.Transparent))
    .hoverEffect(HoverEffect.None)
    .onHover((h: boolean) => {
      this.hov = h;
    })
    .onClick(():void => {
      const win = AppStorage.get<window.Window>('paintMainWindow');
      if (this.kind === 'min') {
        try {
          if (win) {
            win.minimize().catch(() => {
              // 最小化失败
            });
          }
        } catch (e) {
        }
      } else if (this.kind === 'max') {
        if (!win) {
          return;
        }
        try {
          if (paint.maximized) {
            win.recover().catch(() => {
              // 还原失败
            });
          } else {
            win.maximize(window.MaximizePresentation.EXIT_IMMERSIVE).catch(() => {
              // 最大化失败
            });
          }
        } catch (e) {
        }
      } else {
        try {
          const host = this.getUIContext().getHostContext();
          if (host) {
            (host as common.UIAbilityContext).terminateSelf();
          }
        } catch (e) {
        }
      }
    })
  }
}
