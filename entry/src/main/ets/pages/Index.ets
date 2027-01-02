/**
 * 主页面：标题栏 → 命令栏 → 功能区 → 画布区 → 状态栏
 * 菜单/弹窗均为系统 bindPopup（挂在各触发按钮上），本页不承载面板。
 * 真全屏（F11 / 查看菜单，engine/window/AppWindow）：窗口沉浸 maximize 铺满整屏 +
 * 隐藏标题栏/命令栏/功能区/状态栏与全部工具（滑条/滚动条/控制柄），画布占满、画笔不响应，
 * 点击界面任意处自动退出（原版逻辑；Esc/F11 仍可退出）。
 */
import { PaintTitleBar } from '../view/PaintTitleBar';
import { PaintCommandBar } from '../view/PaintCommandBar';
import { PaintRibbon, RIBBON_HEIGHT } from '../view/PaintRibbon';
import { PaintCanvasArea } from '../view/PaintCanvasArea';
import { PaintStatusBar } from '../view/PaintStatusBar';
import { TextToolbar } from '../view/TextToolbar';
import { ImagePropsDialog } from '../view/ImagePropsDialog';
import { ResizeDialog } from '../view/ResizeDialog';
import { RotateCustomDialog } from '../view/RotateCustomDialog';
import { EditColorsDialog } from '../view/EditColorsDialog';
import { SaveChangesDialog } from '../view/SaveChangesDialog';
import { ThumbnailPanel, thumbnailCardWidth } from '../view/ThumbnailPanel';
import { SettingsPage } from '../view/SettingsPage';
import { RecentUpdatesPage } from '../view/RecentUpdatesPage';
import { LayerPanel } from '../view/layers/LayerPanel';
import { layers } from '../engine/layers/LayerState';
import { paint } from '../model/PaintModel';
import { PaintTool } from '../model/PaintTypes';
import { KeyboardShortcuts } from '../engine/input/KeyboardShortcuts';
import { AppWindow } from '../engine/window/AppWindow';
import { ACCENT, hostContextOf } from '../view/Common';
import { deviceInfo } from '@kit.BasicServicesKit';
import { common } from '@kit.AbilityKit';
import { themeMode } from '../engine/theme/ThemeMode';

@Entry
@Component
struct Index {
  @State MainOnFocused: boolean = true;
  @State private commandBottom: number = 0;

  private workspaceTop(): number {
    return this.commandBottom + (paint.ribbonAutoHide ? 0 : RIBBON_HEIGHT);
  }

  onBackPress(): boolean {
    if (paint.recentUpdatesOpen) { paint.recentUpdatesOpen = false; return true; }
    if (paint.ribbonFloating) { paint.ribbonFloating = false; return true; }
    if (!paint.settingsOpen) { return false; }
    paint.settingsOpen = false;
    return true;
  }
  /**
   * 主题重建计数器：系统深浅色切换时 themeMode.dark 翻转，组件重建让 Canvas 类控件
   * （棋盘格、缩略预览）的 onReady 重新执行——$r 颜色资源本身由系统自动切换。
   */
  @State themeSeq: number = themeMode.dark ? 1 : 0;
  /** 画布区子组件引用（真实实例，主题切换时让其重投棋盘格等字符串色） */
  private canvasArea: PaintCanvasArea | null = null;

  /** 宽屏设备（2in1/平板）：缩略图停靠画布右侧单独占位；手机用浮动卡片 */
  private wideDevice(): boolean {
    const t = deviceInfo.deviceType;
    return t === '2in1' || t === 'tablet';
  }

  /** 显式的普通方法（非生命周期）：读取新值并同步到本组件状态 */
  private bindTheme(): void {
    if (this.themeSeq !== (themeMode.dark ? 1 : 0)) {
      this.themeSeq = themeMode.dark ? 1 : 0;
      // V1 组件读不到 V2 单例的 @Trace：这里显式驱动画布区重投
      this.canvasArea?.refreshTheme();
    }
  }

