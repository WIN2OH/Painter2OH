/**
 * Windows 画图 (MS Paint) 风格鸿蒙应用 —— 全局状态与数据模型
 */
import { CanvasSizeStore, StoreContext } from '../engine/persist/CanvasSizeStore';
import { RibbonStore } from '../engine/persist/RibbonStore';

export enum PaintTool {
  Select = 0,
  Crop,
  Rotate,
  Resize,
  Pencil,
  Fill,
  Text,
  Eraser,
  Picker,
  Magnifier,
  Brush,
  Shape
}

export enum BrushKind {
  Round = 0,
  NaturalPencil,
  Oil,
  Crayon,
  Marker,
  CalligraphyBrush,
  CalligraphyPen,
  Airbrush,
  Watercolor
}

export enum PaintShape {
  Line = 0,
  Curve,
  Oval,
  Rect,
  RRect,
  Polygon,
  Triangle,
  RTriangle,
  Diamond,
  Pentagon,
  Hexagon,
  ArrowR,
  ArrowL,
  ArrowU,
  ArrowD,
  Star4,
  Star5,
  Star6,
  CalloutRRect,
  CalloutOval,
  Cloud,
  Heart,
  Lightning
}

/** 新文档默认画布尺寸（像素） */
export const DEFAULT_CANVAS_W: number = 1152;
export const DEFAULT_CANVAS_H: number = 648;
/** 文字框默认宽（逻辑 px）。 */
export const TEXT_BOX_W: number = 240;

/** 全局应用状态（V2 可观察单例） */
@ObservedV2
export class PaintState {
  @Trace tool: PaintTool = PaintTool.Brush;
  @Trace shape: PaintShape = PaintShape.Line;
  @Trace brushKind: BrushKind = BrushKind.Round;
  /** activeColor: 1 = 颜色1, 2 = 颜色2 */
  @Trace activeColor: number = 1;
  @Trace color1: string = '#000000';
  @Trace color2: string = '#FFFFFF';
  /**
   * 左侧灰色竖滑条：大小 0-100（滑块越靠上值越大）。
   * 画笔 / 铅笔 / 橡皮三者各自独立（brushSize / pencilSize / eraserSize），互不影响。
   */
  @Trace brushSize: number = 38;
  @Trace pencilSize: number = 38;
  @Trace eraserSize: number = 38;
  /** 橡皮工具的区域模糊替代模式（涂抹蒙版后点应用）。 */
  @Trace blurClearMode: boolean = false;
  @Trace blurClearSubtract: boolean = false;
  @Trace blurClearHasMask: boolean = false;
  /** 右侧蓝色竖滑条：不透明度 0-100；画笔 / 铅笔 / 橡皮各自独立，形状/文字仍用 opacity */
  @Trace opacity: number = 100;
  @Trace brushOpacity: number = 100;
  @Trace pencilOpacity: number = 100;
  @Trace eraserOpacity: number = 100;

  /** 工具专属大小：铅笔→pencilSize，橡皮→eraserSize，其余（画笔）→brushSize */
  sizeOfTool(t: PaintTool): number {
    if (t === PaintTool.Pencil) {
      return this.pencilSize;
    }
    if (t === PaintTool.Eraser) {
      return this.eraserSize;
    }
    return this.brushSize;
  }

  setSizeOfTool(t: PaintTool, v: number): void {
    if (t === PaintTool.Pencil) {
      this.pencilSize = v;
    } else if (t === PaintTool.Eraser) {
      this.eraserSize = v;
    } else {
      this.brushSize = v;
    }
  }

  /** 工具专属不透明度：铅笔→pencilOpacity，橡皮→eraserOpacity，其余（画笔）→brushOpacity */
  opacityOfTool(t: PaintTool): number {
    if (t === PaintTool.Pencil) {
      return this.pencilOpacity;
    }
    if (t === PaintTool.Eraser) {
      return this.eraserOpacity;
    }
    return this.brushOpacity;
  }

