import { paint } from '../model/PaintModel';
import { AllTools } from '../engine/tools/AllTools';
import { VScrollBar, HScrollBar, SCROLL_BAR_SIZE } from './widgets/CanvasScrollBar';
import { RulerCorner, HRuler, VRuler, RULER_SIZE } from './widgets/Ruler';
import { CanvasDisplay } from '../engine/render/CanvasDisplay';
import { CanvasGestures } from '../engine/input/CanvasGestures';
import { WorkspaceInput, canvasOrigin } from '../engine/input/WorkspaceInput';
import { CanvasSurface } from './canvas/CanvasSurface';
import { CanvasSliders, hasCanvasSliders } from './canvas/CanvasSliders';
import { BlurClearToolbar } from './canvas/BlurClearToolbar';

/** Scroll 内容层四周装饰余量（vp）：旋转钮/句柄/画布控制柄在画布边缘外仍完整可见可拖 */
const DECOR_PAD = 24;

@ComponentV2
export struct PaintCanvasArea {
  /** 宿主回调：组件实例挂载后把自身交给父级（Index 主题切换时需要显式驱动重投） */
  @Event onReady: (area: PaintCanvasArea) => void = (_area: PaintCanvasArea) => {};
  /** 画布滚动控制器（与自定义滚动条共享同一滚动位置） */
  private scroller: Scroller = new Scroller();
  /** 画布区整体尺寸（含滚动条，vp） */
  @Local private areaW: number = 0;
  @Local private areaH: number = 0;
  /** 当前滚动偏移（vp），由 Scroller 同步 */
  @Local private offX: number = 0;
  @Local private offY: number = 0;
  /** 上一次画布内容尺寸（vp）：缩放或图像尺寸变化后把画布重新居中 */
  private lastContentW: number = paint.document.canvasW * paint.viewport.zoom / 100;
  private lastContentH: number = paint.document.canvasH * paint.viewport.zoom / 100;
  private display: CanvasDisplay = new CanvasDisplay();
  private gestures: CanvasGestures = new CanvasGestures();
  private workspace: WorkspaceInput = new WorkspaceInput(this.gestures.resize, this.scroller, DECOR_PAD);
  /** 主题切换瞬态：主/预览 Canvas 置 100%，用尺寸变化触发 onAreaChange 按新主题重画 */
  @Local private themeRefresh: boolean = false;

  /** Index 在系统深浅色切换时调用（V1 组件读不到 V2 单例，只能显式通知） */
  refreshTheme(): void {
    this.themeRefresh = true;
    setTimeout(() => {
      this.themeRefresh = false;
    }, 80);
  }

  aboutToDisappear(): void {
    this.display.detach();
  }

  aboutToAppear(): void {
    AllTools.registerBuiltinTools();
    this.display.attach(this.getUIContext());
    this.onReady(this);
  }

  /** 画布内容尺寸（vp，随缩放变化） */
  private contentW(): number {
    // 画布 + Scroll 内容层四周 24vp 装饰余量（DECOR_PAD，与 build 中 .padding(24) 一致）
    return paint.document.canvasW * paint.viewport.zoom / 100 + DECOR_PAD * 2;
  }

  private contentH(): number {
    return paint.document.canvasH * paint.viewport.zoom / 100 + DECOR_PAD * 2;
  }

  /** 标尺占用（vp）：查看菜单开启标尺且非全屏时，滚动视口顶部/左侧各让出 20vp */
  private rulerInset(): number {
    return paint.viewport.showRuler && !paint.viewport.fullscreen ? RULER_SIZE : 0;
  }

  /** 横向标尺条长（vp）：区域宽 − 角块 20 */
  private hRulerLen(): number {
    return Math.max(0, this.areaW - RULER_SIZE);
  }

  /** 纵向滚动条：内容高度超过可用高度（扣除横向滚动条与标尺占用）时常驻显示 */
  private hasVBar(): boolean {
    if (this.areaW <= 0 || this.areaH <= 0) {
      return false;
    }
    const inset = this.rulerInset();
    const needH = this.contentW() > this.areaW - inset;
    return this.contentH() > this.areaH - inset - (needH ? SCROLL_BAR_SIZE : 0);
  }

  /** 横向滚动条：内容宽度超过可用宽度（扣除纵向滚动条与标尺占用）时常驻显示 */
  private hasHBar(): boolean {
    if (this.areaW <= 0 || this.areaH <= 0) {
      return false;
    }
    const inset = this.rulerInset();
    const needV = this.contentH() > this.areaH - inset;
    return this.contentW() > this.areaW - inset - (needV ? SCROLL_BAR_SIZE : 0);
  }

  private vBarViewport(): number {
    return Math.max(0, this.areaH - this.rulerInset() - (this.hasHBar() ? SCROLL_BAR_SIZE : 0));
  }

  private hBarViewport(): number {
    return Math.max(0, this.areaW - this.rulerInset() - (this.hasVBar() ? SCROLL_BAR_SIZE : 0));
  }

  /** 从 Scroller 同步绝对偏移（滚轮/滑块/程序滚动统一入口） */
  private syncOffset(): void {
    const o: OffsetResult = this.scroller.currentOffset();
    if (this.offX !== o.xOffset) {
      this.offX = o.xOffset;
    }
    if (this.offY !== o.yOffset) {
      this.offY = o.yOffset;
    }
  }

  private scrollTo(x: number, y: number): void {
    this.scroller.scrollTo({ xOffset: x, yOffset: y, animation: false });
    this.offX = x;
    this.offY = y;
  }