  build() {
    Stack() {
      Column() {
        if (!paint.viewport.fullscreen) {
          if (deviceInfo.deviceType === '2in1') {
            PaintTitleBar()
          }
          Column() {
            PaintCommandBar()
          }.width('100%')
          .onAreaChange((_old: Area, area: Area) => {
            // 与根 Stack 共用局部原点，不重复计入系统安全区。
            this.commandBottom = Number(area.position.y) + Number(area.height);
          })
          .visibility(paint.settingsOpen ? Visibility.None : Visibility.Visible)
          if (!paint.ribbonAutoHide && !paint.settingsOpen) {
            PaintRibbon()
          }
        }
        // 画布区：右侧停靠栏（图层 / 缩略图）单独占位，画布收缩、滚动条留在栏左侧
        // （原版 AppChrome 右列布局）；全屏隐藏。图层栏对所有设备形态都停靠，
        // 手机端缩略图仍走根 Stack 的浮动卡片。
        Row() {
          PaintCanvasArea({ onReady: (area: PaintCanvasArea): void => {
            this.canvasArea = area;
            this.bindTheme();
          } })
            .onAreaChange((_o: Area, n: Area) => {
              if (Number(n.width) > 0) {
                this.bindTheme();
              }
            })
            .layoutWeight(1)
          if (!paint.viewport.fullscreen && this.wideDevice() && paint.viewport.thumbnailOpen) {
            ThumbnailPanel({ docked: true })
          }
          if (!paint.viewport.fullscreen && layers.open) {
            LayerPanel()
          }
        }
        .width('100%')
        .layoutWeight(1)
        .visibility(paint.settingsOpen ? Visibility.None : Visibility.Visible)
        if (!paint.viewport.fullscreen && paint.viewport.showStatusBar) {
          PaintStatusBar()
            .visibility(paint.settingsOpen ? Visibility.None : Visibility.Visible)
        }
      }
      .width('100%')
      .height('100%')

      // 文本格式条浮层（文字工具激活时，Ribbon 底缘下方；原版为 Popup 浮层不占布局）
      // 仅用 position(y)，x 由根 Stack 居中（不用 translate；否则 bindPopup 锚点会偏移）
      if (!paint.viewport.fullscreen && paint.tool === PaintTool.Text) {
        Row() {
          Blank()
            .hitTestBehavior(HitTestMode.Transparent)
          Scroll(){
            TextToolbar()
          }
          .scrollable(ScrollDirection.Horizontal)
          .borderRadius($r('app.float.paint_radius_card'))
          .shadow({ radius: 14, color: $r('app.color.paint_popup_shadow'), offsetY: 3 })
          Blank()
            .hitTestBehavior(HitTestMode.Transparent)
        }
        .width('100%')
        .align(Alignment.Center)
        .position({ y: this.workspaceTop() + 8 })
        .hitTestBehavior(HitTestMode.Transparent)
        .visibility(paint.settingsOpen ? Visibility.None : Visibility.Visible)
      }

      // 全屏查看模式（原版逻辑）：纯展示——透明拦截层盖住画布（画笔/工具/滚动条不再响应），
      // 点击界面任意处自动退出全屏；对话框渲染在其后仍可正常交互
      if (paint.viewport.fullscreen) {
        Column()
          .width('100%')
          .height('100%')
          .backgroundColor(Color.Transparent)
          .hitTestBehavior(HitTestMode.Block)
          .onClick(() => {
            AppWindow.setFullscreen(false);
          })
      }

      // 自动隐藏时不占画布空间。外部首次按下只关闭浮层，避免落笔。
      if (paint.ribbonFloating && !paint.viewport.fullscreen && !paint.settingsOpen) {
        Column().width('100%').height('100%').hitTestBehavior(HitTestMode.Block)
          .onTouch((event: TouchEvent) => {
            if (event.type === TouchType.Down) { paint.ribbonFloating = false; }
          })
        Column() {
          PaintRibbon()
        }.width('100%').position({ x: 0, y: this.commandBottom })
        .shadow({ radius: 10, color: $r('app.color.paint_popup_shadow'), offsetY: 3 })
      }

      // 图像属性对话框（文件 → 图像属性 / Ctrl+E）
      if (paint.imagePropsOpen) {
        ImagePropsDialog()
      }

      // 重设大小和倾斜对话框（图像组 → 重设大小）
      if (paint.resizeOpen) {
        ResizeDialog()
      }

      // 旋转自定义对话框（图像组 → 旋转 → 旋转自定义）
      if (paint.rotateCustomOpen) {
        RotateCustomDialog()
      }

      // 编辑颜色对话框（颜色组 → 编辑颜色）
      if (paint.editColorsOpen) {
        EditColorsDialog()
      }

      // 缩略图面板（手机：画布区右上浮动卡片，不占布局；宽屏走画布区停靠，见上方 Row）
      if (!paint.viewport.fullscreen && !paint.ribbonFloating && paint.viewport.thumbnailOpen && !this.wideDevice()) {
        ThumbnailPanel()
          .position({
            x: Math.max(12, paint.viewport.width - thumbnailCardWidth() - 12),
            y: this.workspaceTop() + 8
          })
      }

      if (paint.settingsOpen) {
        Column() {
          if (deviceInfo.deviceType === '2in1') {
            PaintTitleBar()
          }
          Stack() {
            // 拦截层放在设置控件后方，不阻止主题选项和返回按钮接收点击。
            Column().width('100%').height('100%').hitTestBehavior(HitTestMode.Block)
            SettingsPage({ onBack: (): void => { paint.settingsOpen = false; } })
          }.width('100%').layoutWeight(1)
        }.width('100%').height('100%').backgroundColor(Color.Transparent)
      }

      if (paint.recentUpdatesOpen) {
        RecentUpdatesPage()
      }

      // 保存提示对话框（退出/新建/打开前，有未保存修改时；通过后执行待办动作）
      if (paint.savePromptOpen) {
        SaveChangesDialog()
      }

      // 图片解码遮罩：打开/导入/保存/分享期间拦截全部交互
      if (paint.busy) {
        Column({ space: 12 }) {
          LoadingProgress()
            .width(36)
            .height(36)
            .color(ACCENT)
          Text(paint.busyText)
            .fontSize(13)
            .fontColor($r('app.color.paint_text_main'))
        }
        .width('100%')
        .height('100%')
        .justifyContent(FlexAlign.Center)
        .backgroundColor($r('app.color.paint_busy_scrim'))
        .hitTestBehavior(HitTestMode.Block)
      }

    }
    .width('100%')
    .height('100%')
    .backgroundColor(this.MainOnFocused ? $r('app.color.Transparent') : $r('app.color.window_background'))
    .backdropBlur(100)
    .onAreaChange((_oldValue: Area, newValue: Area) => {
      // 窗口内容区宽（停靠缩略图的宽度分配用；不受画布收缩影响）
      const w = Number(newValue.width);
      if (w > 0 && Math.abs(w - paint.windowW) > 0.5) {
        paint.windowW = w;
      }
    })
    .onBlur(() => { this.MainOnFocused = false; })
    .onFocus(() => { this.MainOnFocused = true; })
    .expandSafeArea([SafeAreaType.SYSTEM], [SafeAreaEdge.TOP, SafeAreaEdge.BOTTOM])
    // 全局快捷键：逻辑在 engine/input/KeyboardShortcuts.ets（键码用 SDK KeyCode 枚举，映射表见 engine/input/KeyMap.ets）
    .focusable(true)
    .defaultFocus(true)
    .onKeyEvent((e: KeyEvent) => {
      const context = hostContextOf(this);
      if (context !== null) {
        KeyboardShortcuts.handle(e, context, this.getUIContext());
      }
    })
  }
}