  setOpacityOfTool(t: PaintTool, v: number): void {
    if (t === PaintTool.Pencil) {
      this.pencilOpacity = v;
    } else if (t === PaintTool.Eraser) {
      this.eraserOpacity = v;
    } else {
      this.brushOpacity = v;
    }
  }
  /** 油漆桶填充宽容度 0-100（越大忽略越多颜色差异；像素差异容忍 = tolerance*10.2/1020 全量程） */
  @Trace fillTolerance: number = 10;
  @Trace zoom: number = 100;
  /** 「适应窗口大小」激活态：点击状态栏该按钮后为 true，任何手动缩放修改都会复位 */
  @Trace fitView: boolean = false;
  @Trace canvasW: number = DEFAULT_CANVAS_W;
  @Trace canvasH: number = DEFAULT_CANVAS_H;
  @Trace maximized: boolean = false;
  @Trace title: string = '无标题 - 画图';
  /** 形状轮廓宽度：0=无轮廓 | 1 | 3 | 5 | 8（原版 Outline 下拉） */
  @Trace shapeOutlineWidth: number = 3;
  /** 形状填充模式：'none' 无填充 | 'solid' 纯色 | 'crayon' 蜡笔 | 'marker' 记号笔 | 'oilbrush' 油漆桶 | 'brush' 普通画笔 | 'watercolor' 水彩（原版 Fill 下拉，用颜色2） */
  @Trace shapeFillMode: string = 'none';
  /** 形状纹理填充笔触宽度：1 | 3 | 5 | 8（原版 Size 下拉，仅纹理填充生效） */
  @Trace shapeFillSize: number = 3;
  /** 查看菜单开关：状态栏显示 */
  @Trace showStatusBar: boolean = true;
  /** 查看菜单开关：缩略图面板（右下角浮动卡片，显示整幅文档缩览 + 当前视口矩形，点击导航） */
  @Trace thumbnailOpen: boolean = false;
  /** 查看菜单开关：真全屏（窗口沉浸 maximize 铺满整屏 + 隐藏标题栏/命令栏/功能区/状态栏，只留画布；切换走 engine/window/AppWindow） */
  @Trace fullscreen: boolean = false;
  /** 画布区视口尺寸（vp，PaintCanvasArea onAreaChange 上报；"适应窗口"缩放用） */
  @Trace viewportW: number = 0;
  @Trace viewportH: number = 0;
  /** 窗口内容区宽（vp，Index 根 onAreaChange 上报；停靠缩略图的宽度分配用，不受画布收缩影响） */
  @Trace windowW: number = 0;

  /** 忙碌态（打开/导入/保存/分享：导出或解码期间显示全窗遮罩，兼防重复触发） */
  @Trace busy: boolean = false;
  @Trace busyText: string = '正在打开图片…';

  /** 图像属性：分辨率（DPI，非像素单位换算用）与对话框开关 */
  @Trace dpi: number = 120;
  @Trace imagePropsOpen: boolean = false;
  /** 应用内图像剪贴板是否有内容（编辑菜单「粘贴」可用态） */
  @Trace clipboardHas: boolean = false;
  /** 「重设大小和倾斜」对话框（图像组 → 重设大小） */
  @Trace resizeOpen: boolean = false;
  /** 「旋转自定义」对话框（图像组 → 旋转 → 旋转自定义；输入任意角度旋转整幅图像） */
  @Trace rotateCustomOpen: boolean = false;

  /** 编辑颜色对话框开关（颜色组「编辑颜色」按钮） */
  @Trace editColorsOpen: boolean = false;
  /** 设置页面开关（命令栏齿轮） */
  @Trace settingsOpen: boolean = false;
  /** 编辑颜色对话框的目标：'colors'=颜色1/颜色2（默认） | 'background'=图层背景色（不改动画笔颜色） */
  @Trace editColorsTarget: string = 'colors';
  /** 自定义颜色（编辑颜色对话框「自定义颜色」区，固定 24 槽；空串=空槽） */
  @Trace customColors: string[] = [];
  /** 调色板最下方一行（10 槽）：编辑颜色对话框添加的颜色会出现在这里，满后从最左边覆盖 */
  @Trace customPalette: string[] = ['', '', '', '', '', '', '', '', '', ''];
  /** 调色板自定义行下一次覆盖位置（满后从 0 开始循环） */
  @Trace paletteWriteIdx: number = 0;
  /** 主题版本号：系统深浅色切换时 +1，驱动 Canvas(棋盘格/缩略预览等字符串色)重绘 */
  @Trace themeVersion: number = 0;

