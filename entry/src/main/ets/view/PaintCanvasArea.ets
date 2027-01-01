/**
 * 画布区：主画布（已提交像素）+ 透明预览画布（活跃笔画）+ 浮动滑条
 * 职责仅剩：布局、坐标换算、手势转发 ToolRegistry、全量重放（撤销/缩放/尺寸变化）。
 * 绘制逻辑全部在 engine/（工具、渲染注册表、命令）。
 */
import { paint, PaintTool } from '../model/PaintModel';
import { history } from '../engine/PaintCommand';
import { canEditLayer } from '../engine/tools/LayerEditing';
import { ToolRegistry, ToolEvent } from '../engine/tools/ToolRegistry';
import { AllTools, shapeTool } from '../engine/tools/AllTools';
import { commitEditingText, refreshTextPreview, TextBoxDrag } from '../engine/tools/TextTool';
import { Preview } from '../engine/render/Preview';
import { DocumentBitmap } from '../engine/render/DocumentBitmap';
import { MainCanvas } from '../engine/render/MainCanvas';
import { SelectionFloat } from '../engine/selection/SelectionFloat';
import { SelectionMask, SelectionSnapshot } from '../engine/selection/SelectionMask';
import { deselect, enterBlurClear } from '../engine/selection/SelectionCommands';
import { CanvasResizeCommand } from '../engine/commands/CanvasResizeCommand';
import { replayLayers } from '../engine/layers/LayerReplay';
import { VSlider } from './widgets/VSlider';
import { VScrollBar, HScrollBar, SCROLL_BAR_SIZE } from './widgets/CanvasScrollBar';
import { SelectionOverlay } from './SelectionOverlay';
import { TextFrameOverlay } from './TextFrameOverlay';
import { CANVAS_BG, ACCENT } from './Common';
import { layers } from '../engine/layers/LayerState';
import { BlurClearSession } from '../engine/image/BlurClearSession';
import { PaintButton } from './widgets/PaintButton';
import { RulerCorner, HRuler, VRuler, RULER_SIZE } from './widgets/Ruler';

/** 浮动滑条：最大长度（vp，原版卡片 366 高 = 316 + 固定占用 50） */
const SLIDER_MAX_LEN = 316;
/** Scroll 内容层四周装饰余量（vp）：旋转钮/句柄/画布控制柄在画布边缘外仍完整可见可拖 */
const DECOR_PAD = 24;
/** 浮动滑条卡片除滑条外的固定占用：上下内边距 12+14 + 图标 16 + 图标下间距 8 */
const SLIDER_CARD_CHROME = 50;
/** 橡皮「生成式清除」按钮块（28 高 + 6 上间距）：仅橡皮的大小卡需要，另一张卡用留白补齐等高 */
const SLIDER_MAGIC_BTN_BLOCK = 34;
/** 滑条卡片与画布视口上下的留白总量（vp）；最小长度略大于滑块盘直径，保证滑块仍可拖动 */
const SLIDER_VIEW_GAP = 12;
const SLIDER_MIN_LEN = 24;

@ComponentV2
export struct PaintCanvasArea {
  /** 宿主回调：组件实例挂载后把自身交给父级（Index 主题切换时需要显式驱动重投） */
  @Event onReady: (area: PaintCanvasArea) => void = (_area: PaintCanvasArea) => {};
  private settings: RenderingContextSettings = new RenderingContextSettings(true);
  private ctx: CanvasRenderingContext2D = new CanvasRenderingContext2D(this.settings);
  private previewSettings: RenderingContextSettings = new RenderingContextSettings(true);
  private previewCtx: CanvasRenderingContext2D = new CanvasRenderingContext2D(this.previewSettings);
  /** 画布滚动控制器（与自定义滚动条共享同一滚动位置） */
  private scroller: Scroller = new Scroller();
  /** 画布区整体尺寸（含滚动条，vp） */
  @Local private areaW: number = 0;
  @Local private areaH: number = 0;
  /** 当前滚动偏移（vp），由 Scroller 同步 */
  @Local private offX: number = 0;
  @Local private offY: number = 0;
  private outsideSelectionDrag: boolean = false;
  /** 上一次画布内容尺寸（vp）：缩放或图像尺寸变化后把画布重新居中 */
  private lastContentW: number = paint.canvasW * paint.zoom / 100;
  private lastContentH: number = paint.canvasH * paint.zoom / 100;
  /** 当前鼠标按键是否为右键（按下时更新，拖拽期间有效）：右键 = 用「另一个颜色」绘制 */
  private mouseRight: boolean = false;
  /** 最近一次按下的鼠标按键（onClick 在抬手后才触发，需保留下来供单击类工具使用） */
  private lastRight: boolean = false;
  /** 右键拖动进行中：右键拖拽由 onMouse 驱动（PanGesture 不保证响应鼠标右键） */
  private rightDrawing: boolean = false;
  private rightMoved: boolean = false;
  private rightDownX: number = 0;
  private rightDownY: number = 0;
  /** 右键按下已在 onMouse 中处理：若 onClick 也因右键触发，跳过一次避免重复落笔 */
  private suppressClick: boolean = false;
  private textDrag: TextBoxDrag = new TextBoxDrag();
  /** 拖拽模式：0=工具手势，1=选区缩放，2=画布缩放，3=选区内容旋转，4=文字框缩放 */
  private dragMode: number = 0;
  /** 缩放句柄索引：0 左上/1 上/2 右上/3 左/4 右/5 左下/6 下/7 右下 */
  private resizeHandle: number = -1;
  private resizeStartX: number = 0;
  private resizeStartY: number = 0;
  private resizeBaseX: number = 0;
  private resizeBaseY: number = 0;
  private resizeBaseW: number = 0;
  private resizeBaseH: number = 0;
  /** 选区缩放是否已抬起像素（首次拖动捕获，缩放的是内容而非只缩框） */
  private selResizeFloating: boolean = false;
  /** 补集选区手柄缩放时的源形状（非补集为 null） */
  private resizeBaseSel: SelectionSnapshot | null = null;
  /** 旋转起始角（按下点相对选区中心）与按下时累计角 */
  private rotStartAngle: number = 0;
  private rotBaseAngle: number = 0;
  /** 画布缩放拖动中的预览尺寸（画布逻辑像素；松手才应用） */
  @Local private canvasResizeActive: boolean = false;
  @Local private canvasResizeW: number = 0;
  @Local private canvasResizeH: number = 0;