  /**
   * 画布内容尺寸变化（缩放 / 图像属性改尺寸）后重新居中：
   * 可滚动方向让画布中心对准滚动视口中心，未溢出的方向偏移归零（Scroll 的 align(Center) 负责居中）。
   * 对齐原版默认「居中」而非从左上角展开。
   */
  private recenterAfterResize(): void {
    const cw = this.contentW();
    const ch = this.contentH();
    if (cw === this.lastContentW && ch === this.lastContentH) {
      return;
    }
    this.lastContentW = cw;
    this.lastContentH = ch;
    const vw = this.hBarViewport();
    const vh = this.vBarViewport();
    const x = Math.max(0, (cw - vw) / 2);
    const y = Math.max(0, (ch - vh) / 2);
    // 尺寸变化后画布在下一帧才完成布局，延迟到布局结束再滚动，否则会被旧内容范围钳制为 0
    setTimeout(() => {
      this.scrollTo(x, y);
    }, 50);
    // 部分情况下 Scroll 在内容尺寸二次布局后会回到 0，再补一次居中
    setTimeout(() => {
      this.scrollTo(x, y);
    }, 300);
  }

  @Builder
  private workspaceScroll() {
    Scroll(this.scroller) {
      Stack() {
        CanvasSurface({
          gestures: this.gestures,
          display: this.display,
          themeRefresh: this.themeRefresh,
          onResize: () => this.recenterAfterResize()
        })
      }
      .align(Alignment.Center)
      .padding(DECOR_PAD)
    }
    .layoutWeight(1)
    .height('100%')
    // 原生滚动条关闭，由自定义滚动条驱动同一 Scroller（原版为 12vp 经典滚动条）
    .scrollBar(BarState.Off)
    .scrollable(ScrollDirection.FREE)
    // 保留双轴 Scroller，禁用容器自身滚动，避免抢走外侧控制柄的拖拽。
    .enableScrollInteraction(false)
    .align(Alignment.Center)
    .edgeEffect(EdgeEffect.None)
    .onDidScroll(() => this.syncOffset())
    .onTouch((e: TouchEvent) => this.workspace.touch(e))
    .onClick((e: ClickEvent) => this.workspace.click(e))
    .onAreaChange((_oldValue: Area, newValue: Area) => {
      // 视口尺寸上报（查看菜单"适应窗口"缩放用）
      paint.viewport.width = Number(newValue.width);
      paint.viewport.height = Number(newValue.height);
      // 适应窗口激活时，视口变化（窗口缩放/状态栏切换等）保持画布完整可见
      if (paint.viewport.fitView) {
        paint.viewport.zoomFit();
      }
      this.syncOffset();
    })
  }

  build() {
    Stack({ alignContent: Alignment.Start }) {
      // 画布 + 自定义滚动条：滚动条占 12vp，不遮挡画布内容
      Column() {
        // 横向标尺条（查看菜单「标尺」；全屏查看模式隐藏）
        if (paint.viewport.showRuler && !paint.viewport.fullscreen) {
          Row() {
            RulerCorner()
            HRuler({
              weight: 1,
              originX: canvasOrigin(paint.viewport.width, this.contentW(), this.offX, DECOR_PAD),
              zoomFactor: paint.viewport.zoom / 100,
              stripLen: this.hRulerLen()
            })
          }
          .width('100%')
          .height(RULER_SIZE)
        }
        Row() {
          // 纵向标尺条（与横向标尺同时启停；事件穿透）
          if (paint.viewport.showRuler && !paint.viewport.fullscreen) {
            VRuler({
              originY: canvasOrigin(paint.viewport.height, this.contentH(), this.offY, DECOR_PAD),
              zoomFactor: paint.viewport.zoom / 100,
              stripLen: this.vBarViewport()
            })
          }
          this.workspaceScroll()
          // 纵向滚动条：内容超出时紧贴滚动区右侧常驻显示（全屏查看模式隐藏）
          if (this.hasVBar() && !paint.viewport.fullscreen) {
            VScrollBar({
              viewport: this.vBarViewport(),
              content: this.contentH(),
              scrollOffset: this.offY,
              onScrollTo: (v: number): void => this.scrollTo(this.offX, v)
            })
          }
        }
        .justifyContent(FlexAlign.Center)
        .alignItems(VerticalAlign.Center)
        .width('100%')
        .layoutWeight(1)

        // 横向滚动条：内容超出时紧贴滚动区底部常驻显示（右下角补一块轨道色；全屏查看模式隐藏）
        if (this.hasHBar() && !paint.viewport.fullscreen) {
          Row() {
            HScrollBar({
              viewport: this.hBarViewport(),
              content: this.contentW(),
              scrollOffset: this.offX,
              onScrollTo: (v: number): void => this.scrollTo(v, this.offY)
            })
            if (this.hasVBar()) {
              Row()
                .width(SCROLL_BAR_SIZE)
                .height(SCROLL_BAR_SIZE)
                .backgroundColor($r('app.color.paint_bar_bg'))
            }
          }
          .width('100%')
          .height(SCROLL_BAR_SIZE)
        }
      }
      .justifyContent(FlexAlign.Center)
      .alignItems(HorizontalAlign.Center)
      .width('100%')
      .height('100%')
      .onAreaChange((_oldValue: Area, newValue: Area) => {
        this.areaW = Number(newValue.width);
        this.areaH = Number(newValue.height);
        this.syncOffset();
      })

      if (!paint.viewport.fullscreen && hasCanvasSliders(paint.tool)) {
        CanvasSliders({ tool: paint.tool, areaH: this.areaH, horizontalBar: this.hasHBar() })
      }
      if (paint.blurClearMode && this.areaW > 0) {
        BlurClearToolbar()
      }
    }
    .width('100%')
    .height('100%')
    .backgroundColor(Color.Transparent)
  }
}