  /** 文档是否有未保存修改（退出/新建/打开前提示保存） */
  @Trace modified: boolean = false;
  /** 保存提示对话框开关（退出/新建/打开前，有未保存修改时弹出） */
  @Trace savePromptOpen: boolean = false;
  /** 保存提示对话框通过（保存成功或不保存）后执行的待办动作：'exit' 退出 | 'new' 新建 | 'open' 打开（每次打开对话框前必须显式设置，取消后复位为 'exit'） */
  @Trace savePromptAction: string = 'exit';

  /** 文字工具：编辑态（画布点击处出现输入框；提交固化为可撤销 text 命令） */
  @Trace textEditing: boolean = false;
  /** 编辑锚点（画布逻辑坐标，框左上角） */
  @Trace textX: number = 0;
  @Trace textY: number = 0;
  /** 编辑中文字内容 */
  @Trace textStr: string = '';
  /** 文字编辑框宽（逻辑 px，与选区框一致的可调控制柄；对齐/换行基准） */
  @Trace textBoxW: number = TEXT_BOX_W;
  /** 文字编辑框高（逻辑 px；随内容自动增长，拖动手柄可手动加高） */
  @Trace textBoxH: number = 0;
  /** 手动设置的高度下限，自动换行减少时允许收回多余高度。 */
  textBoxMinH: number = 0;
  /** 文字编辑框旋转角度（度，顺时针；提交时写入文字笔画） */
  @Trace textRotation: number = 0;
  /** 正在拖拽创建文字区（此时只显示选区样式边框，不显示输入框/控制柄） */
  @Trace textDrafting: boolean = false;

  /** 形状绘制后的矢量编辑态：先保留预览，调整完再写入文档位图。 */
  @Trace shapeEditing: boolean = false;
  @Trace shapeEditX: number = 0;
  @Trace shapeEditY: number = 0;
  @Trace shapeEditW: number = 0;
  @Trace shapeEditH: number = 0;
  @Trace shapeEditAngle: number = 0;
  /** 本次文字编辑是否由右键发起（右键 = 用另一个颜色，左键 = 用活动颜色） */
  @Trace textSecondary: boolean = false;
  /** 文字格式（原版文本格式条：字体/字号/加粗/斜体/下划线/删除线/对齐/背景填充） */
  @Trace fontFamily: string = 'HarmonyOS Sans SC';
  @Trace fontSize: number = 24;
  @Trace bold: boolean = false;
  @Trace italic: boolean = false;
  @Trace underline: boolean = false;
  @Trace strikethrough: boolean = false;
  /** 'left' | 'center' | 'right' */
  @Trace textAlign: string = 'left';
  /** 背景填充（色块用颜色2） */
  @Trace textBgFill: boolean = false;

  /** 文字框最小宽高（逻辑 px，拖动手柄的下限） */
  static readonly TEXT_BOX_MIN_W: number = 48;
  static readonly TEXT_BOX_MIN_H: number = 24;

  /** 新建时保留落点，靠近右下角则为最小编辑区域留出空间。 */
  resetTextBox(): void {
    this.textBoxMinH = 0;
    this.textRotation = 0;
    this.textBoxH = Math.max(PaintState.TEXT_BOX_MIN_H, this.fontSize * 1.25 + 12);
    // 与选区一致：文字框允许越出画布，不在创建时钳到画布内。
    this.textBoxW = TEXT_BOX_W;
  }

  @Trace ribbonAutoHide: boolean = false;
  @Trace ribbonFloating: boolean = false;

