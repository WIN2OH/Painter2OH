/**
 * 通用小组件：图标按钮 / 带下拉箭头按钮 / 分组标题 / 分隔线 / 文字菜单
 * 全部 @ComponentV2：@ObservedV2 模型只能在 V2 组件里触发重渲染（V1 混用不更新）
 */
import { common } from '@kit.AbilityKit';
import { window } from '@kit.ArkUI';
import { paint } from '../model/PaintModel';

/**
 * 主题色一律走 resources/base/element/color.json（$r 引用），
 * 便于统一换肤与多设备适配；不要再写硬编码色值。
 * 注意：$r 返回 Resource（属 ResourceColor），可直接喂给
 * backgroundColor/fontColor/border.color/fill 等；Canvas 2D ctx
 * （strokeStyle/fillStyle）只认 string，绘图内容色仍用字面量。
 */
export const ACCENT = $r('app.color.paint_accent');
export const HOVER_BG = $r('app.color.paint_hover_bg');
export const SELECT_BG = $r('app.color.paint_select_bg');
export const TEXT_MAIN = $r('app.color.paint_text_main');
export const TEXT_SUB = $r('app.color.paint_text_secondary');
export const DIVIDER = $r('app.color.paint_divider');
export const BAR_BG = $r('app.color.paint_bar_bg');
export const TITLE_BG = $r('app.color.paint_title_bg');
export const CANVAS_BG = $r('app.color.paint_canvas_bg');
export const SURFACE = $r('app.color.paint_hover_bg');
/** 色板/色块描边（浅色=淡黑，深色=淡白；勿用固定黑，深色主题下会糊成一块） */
export const SWATCH_STROKE = $r('app.color.fluent_control_stroke_secondary');
/** 空色槽的虚线圆环 */
export const SWATCH_EMPTY_STROKE = $r('app.color.fluent_control_strong_stroke');

/**
 * 安全取组件宿主 UIAbilityContext（getHostContext 推荐替代已 deprecated 的全局 getContext）。
 * 统一入口用于消除「Function may throw exceptions」编译警告。
 */
export function hostContextOf(component: CustomComponent): common.UIAbilityContext | null {
  try {
    const host = component.getUIContext().getHostContext();
    if (host !== null && host !== undefined) {
      return host as common.UIAbilityContext;
    }
    return null;
  } catch (e) {
    return null;
  }
}


/** 方形图标按钮（悬停高亮；选中态 = 半透明 + 1px 强调色描边，与原版一致） */
@ComponentV2
export struct IconButton {
  @Param icon: Resource = $r('app.media.paint_caret');
  /** 叠加在同一按钮上的第二图标（如「适应窗口」激活态的实心圆） */
  @Param iconOverlay: Resource = $r('app.media.paint_caret');
  @Param showOverlay: boolean = false;
  @Param iconSize: number = 18;
  @Param btnW: number = 34;
  @Param btnH: number = 34;
  @Param radius: number = 5;
  @Param selected: boolean = false;
  /** 拆分按钮（图标+下拉箭头组合）的左半：选中描边由外层整体容器负责，本按钮不画选中态（hover 保留） */
  @Param bare: boolean = false;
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
      if (this.showOverlay) {
        Image(this.iconOverlay)
          .width(this.iconSize)
          .height(this.iconSize)
          .draggable(false)
          .opacity(this.disabled ? 0.38 : 1)
      }
    }
    .width(this.btnW)
    .height(this.btnH)
    .borderRadius(this.radius)
    .backgroundColor(this.selected && !this.bare ? SURFACE : Color.Transparent)
    .border({
      width: this.selected && !this.bare ? 1 : this.hov ? 1 : 0,
      color: this.selected && !this.bare ? ACCENT : this.hov ? $r('app.color.fluent_control_stroke_secondary') : Color.Transparent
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

/**
 * 拆分按钮选中框（选择 / 画笔组）：选中态对整个组合（图标 + 下方下拉箭头）描边——
 * 对齐原版（原版 1px 强调色圆角框包住两部分，而非只框图标半侧）。
 * 作为**背景层**叠在按钮组合下方（外层 Stack），不承载子内容：
 * 选中态必须经 @Param 传入——V2 在 build 修饰符里直接读跨组件 @Trace 单例属性时
 * 依赖收集不可靠（坑 7），会出现「工具已切换但描边不刷新」。
 */
@ComponentV2
export struct SplitButtonFrame {
  @Param selected: boolean = false;
  /** 外框宽（= 图标按钮宽，38） */
  @Param frameW: number = 38;
  /** 外框高（= 图标 38 + 下拉箭头 18 = 56） */
  @Param frameH: number = 56;

  build() {
    Column()
      .width(this.frameW)
      .height(this.frameH)
      .borderRadius($r('app.float.paint_radius_control'))
      .backgroundColor(this.selected ? SURFACE : Color.Transparent)
      .border({
        width: this.selected ? 1 : 0,
        color: this.selected ? ACCENT : Color.Transparent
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
    .backgroundColor(Color.Transparent)
    .border({
      width: this.selected ? 1 : this.hov ? 1 : 0,
      color: this.selected ? ACCENT : this.hov ? $r('app.color.fluent_control_stroke_secondary') : Color.Transparent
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
    .backgroundColor(Color.Transparent)
    .border({
      width: this.hov ? 1 : 0,
      color: this.hov ? $r('app.color.fluent_control_stroke_secondary') : Color.Transparent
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
  /** 左右外边距（Ribbon 组间分隔线用 6，其余用默认 7） */
  @Param marginH: number = 7;

  build() {
    Column()
      .width(1)
      .height(this.lineHeight)
      .backgroundColor(DIVIDER)
      .margin({ left: this.marginH, right: this.marginH })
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

  private iconColor(): ResourceColor {
    if (this.kind === 'close' && this.hov) {
      return $r('app.color.paint_close_hover_glyph');
    }
    return this.hov ? $r('app.color.paint_text_caption_hover') : $r('app.color.paint_text_main');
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
    .backgroundColor(this.kind === 'close' && this.hov ? $r('app.color.paint_close_hover') : (this.hov ? $r('app.color.paint_caption_scrim') : Color.Transparent))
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
          // 有未保存修改时先弹保存提示（标题栏关闭按钮同走退出流程）
          if (paint.document.modified || paint.selection.pastePending) {
            paint.savePromptAction = 'exit';
            paint.savePromptOpen = true;
            return;
          }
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
