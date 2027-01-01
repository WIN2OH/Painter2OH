/**
 * Windows 画图 (MS Paint) 风格鸿蒙应用 —— 全局状态与数据模型
 */
import { CanvasSizeStore, StoreContext } from '../engine/persist/CanvasSizeStore';
import { RibbonStore } from '../engine/persist/RibbonStore';
import { PaintTool, BrushKind, PaintShape } from './PaintTypes';
import { DEFAULT_CANVAS_W, DEFAULT_CANVAS_H } from './CanvasDefaults';
import { TEXT_BOX_W, TEXT_BOX_MIN_H } from './TextDefaults';
import { PALETTE_ROW3 } from './ColorPalette';
import { SelectionState, SelectionCanvasBounds } from './SelectionState';

/** 全局应用状态（V2 可观察单例） */
@ObservedV2
export class PaintState implements SelectionCanvasBounds {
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
  /** 描边样式、线宽和填充样式独立，隐藏边框时保留线宽。 */
  @Trace shapeOutlineMode: string = 'solid';
  @Trace shapeOutlineWidth: number = 3;
  @Trace shapeFillMode: string = 'none';
  /** 查看菜单开关：状态栏显示 */
  @Trace showStatusBar: boolean = true;
  /** 查看菜单开关：标尺（画布区顶部/左侧 20vp 刻度条，几何见 engine/render/RulerRenderer） */
  @Trace showRuler: boolean = false;
  /** 查看菜单开关：网格线（画布上每 10 文档像素的浅灰网格；仅屏幕装饰，不进文档位图与导出） */
  @Trace showGrid: boolean = false;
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
  /** 命令栏「最近更新」介绍页开关。 */
  @Trace recentUpdatesOpen: boolean = false;
  /** 编辑颜色对话框的目标：'colors'=颜色1/颜色2（默认） | 'background'=图层背景色（不改动画笔颜色） */
  @Trace editColorsTarget: string = 'colors';
  /** 自定义颜色（编辑颜色对话框「自定义颜色」区，固定 24 槽；空串=空槽） */
  @Trace customColors: string[] = [];
  /** 调色板最下方一行（10 槽）：编辑颜色对话框添加的颜色会出现在这里，满后从最左边覆盖 */
  @Trace customPalette: string[] = PALETTE_ROW3.slice();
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

  /** 新建时保留落点，靠近右下角则为最小编辑区域留出空间。 */
  resetTextBox(): void {
    this.textBoxMinH = 0;
    this.textRotation = 0;
    this.textBoxH = Math.max(TEXT_BOX_MIN_H, this.fontSize * 1.25 + 12);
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

  /** 选区状态（独立可观察模型；画布尺寸经窄接口实时读取本实例的 canvasW/canvasH） */
  readonly selection: SelectionState = new SelectionState(this);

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
      this.selection.clearSelection();
    }
  }

  /** 新建文档沿用当前像素尺寸，重置缩放和 DPI，内容由 history.clear 清空。 */
  resetDocument(): void {
    this.setZoom(100);
    this.dpi = 120;
    this.textEditing = false;
    this.textDrafting = false;
    this.shapeEditing = false;
    this.selection.clearSelection();
  }

  /** 实际变更尺寸时同步选区和偏好设置，位图重放不调用。 */
  applyImageSize(w: number, h: number): void {
    this.canvasW = w;
    this.canvasH = h;
    this.selection.clearSelection();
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