  setRibbonAutoHide(autoHide: boolean): void {
    this.ribbonFloating = false;
    this.ribbonAutoHide = autoHide;
    if (StoreContext.appContext !== null) {
      RibbonStore.save(StoreContext.appContext, autoHide);
    }
  }

  /** 鼠标是否停留在画布上（状态栏「鼠标位置」显示/清空用） */
  @Trace mouseOnCanvas: boolean = false;
  /** 鼠标在画布上的位置（画布逻辑像素，已按缩放折算） */
  @Trace mouseX: number = 0;
  @Trace mouseY: number = 0;

  /** 更新鼠标在画布上的位置（像素坐标，clamp 到画布范围） */
  setPointerPos(x: number, y: number): void {
    const px = Math.max(0, Math.min(this.canvasW - 1, Math.floor(x)));
    const py = Math.max(0, Math.min(this.canvasH - 1, Math.floor(y)));
    if (this.mouseX !== px || this.mouseY !== py) {
      this.mouseX = px;
      this.mouseY = py;
    }
    this.mouseOnCanvas = true;
  }

  /** 鼠标离开画布：状态栏位置文本清空 */
  clearPointerPos(): void {
    this.mouseOnCanvas = false;
  }

  /** 矩形选区（画布像素坐标）；selectionActive=false 表示无选区。宽度/高度为 0 时也视为无选区 */
  @Trace selectionActive: boolean = false;
  /** 正在拖拽创建新选区：此时只画虚线框，不显示句柄/旋转按钮（松开后才显示） */
  @Trace selDrafting: boolean = false;
  /** 正在拖动/缩放/旋转选区内容：同样暂时隐藏句柄（@Trace 才能驱动覆盖层刷新） */
  @Trace selMoving: boolean = false;
  @Trace selX: number = 0;
  @Trace selY: number = 0;
  @Trace selW: number = 0;
  @Trace selH: number = 0;
  /**
   * 选择方式：0 = 矩形，1 = 自由格式（套索）。
   * 自由格式时 `selPath` 保存多边形顶点（扁平 x,y，文档坐标）；矩形时为空数组。
   */
  @Trace selectionMode: number = 0;
  @Trace selPath: number[] = [];
  /** 反向选择生成的实际补集：每行若干 [left,right) 区间（本地坐标）。 */
  @Trace selRaster: boolean = false;
  @Trace selRowOffsets: number[] = [];
  @Trace selRuns: number[] = [];
  /** 选区几何版本号（几何未变的语义变化如反选也自增，供覆盖层重绘） */
  @Trace selMaskVersion: number = 0;
  /** 透明选择（菜单勾选项）：选区内容保留透明背景；当前仅记录状态，透明语义随浮动选区后续实现 */
  @Trace transparentSelection: boolean = false;

  /** 设置选区（自动 clamp 到画布范围；非法尺寸直接清除选区） */
  setSelectionRect(x: number, y: number, w: number, h: number): void {
    const x0 = Math.max(0, Math.min(this.canvasW, Math.floor(Math.min(x, x + w))));
    const y0 = Math.max(0, Math.min(this.canvasH, Math.floor(Math.min(y, y + h))));
    const x1 = Math.max(0, Math.min(this.canvasW, Math.ceil(Math.max(x, x + w))));
    const y1 = Math.max(0, Math.min(this.canvasH, Math.ceil(Math.max(y, y + h))));
    const ww = x1 - x0;
    const hh = y1 - y0;
    if (ww < 2 || hh < 2) {
      // 拖拽刚开始（尺寸不足）：先置为无选区，但保留 selDrafting（仍在框选中）
      this.selectionActive = false;
      this.selW = 0;
      this.selH = 0;
      return;
    }
    this.selX = x0;
    this.selY = y0;
    this.selW = ww;
    this.selH = hh;
    this.selPath = [];
    this.selRaster = false;
    this.selRowOffsets = [];
    this.selRuns = [];
    this.selectionActive = true;
  }

