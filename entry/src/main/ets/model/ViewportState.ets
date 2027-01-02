/**
 * 视口领域状态：缩放与适应窗口、视图开关（标尺/网格/状态栏/缩略图/全屏）、
 * 画布视口尺寸与鼠标位置。缩放范围与适应窗口计算统一收口于此。
 */
import { CanvasBounds } from './CanvasBounds';

/** 缩放范围（百分比）与步进吸附（5 的倍数）。 */
export const ZOOM_MIN: number = 10;
export const ZOOM_MAX: number = 1000;
export const ZOOM_STEP: number = 5;

@ObservedV2
export class ViewportState {
  private readonly document: CanvasBounds;

  @Trace zoom: number = 100;
  /** 「适应窗口大小」激活态：点击状态栏该按钮后为 true，任何手动缩放修改都会复位 */
  @Trace fitView: boolean = false;
  /** 查看菜单开关：标尺（画布区顶部/左侧 20vp 刻度条，几何见 engine/render/RulerRenderer） */
  @Trace showRuler: boolean = false;
  /** 查看菜单开关：网格线（画布上每 10 文档像素的浅灰网格；仅屏幕装饰，不进文档位图与导出） */
  @Trace showGrid: boolean = false;
  /** 查看菜单开关：状态栏显示 */
  @Trace showStatusBar: boolean = true;
  /** 查看菜单开关：缩略图面板（右下角浮动卡片，显示整幅文档缩览 + 当前视口矩形，点击导航） */
  @Trace thumbnailOpen: boolean = false;
  /** 查看菜单开关：真全屏（窗口沉浸 maximize 铺满整屏 + 隐藏应用外壳；切换走 engine/window/AppWindow） */
  @Trace fullscreen: boolean = false;
  /** 画布区视口尺寸（vp，PaintCanvasArea onAreaChange 上报；"适应窗口"缩放用） */
  @Trace width: number = 0;
  @Trace height: number = 0;
  /** 鼠标是否停留在画布上（状态栏「鼠标位置」显示/清空用） */
  @Trace mouseOnCanvas: boolean = false;
  /** 鼠标在画布上的位置（画布逻辑像素，已按缩放折算） */
  @Trace mouseX: number = 0;
  @Trace mouseY: number = 0;

  constructor(document: CanvasBounds) {
    this.document = document;
  }

  /** 设置视图缩放；fit=true 仅由「适应窗口大小」使用，其余任何缩放修改都会退出该激活态 */
  setZoom(v: number, fit: boolean = false): void {
    this.zoom = v;
    this.fitView = fit;
  }

  /** 缩放步进（菜单"放大/缩小"、快捷键），结果吸附到 5 的倍数 */
  zoomBy(delta: number): void {
    this.setZoom(Math.max(ZOOM_MIN, Math.min(ZOOM_MAX, Math.round((this.zoom + delta) / ZOOM_STEP) * ZOOM_STEP)));
  }

  /** 适应窗口的计算结果（5 的倍数，10..cap），不修改状态；视口尺寸未上报时按 100% 处理。 */
  fitZoom(cap: number = ZOOM_MAX): number {
    if (this.width <= 0 || this.height <= 0) {
      return 100;
    }
    const k = Math.min(this.width / this.document.canvasW, this.height / this.document.canvasH) * 100;
    return Math.max(ZOOM_MIN, Math.min(cap, Math.floor(k / ZOOM_STEP) * ZOOM_STEP));
  }

  /** 适应窗口：画布完整可见的最大缩放（吸附 5 的倍数，限 10..1000），并点亮状态栏按钮 */
  zoomFit(): void {
    if (this.width <= 0 || this.height <= 0) {
      return;
    }
    this.setZoom(this.fitZoom(), true);
  }

  /** 更新鼠标在画布上的位置（像素坐标，clamp 到画布范围） */
  setPointerPos(x: number, y: number): void {
    const px = Math.max(0, Math.min(this.document.canvasW - 1, Math.floor(x)));
    const py = Math.max(0, Math.min(this.document.canvasH - 1, Math.floor(y)));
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
}