  private historyListener: number = 0;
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
    history.unsubscribe(this.historyListener);
    DocumentBitmap.ui = null;
  }

  aboutToAppear(): void {
    AllTools.registerBuiltinTools();
    // 位图显示管线：命令渲染进文档分辨率离屏位图（DocumentBitmap，经 RenderContext 注入），
    // 屏幕主画布/预览层只做最近邻位图投递（MainCanvas/Preview）——
    // 放大 = 像素锯齿（对齐原版 DIB 语义），100% 时与矢量直绘逐像素等价。
    MainCanvas.screenCtx = this.ctx;
    Preview.screenCtx = this.previewCtx;
    DocumentBitmap.ui = this.getUIContext();
    this.historyListener = history.subscribe(() => this.onHistoryChange());
    this.onReady(this);
  }

  private scaleFactor(): number {
    return paint.zoom / 100;
  }

  /** 历史变化：撤销/重做/新建/清空置 needsReplay 时全量重放文档位图；
   *  其余变化（execute/redo 增量命令已直接画进位图）只需重投屏幕 */
  private onHistoryChange(): void {
    if (history.needsReplay) {
      history.needsReplay = false;
      this.replayAll();
    } else {
      DocumentBitmap.updateThumbs();
      MainCanvas.refresh();
    }
  }

  /** 全量重放：清空文档位图并按序重放命令栈，重投屏幕与预览层（撤销/新建/文档尺寸变化） */
  private replayAll(): void {
    replayLayers();
    DocumentBitmap.updateThumbs();
    MainCanvas.refresh();
    Preview.render();
  }

  /** 最后一次手势/鼠标的逻辑坐标（onActionEnd 不带坐标，自由选区/形状抬手收口要用真实终点） */
  private lastDocX: number = 0;
  private lastDocY: number = 0;

  /** px2fp 安全包装（全局 px2fp 已 deprecated；改走 UIContext 实例方法，失败回退原值） */
  private safePx2fp(v: number): number {
    try {
      return this.getUIContext().px2fp(v);
    } catch (e) {
      return v;
    }
  }

  /** 逻辑坐标换算（物理事件 -> 画布逻辑坐标）；secondary = 鼠标右键 */
  private logical(lx: number, ly: number, secondary: boolean = false): ToolEvent {
    const k = this.scaleFactor();
    return new ToolEvent(lx / k, ly / k, secondary);
  }

  private allowTool(): boolean {
    return paint.tool === PaintTool.Picker || paint.tool === PaintTool.Magnifier || canEditLayer();
  }

  /** 画布点击统一入口：文字编辑框外先提交，再交给当前工具单击（左键 / 右键共用） */
  private tapAt(ev: ToolEvent): void {
    if (!this.allowTool()) { return; }
    if (this.insideEditBox(ev.x, ev.y)) {
      return;
    }
    if (paint.textEditing) {
      commitEditingText();
    }
    ToolRegistry.current().onClick(ev);
  }

  /** 右键按下：单击类工具立即执行，绘制类工具开始笔画（右键拖动由 onMouse 后续驱动） */
  private beginRight(ev: ToolEvent): void {
    if (!this.allowTool()) { return; }
    this.rightDrawing = true;
    this.rightMoved = false;
    this.rightDownX = ev.x;
    this.rightDownY = ev.y;
    if (paint.textEditing) {
      commitEditingText();
    }
    const h = ToolRegistry.current();
    if (h.isClickType()) {
      h.onClick(ev);
    } else {
      h.onDown(ev);
    }
  }

  /** 点击是否落在文字编辑框内（逻辑坐标；框内点击交给 TextArea 定位光标） */
  private insideEditBox(lx: number, ly: number): boolean {
    if (!paint.textEditing || paint.tool !== PaintTool.Text) {
      return false;
    }
    const grip = 4 / this.scaleFactor();
    return lx >= paint.textX - grip && lx <= paint.textX + paint.textBoxW + grip
      && ly >= paint.textY - grip && ly <= paint.textY + paint.textBoxH + grip;
  }

  /** 画布内容尺寸（vp，随缩放变化） */
  private contentW(): number {
    // 画布 + Scroll 内容层四周 24vp 装饰余量（DECOR_PAD，与 build 中 .padding(24) 一致）
    return paint.canvasW * paint.zoom / 100 + DECOR_PAD * 2;
  }

  private contentH(): number {
    return paint.canvasH * paint.zoom / 100 + DECOR_PAD * 2;
  }

  /** 标尺占用（vp）：查看菜单开启标尺且非全屏时，滚动视口顶部/左侧各让出 20vp */
  private rulerInset(): number {
    return paint.showRuler && !paint.fullscreen ? RULER_SIZE : 0;
  }

  /** 画布文档原点在滚动视口内的 X（vp）：横向标尺刻度相位与画布左缘对齐 */
  private canvasOriginX(): number {
    const spare = paint.viewportW - this.contentW();
    return DECOR_PAD + (spare >= 0 ? spare / 2 : -this.offX);
  }

  /** 画布文档原点在滚动视口内的 Y（vp）：纵向标尺刻度相位与画布上缘对齐 */
  private canvasOriginY(): number {
    const spare = paint.viewportH - this.contentH();
    return DECOR_PAD + (spare >= 0 ? spare / 2 : -this.offY);
  }

  /** 横向标尺条长（vp）：区域宽 − 角块 20 */
  private hRulerLen(): number {
    return Math.max(0, this.areaW - RULER_SIZE);
  }

  /** 纵向标尺条长（vp）：区域高 − 顶条 20 − 横向滚动条 */
  private vRulerLen(): number {
    return Math.max(0, this.areaH - this.rulerInset() - (this.hasHBar() ? SCROLL_BAR_SIZE : 0));
  }

  /**
   * 浮动滑条长度：画布区足够高时保持原版 316；不足时随容器缩短
   * （扣除卡片固定占用、上下留白，并避开横向滚动条），避免卡片上下被裁剪。
   * 首帧 areaH 尚未上报时按最大长度渲染，布局完成后自动收敛。
   */
  private sliderLen(): number {
    if (this.areaH <= 0) {
      return SLIDER_MAX_LEN;
    }
    const reserved = SLIDER_CARD_CHROME + SLIDER_VIEW_GAP
      + (paint.tool === PaintTool.Eraser ? SLIDER_MAGIC_BTN_BLOCK : 0)
      + (this.hasHBar() ? SCROLL_BAR_SIZE : 0);
    return Math.max(SLIDER_MIN_LEN, Math.min(SLIDER_MAX_LEN, Math.floor(this.areaH - reserved)));
  }

  /** 两张滑条卡统一高度：橡皮时含底部清除按钮块，保证大小/不透明度容器等高 */
  private sliderCardH(): number {
    return this.sliderLen() + SLIDER_CARD_CHROME
      + (paint.tool === PaintTool.Eraser ? SLIDER_MAGIC_BTN_BLOCK : 0);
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

  /** 就近命中 8 个句柄（坐标数组顺序：左上/上/右上/左/右/左下/下/右下），半径单位画布逻辑像素 */
  private nearestHandle(ev: ToolEvent, pts: number[][], radius: number): number {
    let best = -1;
    let bestD = radius;
    for (let i = 0; i < pts.length; i++) {
      const dx = ev.x - pts[i][0];
      const dy = ev.y - pts[i][1];
      const d = Math.sqrt(dx * dx + dy * dy);
      if (d <= bestD) {
        bestD = d;
        best = i;
      }
    }
    return best;
  }

  /** 选区 8 个缩放句柄的位置（画布逻辑坐标） */
  private selectionHandlePoints(): number[][] {
    const x0 = paint.selX;
    const y0 = paint.selY;
    const x1 = paint.selX + paint.selW;
    const y1 = paint.selY + paint.selH;
    const xm = x0 + paint.selW / 2;
    const ym = y0 + paint.selH / 2;
    return [[x0, y0], [xm, y0], [x1, y0], [x0, ym], [x1, ym], [x0, y1], [xm, y1], [x1, y1]];
  }

  /** 旋转手柄位置（画布逻辑坐标：选框上缘正中外 14 逻辑像素，覆盖层 28vp 圆钮折算） */
  private selectionRotateHandlePoint(): number[] {
    const z = this.scaleFactor();
    // 与覆盖层同一规则：贴近画布上缘时圆钮移到框内 4..26vp（中心 15vp）。
    const cy = paint.selY * z - 28 < 0
      ? paint.selY + 15 / z
      : paint.selY - 17 / z;
    return [paint.selX + paint.selW / 2, cy];
  }

  /** 画布 8 个缩放句柄的位置（画布逻辑坐标；显示在画布边框上） */
  private canvasHandlePoints(): number[][] {
    const w = paint.canvasW;
    const h = paint.canvasH;
    return [[0, 0], [w / 2, 0], [w, 0], [0, h / 2], [w, h / 2], [0, h], [w / 2, h], [w, h]];
  }

  /** 按下点相对 (cx, cy) 的角度（弧度，atan2） */
  private pointAngle(x: number, y: number, cx: number, cy: number): number {
    return Math.atan2(y - cy, x - cx);
  }

  /** 判断按下点是否抓住句柄/旋转手柄；抓住则进入对应拖拽模式（返回 true 表示已接管本次手势） */
  private beginHandleDrag(ev: ToolEvent): boolean {
    const radius = 10 / this.scaleFactor();
    if (paint.tool === PaintTool.Shape && paint.shapeEditing) {
      const hit = shapeTool.edit.hit(ev.x, ev.y);
      if (hit >= 0) {
        this.dragMode = 5;
        shapeTool.edit.beginDrag(hit, ev.x, ev.y);
        return true;
      }
    }
    if (paint.selectionActive && !paint.selDrafting) {
      // 旋转手柄优先（覆盖层圆钮在选框外，先于缩放句柄命中）
      const rp = this.selectionRotateHandlePoint();
      if (Math.hypot(ev.x - rp[0], ev.y - rp[1]) <= Math.max(radius, 14 / this.scaleFactor())) {
        this.dragMode = 3;
        const cx = paint.selX + paint.selW / 2;
        const cy = paint.selY + paint.selH / 2;
        this.rotStartAngle = this.pointAngle(ev.x, ev.y, cx, cy);
        this.rotBaseAngle = 0;
        // 旋转内容：先抬起像素（失败则只旋转选框角度不可行 → 退化为不动）
        this.selResizeFloating = SelectionFloat.begin();
        SelectionFloat.transforming = this.selResizeFloating;
        return true;
      }
      const si = this.nearestHandle(ev, this.selectionHandlePoints(), radius);
      if (si >= 0) {
        this.dragMode = 1;
        this.resizeHandle = si;
        this.resizeStartX = ev.x;
        this.resizeStartY = ev.y;
        this.resizeBaseX = paint.selX;
        this.resizeBaseY = paint.selY;
        this.resizeBaseW = paint.selW;
        this.resizeBaseH = paint.selH;
        this.resizeBaseSel = paint.selRaster ? SelectionSnapshot.capture() : null;
        // 缩放内容：先抬起像素（失败退化为只缩选框框）
        this.selResizeFloating = SelectionFloat.begin();
        SelectionFloat.transforming = this.selResizeFloating;
        return true;
      }
    }
    if (!paint.selectionActive && !paint.textEditing) {
      const ci = this.nearestHandle(ev, this.canvasHandlePoints(), radius);
      if (ci >= 0) {
        this.dragMode = 2;
        this.resizeHandle = ci;
        this.resizeStartX = ev.x;
        this.resizeStartY = ev.y;
        this.resizeBaseW = paint.canvasW;
        this.resizeBaseH = paint.canvasH;
        this.canvasResizeW = paint.canvasW;
        this.canvasResizeH = paint.canvasH;
        this.canvasResizeActive = true;
        return true;
      }
    }
    return false;
  }

  /** 拖动选区句柄：以对角/对边为锚点缩放（抬起成功时连内容一起缩放，失败只缩选框） */
  private applySelectionResize(ev: ToolEvent): void {
    const dx = ev.x - this.resizeStartX;
    const dy = ev.y - this.resizeStartY;
    let x = this.resizeBaseX;
    let y = this.resizeBaseY;
    let w = this.resizeBaseW;
    let h = this.resizeBaseH;
    switch (this.resizeHandle) {
      case 0:
        x = this.resizeBaseX + dx;
        y = this.resizeBaseY + dy;
        w = this.resizeBaseW - dx;
        h = this.resizeBaseH - dy;
        break;
      case 1:
        y = this.resizeBaseY + dy;
        h = this.resizeBaseH - dy;
        break;
      case 2:
        y = this.resizeBaseY + dy;
        w = this.resizeBaseW + dx;
        h = this.resizeBaseH - dy;
        break;
      case 3:
        x = this.resizeBaseX + dx;
        w = this.resizeBaseW - dx;
        break;
      case 4:
        w = this.resizeBaseW + dx;
        break;
      case 5:
        x = this.resizeBaseX + dx;
        w = this.resizeBaseW - dx;
        h = this.resizeBaseH + dy;
        break;
      case 6:
        h = this.resizeBaseH + dy;
        break;
      case 7:
        w = this.resizeBaseW + dx;
        h = this.resizeBaseH + dy;
        break;
      default:
        break;
    }
    let x0 = Math.min(x, x + w);
    let x1 = Math.max(x, x + w);
    let y0 = Math.min(y, y + h);
    let y1 = Math.max(y, y + h);
    x0 = Math.max(0, Math.min(paint.canvasW - 2, x0));
    y0 = Math.max(0, Math.min(paint.canvasH - 2, y0));
    x1 = Math.max(x0 + 2, Math.min(paint.canvasW, x1));
    y1 = Math.max(y0 + 2, Math.min(paint.canvasH, y1));
    if (this.resizeBaseSel !== null && this.resizeBaseSel.raster) {
      const scaled = this.resizeBaseSel.scaledTo(x0, y0, x1 - x0, y1 - y0);
      if (scaled.w > 0 && scaled.h > 0) {
        paint.setRasterSelection(scaled.x, scaled.y, scaled.w, scaled.h, scaled.rowOffsets, scaled.runs);
      }
    } else {
      paint.setSelectionRect(x0, y0, x1 - x0, y1 - y0);
    }
    if (this.selResizeFloating) {
      // 内容跟随选框缩放（目标矩形 = 新选框）
      SelectionFloat.scaleTo(paint.selW, paint.selH);
      Preview.render();
    }
  }

  /** 拖动旋转手柄：按指针围绕选区中心的角度增量旋转内容（选框/句柄保持轴对齐不变） */
  private applySelectionRotate(ev: ToolEvent): void {
    if (!this.selResizeFloating) {
      return;
    }
    const cx = paint.selX + paint.selW / 2;
    const cy = paint.selY + paint.selH / 2;
    const now = this.pointAngle(ev.x, ev.y, cx, cy);
    let delta = now - this.rotStartAngle;
    // 归一到 (-π, π]
    while (delta > Math.PI) {
      delta -= 2 * Math.PI;
    }
    while (delta < -Math.PI) {
      delta += 2 * Math.PI;
    }
    SelectionFloat.rotateTo(this.rotBaseAngle + delta);
    Preview.render();
  }

  /** 拖动画布句柄：更新预览尺寸，固定对边或对角。 */
  private updateCanvasResize(ev: ToolEvent): void {
    const dx = ev.x - this.resizeStartX;
    const dy = ev.y - this.resizeStartY;
    let w = this.resizeBaseW;
    let h = this.resizeBaseH;
    switch (this.resizeHandle) {
      case 0:
        w = this.resizeBaseW - dx;
        h = this.resizeBaseH - dy;
        break;
      case 1:
        h = this.resizeBaseH - dy;
        break;
      case 2:
        w = this.resizeBaseW + dx;
        h = this.resizeBaseH - dy;
        break;
      case 3:
        w = this.resizeBaseW - dx;
        break;
      case 4:
        w = this.resizeBaseW + dx;
        break;
      case 5:
        w = this.resizeBaseW - dx;
        h = this.resizeBaseH + dy;
        break;
      case 6:
        h = this.resizeBaseH + dy;
        break;
      case 7:
        w = this.resizeBaseW + dx;
        h = this.resizeBaseH + dy;
        break;
      default:
        break;
    }
    this.canvasResizeW = Math.max(10, Math.min(10000, Math.round(w)));
    this.canvasResizeH = Math.max(10, Math.min(10000, Math.round(h)));
  }

  /** 松手应用画布尺寸（进入历史：可撤销/重做） */
  private commitCanvasResize(): void {
    // 左/上侧句柄改变的是画布原点：新画布中旧内容必须向右/下平移，
    // 否则提交后历史重放会把内容重新贴回左上角，看起来像始终从左上角裁剪。
    const shiftX = (this.resizeHandle === 0 || this.resizeHandle === 3 || this.resizeHandle === 5)
      ? this.canvasResizeW - paint.canvasW : 0;
    const shiftY = (this.resizeHandle === 0 || this.resizeHandle === 1 || this.resizeHandle === 2)
      ? this.canvasResizeH - paint.canvasH : 0;
    this.canvasResizeActive = false;
    this.dragMode = 0;
    this.resizeHandle = -1;
    CanvasResizeCommand.resize(this.canvasResizeW, this.canvasResizeH, shiftX, shiftY);
  }

  /** 松手提交选区内容变换（缩放/旋转；抬起失败则只是改了选框，无历史） */
  private commitSelectionTransform(): void {
    this.dragMode = 0;
    this.resizeHandle = -1;
    this.resizeBaseSel = null;
    if (this.selResizeFloating) {
      this.selResizeFloating = false;
      SelectionFloat.commit();
      Preview.clear();
    }
  }

  /** 画布外的选框仍可从工作区抓回；将视口位置转换为有符号文档坐标。 */
  private viewportPoint(x: number, y: number): ToolEvent {
    // 首次布局时缓存的居中滚动值可能尚未归零；未溢出的轴只按实际视口居中。
    const offset = this.scroller.currentOffset();
    const spareW = paint.viewportW - this.contentW();
    const spareH = paint.viewportH - this.contentH();
    const left = DECOR_PAD + (spareW >= 0 ? spareW / 2 : -offset.xOffset);
    const top = DECOR_PAD + (spareH >= 0 ? spareH / 2 : -offset.yOffset);
    return this.logical(x - left, y - top);
  }

  private outsideCanvas(ev: ToolEvent): boolean {
    return ev.x < 0 || ev.y < 0 || ev.x >= paint.canvasW || ev.y >= paint.canvasH;
  }

  private applyBlurClear(): void {
    BlurClearSession.apply().then((ok: boolean) => {
      if (ok) {
        Preview.clear();
        MainCanvas.refresh();
      } else {
        try {
          this.getUIContext().getPromptAction().showToast({ message: '请先涂抹清除区域。', duration: 2000 });
        } catch (e) { }
      }
    }).catch(() => { });
  }

  private cancelBlurClear(): void {
    BlurClearSession.cancel();
    paint.blurClearMode = false;
    paint.blurClearSubtract = false;
    Preview.clear();
    MainCanvas.refresh();
  }

  /** 画布控制柄在 Scroll 视口内的位置（vp，画布完整显示时才有效；柄在画布外侧） */
  private scrollCanvasHandlePoints(): number[][] {
    const cw = paint.canvasW * paint.zoom / 100;
    const ch = paint.canvasH * paint.zoom / 100;
    if (cw > paint.viewportW || ch > paint.viewportH) {
      return [];
    }
    const left = (paint.viewportW - cw) / 2;
    const top = (paint.viewportH - ch) / 2;
    const x0 = left - 3.5;
    const x1 = left + cw / 2;
    const x2 = left + cw + 3.5;
    const y0 = top - 3.5;
    const y1 = top + ch / 2;
    const y2 = top + ch + 3.5;
    return [[x0, y0], [x1, y0], [x2, y0], [x0, y1], [x2, y1], [x0, y2], [x1, y2], [x2, y2]];
  }

  /** Scroll 层触摸：画布控制柄完整显示在画布外侧，父 Stack 命中不到，改在 Scroll 层接管 */
  private tryBeginCanvasHandleTouch(sx: number, sy: number): boolean {
    if (paint.selectionActive || paint.textEditing) {
      return false;
    }
    const pts = this.scrollCanvasHandlePoints();
    if (pts.length === 0) {
      return false;
    }
    const idx = this.nearestHandle(new ToolEvent(sx, sy), pts, 10);
    if (idx < 0) {
      return false;
    }
    const cw = paint.canvasW * paint.zoom / 100;
    const ch = paint.canvasH * paint.zoom / 100;
    const left = (paint.viewportW - cw) / 2;
    const top = (paint.viewportH - ch) / 2;
    this.dragMode = 2;
    this.resizeHandle = idx;
    this.resizeStartX = (sx - left) / this.scaleFactor();
    this.resizeStartY = (sy - top) / this.scaleFactor();
    this.resizeBaseW = paint.canvasW;
    this.resizeBaseH = paint.canvasH;
    this.canvasResizeW = paint.canvasW;
    this.canvasResizeH = paint.canvasH;
    this.canvasResizeActive = true;
    return true;
  }

  private updateCanvasResizeFromScroll(sx: number, sy: number): void {
    const cw = paint.canvasW * paint.zoom / 100;
    const ch = paint.canvasH * paint.zoom / 100;
    const left = (paint.viewportW - cw) / 2;
    const top = (paint.viewportH - ch) / 2;
    this.updateCanvasResize(new ToolEvent((sx - left) / this.scaleFactor(), (sy - top) / this.scaleFactor()));
  }

  /** 画布缩放预览左上角（画布坐标 vp）：左/上柄拖动时锚定右/下边，避免其他边跟着动 */
  private previewOffsetX(): number {
    const h = this.resizeHandle;
    if (h === 0 || h === 3 || h === 5) {
      return (paint.canvasW - this.canvasResizeW) * paint.zoom / 100;
    }
    return 0;
  }

  private previewOffsetY(): number {
    const h = this.resizeHandle;
    if (h === 0 || h === 1 || h === 2) {
      return (paint.canvasH - this.canvasResizeH) * paint.zoom / 100;
    }
    return 0;
  }

  build() {
    Stack({ alignContent: Alignment.Start }) {
      // 画布 + 自定义滚动条：滚动条占 12vp，不遮挡画布内容
      Column() {
        // 横向标尺条（查看菜单「标尺」；全屏查看模式隐藏）
        if (paint.showRuler && !paint.fullscreen) {
          Row() {
            RulerCorner()
            HRuler({
              weight: 1,
              originX: this.canvasOriginX(),
              zoomFactor: paint.zoom / 100,
              stripLen: this.hRulerLen()
            })
          }
          .width('100%')
          .height(RULER_SIZE)
        }
        Row() {
          // 纵向标尺条（与横向标尺同时启停；事件穿透）
          if (paint.showRuler && !paint.fullscreen) {
            VRuler({
              originY: this.canvasOriginY(),
              zoomFactor: paint.zoom / 100,
              stripLen: this.vRulerLen()
            })
          }
          // 画布滚动区
          Scroll(this.scroller) {
        // 选区装饰余量（原版行为）：Scroll 内容层四周常驻 36vp——画布顶缘贴视口顶时
        // 旋转手柄/上侧句柄/画布控制柄仍完整可见可拖（旋转钮在选框上缘外 28vp）。
        // Stack 内 position 负坐标不参与布局尺寸，故余量必须由 Scroll 内容层的 padding 提供。
        Stack() {
        Stack() {
          // 主画布（已提交命令的像素）
          Stack() {
            // 透明背景棋盘格：原版 Checker.png 16×16 平铺。
            // **尺寸固定 16vp，不随缩放变化**——原版的棋盘格是视图装饰，不是文档像素，
            // 放大画布时格子保持同样大小（旧实现乘了 zoom，放大后格子跟着变大，与原版不符）。
            Column()
              .width(this.themeRefresh ? '100%' : paint.canvasW * paint.zoom / 100)
              .height(this.themeRefresh ? '100%' : paint.canvasH * paint.zoom / 100)
              .backgroundImage($r('app.media.paint_checker'), ImageRepeat.XY)
              .backgroundImageSize({
                width: 16,
                height: 16
              })
              // 用透明度（不用可见性）切换：保留布局，避免影响画布居中与手柄定位
              .opacity(layers.backgroundVisible ? 0 : 1)
              .hitTestBehavior(HitTestMode.None)
            Canvas(this.ctx)
              // 显式宽高优先于百分比：只在主题切换时临时置 auto，让 onAreaChange 重投（含棋盘格）
              .width(this.themeRefresh ? '100%' : paint.canvasW * paint.zoom / 100)
              .height(this.themeRefresh ? '100%' : paint.canvasH * paint.zoom / 100)
              .backgroundColor(Color.Transparent)
              .onAreaChange(() => {
              // 画布组件尺寸变化（缩放/文档尺寸）：文档位图未重建（纯缩放）则只重投屏幕；
              // 文档尺寸变化时 ensure 重建空位图 → 全量重放命令栈
              if (DocumentBitmap.ensure()) {
                this.replayAll();
              } else {
                MainCanvas.refresh();
                Preview.render();
              }
                this.recenterAfterResize();
              })
          }
          .width(paint.canvasW * paint.zoom / 100)
          .height(paint.canvasH * paint.zoom / 100)
          .alignContent(Alignment.TopStart)
          // 预览层（活跃笔画：自由绘制/形状拖拽；透明）
          Canvas(this.previewCtx)
            .width(this.themeRefresh ? '100%' : paint.canvasW * paint.zoom / 100)
            .height(this.themeRefresh ? '100%' : paint.canvasH * paint.zoom / 100)
            .hitTestBehavior(HitTestMode.Transparent)
          // 选区覆盖层（虚线选框 + 句柄 + 旋转手柄；声明式绘制，事件穿透；
          // 内容变换中（缩放/旋转浮动）只保留选框，不显示句柄——框即目标矩形）
          SelectionOverlay({
            active: paint.selectionActive,
            drafting: paint.selDrafting || paint.selMoving || SelectionFloat.transforming,
            selX: paint.selX,
            selY: paint.selY,
            selW: paint.selW,
            selH: paint.selH,
            selPath: paint.selPath,
            selRaster: paint.selRaster,
            rowOffsets: paint.selRowOffsets,
            runs: paint.selRuns,
            maskVersion: paint.selMaskVersion,
            canvasW: paint.canvasW,
            canvasH: paint.canvasH,
            zoomRatio: this.scaleFactor()
          })
          // 画布缩放预览（拖动中显示虚线目标范围，松手才应用尺寸）
          if (this.canvasResizeActive) {
            Column()
              .width(this.canvasResizeW * paint.zoom / 100)
              .height(this.canvasResizeH * paint.zoom / 100)
              .border({ width: 1, color: ACCENT, style: BorderStyle.Dashed })
              .position({ x: this.previewOffsetX(), y: this.previewOffsetY() })
              .hitTestBehavior(HitTestMode.None)
          }
          // 画布缩放手柄（7×7 白底黑边，完整显示在画布外侧、不压画面；有选区或全屏查看模式时隐藏）
          // 注意：不能用带参 @Builder 连续调用（会叠成一个），这里全部显式节点。
          if (!paint.selectionActive && !paint.textEditing && !paint.textDrafting
            && !paint.shapeEditing && !paint.fullscreen) {
            // 左上 / 上中 / 右上（柄内边缘贴画布边）
            Column().width(7).height(7).backgroundColor(Color.White).border({ width: 1, color: Color.Black })
              .position({ x: -7, y: -7 })
            Column().width(7).height(7).backgroundColor(Color.White).border({ width: 1, color: Color.Black })
              .position({ x: paint.canvasW * paint.zoom / 200 - 3.5, y: -7 })
            Column().width(7).height(7).backgroundColor(Color.White).border({ width: 1, color: Color.Black })
              .position({ x: paint.canvasW * paint.zoom / 100, y: -7 })
            // 左中 / 右中
            Column().width(7).height(7).backgroundColor(Color.White).border({ width: 1, color: Color.Black })
              .position({ x: -7, y: paint.canvasH * paint.zoom / 200 - 3.5 })
            Column().width(7).height(7).backgroundColor(Color.White).border({ width: 1, color: Color.Black })
              .position({ x: paint.canvasW * paint.zoom / 100, y: paint.canvasH * paint.zoom / 200 - 3.5 })
            // 左下 / 下中 / 右下
            Column().width(7).height(7).backgroundColor(Color.White).border({ width: 1, color: Color.Black })
              .position({ x: -7, y: paint.canvasH * paint.zoom / 100 })
            Column().width(7).height(7).backgroundColor(Color.White).border({ width: 1, color: Color.Black })
              .position({ x: paint.canvasW * paint.zoom / 200 - 3.5, y: paint.canvasH * paint.zoom / 100 })
            Column().width(7).height(7).backgroundColor(Color.White).border({ width: 1, color: Color.Black })
              .position({ x: paint.canvasW * paint.zoom / 100, y: paint.canvasH * paint.zoom / 100 })
          }
          // 形状绘制完成后先保留矢量预览，显示与选区一致的可调框。
          if (paint.shapeEditing && paint.tool === PaintTool.Shape) {
            TextFrameOverlay({
              frameX: paint.shapeEditX,
              frameY: paint.shapeEditY,
              frameW: paint.shapeEditW,
              frameH: paint.shapeEditH,
              frameAngle: paint.shapeEditAngle,
              zoomRatio: this.scaleFactor()
            })
          }
          // 文字编辑框（原版：虚线边框 + 闪烁光标；格式实时跟随文本格式条）
          // 文字本体由预览层渲染（与提交渲染器同一路径，两态逐像素一致）；
          // TextArea 仅承载输入与光标：文字透明、背景透明、px2fp 强制像素字号（免受系统字体缩放影响）。
          if (paint.textEditing && paint.tool === PaintTool.Text) {
            // 透明输入层置顶，避免选框节点截获光标定位和输入焦点。
            TextFrameOverlay({
              frameX: paint.textX,
              frameY: paint.textY,
              frameW: paint.textBoxW,
              frameH: paint.textBoxH,
              frameAngle: paint.textRotation,
              zoomRatio: this.scaleFactor()
            })
            TextArea({ text: paint.textStr, placeholder: '' })
              .id('paintTextArea')
              .width(paint.textBoxW * this.scaleFactor())
              .height(paint.textBoxH * this.scaleFactor())
              .wordBreak(WordBreak.BREAK_ALL)
              .fontSize(this.safePx2fp(
                paint.fontSize * this.scaleFactor() * DocumentBitmap.density))
              // 画布文字在文档位图里按 1:1 文档像素排布，投屏时再乘屏幕密度；
              // TextArea 的 lineHeight 是 fp（物理像素），漏乘 density 会让光标行距只有文字的一半。
              .lineHeight(this.safePx2fp(
                paint.fontSize * this.scaleFactor() * 1.25 * DocumentBitmap.density))
              .fontFamily(paint.fontFamily)
              .fontWeight(paint.bold ? 700 : 400)
              .fontStyle(paint.italic ? FontStyle.Italic : FontStyle.Normal)
              .fontColor(Color.Transparent)
              .textAlign(paint.textAlign === 'center' ? TextAlign.Center : paint.textAlign === 'right' ? TextAlign.End : TextAlign.Start)
              .caretColor(ACCENT)
              .backgroundColor(Color.Transparent)
              .borderRadius(0)
              .border({ width: 0 })
              .padding(0)
              .position({ x: paint.textX * this.scaleFactor(), y: paint.textY * this.scaleFactor() })
              .rotate({ angle: paint.textRotation })
              .onAppear(() => {
                // 新建文字区后直接聚焦输入层，避免还要再点一次才能输入。
                setTimeout(() => {
                  if (paint.textEditing) {
                    this.getUIContext().getFocusController().requestFocus('paintTextArea');
                  }
                }, 80);
              })
              .onChange((v: string) => {
                paint.textStr = v;
                refreshTextPreview();
              })
          }
          // 拖拽创建文字区：只显示选区样式边框，松手后切换为文字编辑框。
          if (paint.textDrafting && paint.tool === PaintTool.Text && !paint.textEditing
            && paint.textBoxW > 0 && paint.textBoxH > 0) {
            TextFrameOverlay({
              frameX: paint.textX,
              frameY: paint.textY,
              frameW: paint.textBoxW,
              frameH: paint.textBoxH,
              frameAngle: paint.textRotation,
              zoomRatio: this.scaleFactor(),
              drafting: true
            })
          }
        }
        .align(Alignment.Center)
        .width(paint.canvasW * paint.zoom / 100)
        .height(paint.canvasH * paint.zoom / 100)
        .shadow({ radius: 7, color: $r('app.color.paint_canvas_shadow'), offsetY: 1 })
        .border({ width: 1, color: $r('app.color.paint_canvas_border') })
        .onAppear(() => this.replayAll())
        .onAreaChange(() => {
          this.recenterAfterResize();
        })
        .onClick((e: ClickEvent) => {
          if (paint.blurClearMode) { return; }
          const right = this.lastRight;
          // 右键已在 onMouse 按下时处理过：若 onClick 也因右键触发则跳过，避免重复落笔
          if (right && this.suppressClick) {
            this.suppressClick = false;
            return;
          }
          this.suppressClick = false;
          this.tapAt(this.logical(e.x, e.y, right));
        })
        // 鼠标按键：左键 = 活动颜色，右键 = 另一个颜色
        // 右键按下/拖动/抬起全部由 onMouse 驱动（不依赖 PanGesture 对鼠标右键的响应）
        .onHover((isHover: boolean) => {
          // 兜底：右键拖拽中指针移出画布后收不到 Release，按抬起处理，避免笔迹卡在预览态
          if (!isHover) {
            if (this.rightDrawing) {
              this.rightDrawing = false;
              this.mouseRight = false;
              ToolRegistry.current().onUp(new ToolEvent(this.lastDocX, this.lastDocY, true));
            }
            // 鼠标离开画布：状态栏位置显示清空
            paint.clearPointerPos();
          }
        })
        .onMouse((e: MouseEvent) => {
          // 状态栏「鼠标位置」：画布逻辑像素坐标（随缩放折算）
          const pos = this.logical(e.x, e.y);
          paint.setPointerPos(pos.x, pos.y);
          if (e.action === MouseAction.Press) {
            const right = e.button === MouseButton.Right;
            this.mouseRight = right;
            this.lastRight = right;
            this.suppressClick = right;
            if (!right) {
              this.rightDrawing = false;
              return;
            }
            const ev = this.logical(e.x, e.y, true);
            if (this.insideEditBox(ev.x, ev.y)) {
              return;
            }
            this.beginRight(ev);
          } else if (e.action === MouseAction.Move) {
            if (!this.rightDrawing) {
              return;
            }
            const ev = this.logical(e.x, e.y, true);
            if (!this.rightMoved
              && Math.abs(ev.x - this.rightDownX) + Math.abs(ev.y - this.rightDownY) > 0.5) {
              this.rightMoved = true;
            }
            if (this.rightMoved) {
              ToolRegistry.current().onMove(ev);
            }
          } else if (e.action === MouseAction.Release) {
            if (!this.rightDrawing) {
              return;
            }
            this.rightDrawing = false;
            this.mouseRight = false;
            // 单击类工具的按下即完成，onUp 为空实现；绘制类在此提交（含零位移的点）
            ToolRegistry.current().onUp(this.logical(e.x, e.y, true));
          }
        })
        // 画布内拖拽交给绘图工具，外侧控制柄由视口 onTouch 处理。
        .priorityGesture(
          PanGesture({ fingers: 1, direction: PanDirection.All, distance: 1 })
            .onActionStart((e: GestureEvent) => {
              if (!this.allowTool()) { this.dragMode = -1; return; }
              if (this.rightDrawing) {
                return;
              }
              // 多指介入时 ArkUI 可能回调不含有效触点的手势事件。
              // 只在存在首指时启动画布操作，避免读取 undefined.localX。
              const finger = e.fingerList[0];
              if (finger === undefined) {
                return;
              }
              const ev = this.logical(finger.localX, finger.localY, this.mouseRight);
              this.lastDocX = ev.x;
              this.lastDocY = ev.y;
              if (paint.blurClearMode) {
                BlurClearSession.begin(ev.x, ev.y);
                Preview.render();
                return;
              }
              // Pan 开始时触点已有位移，按最初按下位置判断是否抓住文字框。
              if (paint.textEditing && paint.tool === PaintTool.Text &&
                this.textDrag.begin(this.logical(finger.localX - e.offsetX, finger.localY - e.offsetY))) {
                this.dragMode = 4;
                this.textDrag.update(ev);
                return;
              }
              // 句柄优先：选区缩放 / 画布缩放（不进入工具手势）
              if (this.beginHandleDrag(ev)) {
                return;
              }
              this.dragMode = 0;
              // 换成非选择工具后再落笔：先把浮动的选区内容放下
              if (paint.tool !== PaintTool.Select) {
                SelectionFloat.commitIfActive();
              }
              ToolRegistry.current().onDown(ev);
            })
            .onActionUpdate((e: GestureEvent) => {
              if (this.dragMode === -1) { return; }
              if (this.rightDrawing) {
                return;
              }
              // 双指缩放会让单指 PanGesture 收到空 fingerList 的更新事件；忽略该帧，
              // 后续 cancel/end 仍按现有逻辑收口当前笔画或变换。
              const finger = e.fingerList[0];
              if (finger === undefined) {
                return;
              }
              const ev = this.logical(finger.localX, finger.localY, this.mouseRight);
              this.lastDocX = ev.x;
              this.lastDocY = ev.y;
              if (paint.blurClearMode) {
                BlurClearSession.move(ev.x, ev.y);
                Preview.render();
                return;
              }
              if (this.dragMode === 1) {
                this.applySelectionResize(ev);
                return;
              }
              if (this.dragMode === 4) {
                this.textDrag.update(ev);
                return;
              }
              if (this.dragMode === 5) {
                shapeTool.edit.updateDrag(ev.x, ev.y);
                return;
              }
              if (this.dragMode === 2) {
                this.updateCanvasResize(ev);
                return;
              }
              if (this.dragMode === 3) {
                this.applySelectionRotate(ev);
                return;
              }
              ToolRegistry.current().onMove(ev);
            })
            .onActionEnd(() => {
              if (this.dragMode === -1) { this.dragMode = 0; return; }
              if (this.rightDrawing) {
                return;
              }
              if (paint.blurClearMode) {
                BlurClearSession.end();
                Preview.render();
                this.dragMode = 0;
                return;
              }
              if (this.dragMode === 1) {
                this.commitSelectionTransform();
                return;
              }
              if (this.dragMode === 4) {
                this.dragMode = 0;
                this.resizeHandle = -1;
                return;
              }
              if (this.dragMode === 5) {
                shapeTool.edit.endDrag();
                this.dragMode = 0;
                return;
              }
              if (this.dragMode === 2) {
                this.commitCanvasResize();
                return;
              }
              if (this.dragMode === 3) {
                this.commitSelectionTransform();
                return;
              }
              this.dragMode = 0;
              // 抬手事件不带坐标：用缓存的手势末点（自由选区收口、形状提交都要真实终点）
              ToolRegistry.current().onUp(new ToolEvent(this.lastDocX, this.lastDocY, this.mouseRight));
            })
            .onActionCancel(() => {
              if (this.dragMode === -1) { this.dragMode = 0; return; }
              if (paint.blurClearMode) {
                BlurClearSession.end();
                Preview.render();
                this.dragMode = 0;
                return;
              }
              if (this.dragMode === 2) {
                this.commitCanvasResize();
              } else if (this.dragMode === 1 || this.dragMode === 3) {
                // 取消变换：放弃浮动像素（画布未变）
                if (this.selResizeFloating) {
                  SelectionFloat.cancelTransform();
                  Preview.clear();
                }
                this.selResizeFloating = false;
              } else if (this.dragMode === 5) {
                shapeTool.edit.cancelDrag();
              }
              this.dragMode = 0;
              this.resizeHandle = -1;
              // 手势被取消也要让工具收口（自由选区按已采样顶点成型，避免卡在描边态）
              ToolRegistry.current().onUp(new ToolEvent(this.lastDocX, this.lastDocY, this.mouseRight));
            })
        )
        }
        .align(Alignment.Center)
        // 四周常驻装饰余量（DECOR_PAD）：旋转钮/上侧句柄/画布控制柄永远完整可见（对齐原版画布外圈留白）；
        // contentW/H 与 hasHBar/hasVBar 均含此余量，滚动到边时四周留白对称可见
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
      // 画布控制柄完整显示在画布外侧（父 Stack 命中不到），在 Scroll 层用原始触摸事件接管拖动
      .onTouch((e: TouchEvent) => {
        if (this.outsideSelectionDrag && (e.type === TouchType.Up || e.type === TouchType.Cancel)) {
          this.outsideSelectionDrag = false;
          ToolRegistry.handlerOf(PaintTool.Select).onUp(new ToolEvent(this.lastDocX, this.lastDocY));
          return;
        }
        if (e.touches.length === 0) {
          return;
        }
        const t = e.touches[0];
        if (e.type === TouchType.Down) {
          if (paint.shapeEditing) {
            const outsideEv = this.viewportPoint(t.x, t.y);
            if (this.outsideCanvas(outsideEv)) {
              shapeTool.edit.commit();
              return;
            }
          }
          if (SelectionFloat.active && paint.tool === PaintTool.Select && !paint.selMoving) {
            const ev = this.viewportPoint(t.x, t.y);
            if (this.outsideCanvas(ev) && SelectionMask.contains(ev.x, ev.y)) {
              this.outsideSelectionDrag = true;
              this.lastDocX = ev.x;
              this.lastDocY = ev.y;
              ToolRegistry.current().onDown(ev);
              return;
            }
          }
          this.tryBeginCanvasHandleTouch(t.x, t.y);
        } else if (e.type === TouchType.Move) {
          if (this.outsideSelectionDrag) {
            const ev = this.viewportPoint(t.x, t.y);
            this.lastDocX = ev.x;
            this.lastDocY = ev.y;
            ToolRegistry.handlerOf(PaintTool.Select).onMove(ev);
            return;
          }
          if (this.dragMode === 2) {
            this.updateCanvasResizeFromScroll(t.x, t.y);
          }
        } else if (e.type === TouchType.Up || e.type === TouchType.Cancel) {
          if (this.dragMode === 2) {
            this.commitCanvasResize();
          }
        }
      })
      // 点工作区空白处放下选区；越界选框自身仍能被抓回。
      .onClick((e: ClickEvent) => {
        if (!paint.selectionActive && !SelectionFloat.active) {
          return;
        }
        const ev = this.viewportPoint(e.x, e.y);
        if (!this.outsideCanvas(ev) || (SelectionFloat.active && SelectionMask.contains(ev.x, ev.y))) {
          return;
        }
        deselect();
      })
      .onAreaChange((_oldValue: Area, newValue: Area) => {
        // 视口尺寸上报（查看菜单"适应窗口"缩放用）
        paint.viewportW = Number(newValue.width);
        paint.viewportH = Number(newValue.height);
        // 适应窗口激活时，视口变化（窗口缩放/状态栏切换等）保持画布完整可见
        if (paint.fitView) {
          paint.zoomFit();
        }
        this.syncOffset();
      })

      // 纵向滚动条：内容超出时紧贴滚动区右侧常驻显示（全屏查看模式隐藏）
      if (this.hasVBar() && !paint.fullscreen) {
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
    if (this.hasHBar() && !paint.fullscreen) {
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

      // 左侧浮动滑条（原版：铅笔/画笔/橡皮=大小+不透明度；油漆桶=填充宽容度；其余工具无滑条；
      // 全屏查看模式隐藏——纯展示不响应画笔）
      if (!paint.fullscreen
        && (paint.tool === PaintTool.Pencil || paint.tool === PaintTool.Brush
        || paint.tool === PaintTool.Eraser || paint.tool === PaintTool.Fill)) {
        // 原版 SlidersContainer：两卡间距 8vp，卡宽 40vp；橡皮时尺寸卡底部带生成式清除按钮，两卡保持等高。
        Row({ space: 8 }) {
        // 大小滑条（铅笔/画笔/橡皮）
        if (paint.tool === PaintTool.Pencil || paint.tool === PaintTool.Brush || paint.tool === PaintTool.Eraser) {
          Column() {
            Image($r('app.media.paint_size_button_icon'))
              .width(16)
              .height(16)
              .draggable(false)
              .margin({ bottom: 8 })
              .opacity(0.75)
            VSlider({
              getValue: (): number => paint.sizeOfTool(paint.tool),
              setValue: (v: number): void => {
                paint.setSizeOfTool(paint.tool, Math.round(v));
              },
              len: paint.tool === PaintTool.Eraser ? this.sliderLen() - 34 : this.sliderLen()
            })
            Blank()
            if (paint.tool === PaintTool.Eraser) {
              // 原版 magicEraserButton 位于大小卡内部、滑轨下方（28×28，无底色）。
              Button() {
                Image($r('app.media.paint_generative_erase')).width(16).height(16)
              }
              .width(28)
              .height(28)
              .margin({ top: 6 })
              .type(ButtonType.Normal)
              .backgroundColor(paint.blurClearMode ? $r('app.color.fluent_subtle_fill_secondary') : Color.Transparent)
              .border({ width: 1, color: paint.blurClearMode ? ACCENT : Color.Transparent })
              .clip(true)
              .borderRadius($r('app.float.paint_radius_control'))
              .stateEffect(true)
              .accessibilityText('生成式清除')
              .onClick(() => {
                  if (paint.blurClearMode) {
                    this.cancelBlurClear();
                  } else {
                    enterBlurClear();
                  }
              })
            }
          }
          .padding({ top: 12, bottom: 14 })
          .backgroundColor($r('app.color.paint_slider_card_bg'))
          .backgroundBlurStyle(BlurStyle.Thick)
          .borderRadius($r('app.float.paint_radius_slider_card'))
          .shadow({ radius: 6, color: $r('app.color.paint_slider_card_shadow'), offsetY: 1 })
        }
        // 不透明度滑条（铅笔/画笔/橡皮——三者各自独立）
        if ((paint.tool === PaintTool.Pencil || paint.tool === PaintTool.Brush || paint.tool === PaintTool.Eraser)
          && !(paint.tool === PaintTool.Eraser && paint.blurClearMode)) {
          Column() {
            Image($r('app.media.paint_opacity_icon'))
              .width(16)
              .height(16)
              .draggable(false)
              .margin({ bottom: 8 })
              .opacity(0.75)
            VSlider({
              getValue: (): number => paint.opacityOfTool(paint.tool),
              setValue: (v: number): void => {
                paint.setOpacityOfTool(paint.tool, Math.round(v));
              },
              len: this.sliderLen()
            })
          }
          .padding({ top: 12, bottom: 14 })
          .backgroundColor($r('app.color.paint_slider_card_bg'))
          .backgroundBlurStyle(BlurStyle.Thick)
          .borderRadius($r('app.float.paint_radius_slider_card'))
          .shadow({ radius: 6, color: $r('app.color.paint_slider_card_shadow'), offsetY: 1 })
        }
        // 填充宽容度滑条（仅油漆桶；越大忽略越多颜色差异）
        if (paint.tool === PaintTool.Fill) {
          Column() {
            Image($r('app.media.paint_fill_tool'))
              .width(16)
              .height(16)
              .draggable(false)
              .margin({ bottom: 8 })
              .opacity(0.75)
            VSlider({
              getValue: (): number => paint.fillTolerance,
              setValue: (v: number): void => {
                paint.fillTolerance = Math.round(v);
              },
              len: this.sliderLen()
            })
          }
          .padding({ top: 12, bottom: 14 })
          .backgroundColor($r('app.color.paint_slider_card_bg'))
          .backgroundBlurStyle(BlurStyle.Thick)
          .borderRadius($r('app.float.paint_radius_slider_card'))
          .shadow({ radius: 6, color: $r('app.color.paint_slider_card_shadow'), offsetY: 1 })
        }
      }
      .height('100%')
      .alignItems(VerticalAlign.Center)
      .padding({ left: 12 })
        // 避免空白部分遮挡绘图区
      .hitTestBehavior(HitTestMode.Transparent)
      }
      // 外层 Stack 是 Start 对齐。
      if (paint.blurClearMode && this.areaW > 0) {
        Flex({direction:FlexDirection.Column}){
          Flex(){
            Blank()
              .hitTestBehavior(HitTestMode.Transparent)
            Flex({
              direction:FlexDirection.Row,
              alignItems:ItemAlign.Center
            }) {
              Row({ space: 0 }) {
                PaintButton({
                  icon:true,
                  iconImg:$r('app.media.Paint_Fluent_Icons_Regular_Add_To'),
                  TabStyle: true,
                  TabActive: !paint.blurClearSubtract,
                  TransparentMode:paint.blurClearSubtract,
                  weight: 1,
                  onTap: () => {
                    paint.blurClearSubtract = false;
                    Preview.render();
                  }
                })
                PaintButton({
                  icon:true,
                  iconImg:$r('app.media.Paint_Fluent_Icons_Regular_Remove_From'),
                  TabStyle: true,
                  TabActive: paint.blurClearSubtract,
                  TransparentMode:!paint.blurClearSubtract,
                  weight: 1,
                  onTap: () => {
                    paint.blurClearSubtract = true;
                    Preview.render();
                  }
                })
              }
              .width(100)
              .borderRadius(4)
              .borderWidth(1)
              .borderColor($r('app.color.fluent_control_stroke_secondary'))
              .backgroundColor($r('app.color.fluent_control_alt_fill_secondary'))
              Text(paint.blurClearSubtract ? '减少要清除的区域' : '绘制要擦除的区域').fontSize(16).fontColor($r('app.color.paint_text_main')).margin({ left: 2, right: 8 })
              PaintButton({
                label:'应用',
                primary: true,
                btnWidth:70,
                disabled: !paint.blurClearHasMask,
                onTap: () => {
                  this.applyBlurClear();
                }
              })
            }
            .width('auto')
            .padding({ left: 8, right: 8, top: 8, bottom: 8 })
            .backgroundColor($r('app.color.fluent_solid_bg_tertiary'))
            .borderRadius(10)
            .shadow({ radius: 10, color: $r('app.color.paint_popup_shadow'), offsetY: 3 })
            .zIndex(10)
            Blank()
              .hitTestBehavior(HitTestMode.Transparent)
          }
          .hitTestBehavior(HitTestMode.Transparent)
          Blank()
            .hitTestBehavior(HitTestMode.Transparent)
        }
        .hitTestBehavior(HitTestMode.Transparent)
      }
    }
    .width('100%')
    .height('100%')
    .backgroundColor(Color.Transparent)
  }
}