  /**
   * 设置自由格式选区：points = 扁平顶点坐标（文档坐标）。
   * 顶点数不足 3 或包围盒过小时清除选区；包围盒写入 selX/Y/W/H（裁剪到画布内）。
   */
  setFreeSelection(points: number[]): void {
    const n = points.length;
    if (n < 6) {
      this.selectionActive = false;
      this.selW = 0;
      this.selH = 0;
      return;
    }
    let minX = points[0];
    let maxX = points[0];
    let minY = points[1];
    let maxY = points[1];
    for (let i = 2; i + 1 < n; i += 2) {
      if (points[i] < minX) {
        minX = points[i];
      }
      if (points[i] > maxX) {
        maxX = points[i];
      }
      if (points[i + 1] < minY) {
        minY = points[i + 1];
      }
      if (points[i + 1] > maxY) {
        maxY = points[i + 1];
      }
    }
    const x0 = Math.max(0, Math.min(this.canvasW, Math.floor(minX)));
    const y0 = Math.max(0, Math.min(this.canvasH, Math.floor(minY)));
    const x1 = Math.max(0, Math.min(this.canvasW, Math.ceil(maxX)));
    const y1 = Math.max(0, Math.min(this.canvasH, Math.ceil(maxY)));
    if (x1 - x0 < 2 || y1 - y0 < 2) {
      this.selectionActive = false;
      this.selW = 0;
      this.selH = 0;
      return;
    }
    // 顶点裁剪到画布（越界部分不参与掩码判定）
    const clamped: number[] = [];
    for (let i = 0; i + 1 < n; i += 2) {
      clamped.push(Math.max(0, Math.min(this.canvasW, points[i])));
      clamped.push(Math.max(0, Math.min(this.canvasH, points[i + 1])));
    }
    this.selX = x0;
    this.selY = y0;
    this.selW = x1 - x0;
    this.selH = y1 - y0;
    this.selPath = clamped;
    this.selRaster = false;
    this.selRowOffsets = [];
    this.selRuns = [];
    this.selectionActive = true;
  }

  /** 移动保留完整几何，允许浮块越界；初次框选仍由 setSelectionRect 限制在画布内。 */
  moveSelectionTo(x: number, y: number): void {
    if (!this.selectionActive) {
      return;
    }
    const nx = Math.floor(x);
    const ny = Math.floor(y);
    const dx = nx - this.selX;
    const dy = ny - this.selY;
    this.selX = nx;
    this.selY = ny;
    if (!this.selRaster && this.selPath.length >= 6) {
      const moved: number[] = [];
      for (let i = 0; i + 1 < this.selPath.length; i += 2) {
        moved.push(this.selPath[i] + dx);
        moved.push(this.selPath[i + 1] + dy);
      }
      this.selPath = moved;
    }
  }

  /** 手柄缩放补集选区：保持逐行区间形状，只替换几何。 */
  setRasterSelection(x: number, y: number, w: number, h: number,
    rowOffsets: number[], runs: number[]): void {
    this.selX = Math.floor(x);
    this.selY = Math.floor(y);
    this.selW = Math.max(1, Math.floor(w));
    this.selH = Math.max(1, Math.floor(h));
    this.selPath = [];
    this.selRaster = true;
    this.selRowOffsets = rowOffsets;
    this.selRuns = runs;
    this.selectionActive = true;
    this.selMaskVersion++;
  }

  clearSelection(): void {
    const wasActive = this.selectionActive;
    this.selectionActive = false;
    this.selDrafting = false;
    this.selW = 0;
    this.selH = 0;
    this.selPath = [];
    this.selRaster = false;
    this.selRowOffsets = [];
    this.selRuns = [];
    if (wasActive) {
      this.selMaskVersion++;
    }
  }

  /** 状态栏中栏：选区尺寸文本（无选区时为空，列宽仍占位） */
  selectionText(): string {
    if (!this.selectionActive) {
      return '';
    }
    return `${this.selW} × ${this.selH}像素`;
  }

  /** 切换工具：离开选择工具时自动取消选区（原版行为：换工具即放弃选区） */
  setTool(t: PaintTool): void {
    if (this.tool === t) {
      return;
    }
    this.tool = t;
    if (t !== PaintTool.Text) {
      this.textDrafting = false;
    }
    if (t !== PaintTool.Select) {
      this.clearSelection();
    }
  }

  /** 新建文档沿用当前像素尺寸，重置缩放和 DPI，内容由 history.clear 清空。 */
  resetDocument(): void {
    this.setZoom(100);
    this.dpi = 120;
    this.textEditing = false;
    this.textDrafting = false;
    this.shapeEditing = false;
    this.clearSelection();
  }

  /** 实际变更尺寸时同步选区和偏好设置，位图重放不调用。 */
  applyImageSize(w: number, h: number): void {
    this.canvasW = w;
    this.canvasH = h;
    this.clearSelection();
    CanvasSizeStore.save(undefined, w, h);
  }

  /** 添加颜色到调色板最下方一行：先填第一个空槽；满后从 palettaWriteIdx 起循环覆盖 */
  addCustomToPalette(color: string): void {
    const next: string[] = this.customPalette.slice(0);
    let idx = -1;
    for (let i = 0; i < next.length; i++) {
      if (next[i] === '') {
        idx = i;
        break;
      }
    }
    if (idx < 0) {
      idx = this.paletteWriteIdx % next.length;
    }
    next[idx] = color;
    this.customPalette = next;
    this.paletteWriteIdx = (idx + 1) % next.length;
  }

  /** 把颜色应用到当前活动颜色（颜色1 / 颜色2） */
  setActiveColor(hex: string): void {
    if (this.activeColor === 2) {
      this.color2 = hex;
    } else {
      this.color1 = hex;
    }
  }

  /** 当前活动颜色值 */
  activeColorValue(): string {
    return this.activeColor === 2 ? this.color2 : this.color1;
  }

  /** 另一个颜色值（非活动色） */
  alternateColorValue(): string {
    return this.activeColor === 2 ? this.color1 : this.color2;
  }

  /** 主色：左键 = 活动颜色，右键 = 另一个颜色（原版左键用颜色1、右键用颜色2 的等价语义） */
  primaryColor(secondary: boolean): string {
    return secondary ? this.alternateColorValue() : this.activeColorValue();
  }

  /** 副色（形状填充 / 文字背景）：恒与主色互补 */
  secondaryColor(secondary: boolean): string {
    return secondary ? this.activeColorValue() : this.alternateColorValue();
  }

  /** 把颜色写入「另一个颜色」（右键取色） */
  setAlternateColor(hex: string): void {
    if (this.activeColor === 2) {
      this.color1 = hex;
    } else {
      this.color2 = hex;
    }
  }

  /** 设置视图缩放；fit=true 仅由「适应窗口大小」使用，其余任何缩放修改都会退出该激活态 */
  setZoom(v: number, fit: boolean = false): void {
    this.zoom = v;
    this.fitView = fit;
  }

  /** 缩放步进（菜单"放大/缩小"、快捷键），结果吸附到 5 的倍数 */
  zoomBy(delta: number): void {
    this.setZoom(Math.max(10, Math.min(1000, Math.round((this.zoom + delta) / 5) * 5)));
  }

  /** 适应窗口：画布完整可见的最大缩放（吸附 5 的倍数，限 10..1000），并点亮状态栏按钮 */
  zoomFit(): void {
    if (this.viewportW <= 0 || this.viewportH <= 0) {
      return;
    }
    const k = Math.min(this.viewportW / this.canvasW, this.viewportH / this.canvasH) * 100;
    this.setZoom(Math.max(10, Math.min(1000, Math.floor(k / 5) * 5)), true);
  }
}

export const paint: PaintState = new PaintState();

/** 经典画图三行调色板（第 1/2 行 10 色 + 第 3 行 10 空槽） */
export const PALETTE_ROW1: string[] =
  ['#000000', '#7F7F7F', '#880015', '#ED1C24', '#FF7F27', '#FFF200', '#22B14C', '#00A2E8', '#3F48CC', '#A349A9'];
export const PALETTE_ROW2: string[] =
  ['#FFFFFF', '#C3C3C3', '#B97A57', '#FFAEC9', '#FFC90E', '#EFE4B0', '#B5E61D', '#99D9EA', '#7092BE', '#C8BFE7'];
/** 第 3 行：空槽（点击后成为当前编辑色的自定义色位） */
export const PALETTE_ROW3: string[] =
  ['', '', '', '', '', '', '', '', '', ''];

/** 「编辑颜色」对话框的「基本颜色」48 色（4 行 × 12 列，取自原版 EditColors 对话框 dump） */
export const BASIC_COLORS: string[][] = [
  ['#F08784', '#EB3324', '#774342', '#8E403A', '#3A0603', '#9FFCFD',
    '#73FBFD', '#3282F6', '#0023F5', '#00129A', '#16417C', '#000C7B'],
  ['#FFFE91', '#FFFD55', '#F09B59', '#F08650', '#784315', '#817F26',
    '#7E84F7', '#732BF5', '#3580BB', '#00023D', '#58135E', '#3A083E'],
  ['#A1FB8E', '#A1FA4F', '#75F94D', '#75FA61', '#75FA8D', '#818049',
    '#EF88BE', '#EE8AF8', '#EA3FF7', '#EA3680', '#7F82BB', '#75163F'],
  ['#377D22', '#377E47', '#367E7F', '#507F80', '#183E0C', '#173F3F',
    '#741B7C', '#39107B', '#000000', '#808080', '#C0C0C0', '#FFFFFF']
];

/** 自定义颜色槽位总数（6 列 × 4 行） */
export const CUSTOM_COLOR_SLOTS: number = 24;

/** 自定义颜色网格列数 */
export const CUSTOM_COLOR_COLS: number = 6;

/** 形状网格（7 列，与 Win11 画图一致） */
export class ShapeItem {
  shape: PaintShape;
  icon: Resource;

  constructor(shape: PaintShape, icon: Resource) {
    this.shape = shape;
    this.icon = icon;
  }
}

export const SHAPE_ROWS: ShapeItem[][] = [
  [
    new ShapeItem(PaintShape.Line, $r('app.media.paint_line_tool')),
    new ShapeItem(PaintShape.Curve, $r('app.media.paint_curve_tool')),
    new ShapeItem(PaintShape.Oval, $r('app.media.paint_oval_tool')),
    new ShapeItem(PaintShape.Rect, $r('app.media.paint_rectangle_tool')),
    new ShapeItem(PaintShape.RRect, $r('app.media.paint_rounded_rect_tool')),
    new ShapeItem(PaintShape.Polygon, $r('app.media.paint_polygon_tool')),
    new ShapeItem(PaintShape.Triangle, $r('app.media.paint_triangle_tool'))
  ],
  [
    new ShapeItem(PaintShape.RTriangle, $r('app.media.paint_right_triangle_tool')),
    new ShapeItem(PaintShape.Diamond, $r('app.media.paint_diamond_tool')),
    new ShapeItem(PaintShape.Pentagon, $r('app.media.paint_pentagon_tool')),
    new ShapeItem(PaintShape.Hexagon, $r('app.media.paint_hexagon_tool')),
    new ShapeItem(PaintShape.ArrowR, $r('app.media.paint_right_arrow_tool')),
    new ShapeItem(PaintShape.ArrowL, $r('app.media.paint_left_arrow_tool')),
    new ShapeItem(PaintShape.ArrowU, $r('app.media.paint_up_arrow_tool'))
  ],
  [
    new ShapeItem(PaintShape.ArrowD, $r('app.media.paint_down_arrow_tool')),
    new ShapeItem(PaintShape.Star4, $r('app.media.paint_four_point_star_tool')),
    new ShapeItem(PaintShape.Star5, $r('app.media.paint_five_point_star_tool')),
    new ShapeItem(PaintShape.Star6, $r('app.media.paint_six_point_star_tool')),
    new ShapeItem(PaintShape.CalloutRRect, $r('app.media.paint_rounded_rect_callout_tool')),
    new ShapeItem(PaintShape.CalloutOval, $r('app.media.paint_oval_callout_tool')),
    new ShapeItem(PaintShape.Cloud, $r('app.media.paint_cloud_callout_tool'))
  ],
  [
    new ShapeItem(PaintShape.Heart, $r('app.media.paint_heart_tool')),
    new ShapeItem(PaintShape.Lightning, $r('app.media.paint_lightning_tool'))
  ]
];

/** 画笔样式下拉项（顺序对齐原版 flyout：画笔/毛笔/书写笔/喷枪/油画笔/蜡笔/记号笔/普通铅笔/水彩画笔） */
export class BrushItem {
  kind: BrushKind;
  icon: Resource;
  label: string;

  constructor(kind: BrushKind, icon: Resource, label: string) {
    this.kind = kind;
    this.icon = icon;
    this.label = label;
  }
}

export const BRUSH_ITEMS: BrushItem[] = [
  new BrushItem(BrushKind.Round, $r('app.media.paint_brush_icon'), '画笔'),
  new BrushItem(BrushKind.CalligraphyBrush, $r('app.media.paint_calligraphy_brush_icon'), '毛笔'),
  new BrushItem(BrushKind.CalligraphyPen, $r('app.media.paint_calligraphy_pen_icon'), '书写笔'),
  new BrushItem(BrushKind.Airbrush, $r('app.media.paint_air_brush_icon'), '喷枪'),
  new BrushItem(BrushKind.Oil, $r('app.media.paint_oil_brush_icon'), '油画笔'),
  new BrushItem(BrushKind.Crayon, $r('app.media.paint_crayon_icon'), '蜡笔'),
  new BrushItem(BrushKind.Marker, $r('app.media.paint_marker_icon'), '记号笔'),
  new BrushItem(BrushKind.NaturalPencil, $r('app.media.paint_natural_pencil_icon'), '普通铅笔'),
  new BrushItem(BrushKind.Watercolor, $r('app.media.paint_water_color_icon'), '水彩画笔')
];

/** 形状轮廓下拉项（原版 Outline：无轮廓/1px/3px/5px/8px） */
export const SHAPE_OUTLINE_WIDTHS: number[] = [0, 1, 3, 5, 8];
/** 形状填充下拉项（原版 Fill：无填充/纯色/蜡笔/记号笔/油漆桶/普通画笔/水彩） */
export class ShapeFillItem {
  mode: string;
  label: string;

  constructor(mode: string, label: string) {
    this.mode = mode;
    this.label = label;
  }
}
export const SHAPE_FILL_ITEMS: ShapeFillItem[] = [
  new ShapeFillItem('none', '无填充'),
  new ShapeFillItem('solid', '纯色'),
  new ShapeFillItem('crayon', '蜡笔'),
  new ShapeFillItem('marker', '记号笔'),
  new ShapeFillItem('oilbrush', '油漆桶'),
  new ShapeFillItem('brush', '普通画笔'),
  new ShapeFillItem('watercolor', '水彩')
];
/** 形状大小下拉项（原版 Size：1px/3px/5px/8px，纹理填充笔触宽） */
export const SHAPE_FILL_SIZES: number[] = [1, 3, 5, 8];

/** 字号下拉项（原版字号 ComboBox） */
export const FONT_SIZES: number[] = [8, 9, 10, 11, 12, 14, 16, 18, 20, 22, 24, 26, 28, 36, 48, 72, 96, 128, 172, 256];
/** 字体下拉项（鸿蒙可用字体族；Canvas font 不识别的名自动回退默认） */
export const FONT_FAMILIES: string[] = ['HarmonyOS Sans SC', 'HarmonyOS Sans', 'serif', 'monospace', 'sans-serif'];
