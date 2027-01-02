/**
 * 选区状态（矩形 / 自由格式 / 反选补集）：从 PaintState 拆出的独立可观察模型。
 * 画布尺寸只通过窄接口 SelectionCanvasBounds 实时读取，不依赖全局 paint。
 */
export interface SelectionCanvasBounds {
  readonly canvasW: number;
  readonly canvasH: number;
}

/** 只描述历史几何，不引入命令或渲染依赖。 */
export interface SelectionGeometry {
  readonly x: number;
  readonly y: number;
  readonly w: number;
  readonly h: number;
  readonly path: number[];
  readonly raster: boolean;
  readonly rowOffsets: number[];
  readonly runs: number[];
}

@ObservedV2
export class SelectionState {
  private readonly bounds: SelectionCanvasBounds;

  /** 矩形选区（画布像素坐标）；active=false 表示无选区。宽度/高度为 0 时也视为无选区 */
  @Trace active: boolean = false;
  /** 剪贴板浮块尚未合入当前层，独立于普通选区的几何状态。 */
  @Trace pastePending: boolean = false;
  /** 正在拖拽创建新选区：此时只画虚线框，不显示句柄/旋转按钮（松开后才显示） */
  @Trace drafting: boolean = false;
  /** 正在拖动/缩放/旋转选区内容：同样暂时隐藏句柄（@Trace 才能驱动覆盖层刷新） */
  @Trace moving: boolean = false;
  @Trace x: number = 0;
  @Trace y: number = 0;
  @Trace w: number = 0;
  @Trace h: number = 0;
  /**
   * 选择方式：0 = 矩形，1 = 自由格式（套索）。
   * 自由格式时 `path` 保存多边形顶点（扁平 x,y，文档坐标）；矩形时为空数组。
   */
  @Trace mode: number = 0;
  @Trace path: number[] = [];
  /** 反向选择生成的实际补集：每行若干 [left,right) 区间（本地坐标）。 */
  @Trace raster: boolean = false;
  @Trace rowOffsets: number[] = [];
  @Trace runs: number[] = [];
  /** 选区几何版本号（几何未变的语义变化如反选也自增，供覆盖层重绘） */
  @Trace maskVersion: number = 0;
  /** 透明选择偏好独立于几何，撤销、清空选区时保留。 */
  @Trace transparent: boolean = false;

  constructor(bounds: SelectionCanvasBounds) {
    this.bounds = bounds;
  }

  /** 设置选区（自动 clamp 到画布范围；非法尺寸直接清除选区） */
  setSelectionRect(x: number, y: number, w: number, h: number): void {
    const x0 = Math.max(0, Math.min(this.bounds.canvasW, Math.floor(Math.min(x, x + w))));
    const y0 = Math.max(0, Math.min(this.bounds.canvasH, Math.floor(Math.min(y, y + h))));
    const x1 = Math.max(0, Math.min(this.bounds.canvasW, Math.ceil(Math.max(x, x + w))));
    const y1 = Math.max(0, Math.min(this.bounds.canvasH, Math.ceil(Math.max(y, y + h))));
    const ww = x1 - x0;
    const hh = y1 - y0;
    if (ww < 2 || hh < 2) {
      // 拖拽刚开始（尺寸不足）：先置为无选区，但保留 drafting（仍在框选中）
      this.active = false;
      this.w = 0;
      this.h = 0;
      return;
    }
    this.x = x0;
    this.y = y0;
    this.w = ww;
    this.h = hh;
    this.path = [];
    this.raster = false;
    this.rowOffsets = [];
    this.runs = [];
    this.active = true;
  }

  /**
   * 设置自由格式选区：points = 扁平顶点坐标（文档坐标）。
   * 顶点数不足 3 或包围盒过小时清除选区；包围盒写入 x/y/w/h（裁剪到画布内）。
   */
  setFreeSelection(points: number[]): void {
    const n = points.length;
    if (n < 6) {
      this.active = false;
      this.w = 0;
      this.h = 0;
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
    const x0 = Math.max(0, Math.min(this.bounds.canvasW, Math.floor(minX)));
    const y0 = Math.max(0, Math.min(this.bounds.canvasH, Math.floor(minY)));
    const x1 = Math.max(0, Math.min(this.bounds.canvasW, Math.ceil(maxX)));
    const y1 = Math.max(0, Math.min(this.bounds.canvasH, Math.ceil(maxY)));
    if (x1 - x0 < 2 || y1 - y0 < 2) {
      this.active = false;
      this.w = 0;
      this.h = 0;
      return;
    }
    // 顶点裁剪到画布（越界部分不参与掩码判定）
    const clamped: number[] = [];
    for (let i = 0; i + 1 < n; i += 2) {
      clamped.push(Math.max(0, Math.min(this.bounds.canvasW, points[i])));
      clamped.push(Math.max(0, Math.min(this.bounds.canvasH, points[i + 1])));
    }
    this.x = x0;
    this.y = y0;
    this.w = x1 - x0;
    this.h = y1 - y0;
    this.path = clamped;
    this.raster = false;
    this.rowOffsets = [];
    this.runs = [];
    this.active = true;
  }

  /** 移动保留完整几何，允许浮块越界；初次框选仍由 setSelectionRect 限制在画布内。 */
  moveSelectionTo(x: number, y: number): void {
    if (!this.active) {
      return;
    }
    const nx = Math.floor(x);
    const ny = Math.floor(y);
    const dx = nx - this.x;
    const dy = ny - this.y;
    this.x = nx;
    this.y = ny;
    if (!this.raster && this.path.length >= 6) {
      const moved: number[] = [];
      for (let i = 0; i + 1 < this.path.length; i += 2) {
        moved.push(this.path[i] + dx);
        moved.push(this.path[i + 1] + dy);
      }
      this.path = moved;
    }
  }

  /** 手柄缩放补集选区：保持逐行区间形状，只替换几何。 */
  setRasterSelection(x: number, y: number, w: number, h: number,
    rowOffsets: number[], runs: number[]): void {
    this.x = Math.floor(x);
    this.y = Math.floor(y);
    this.w = Math.max(1, Math.floor(w));
    this.h = Math.max(1, Math.floor(h));
    this.path = [];
    this.raster = true;
    this.rowOffsets = rowOffsets;
    this.runs = runs;
    this.active = true;
    this.maskVersion++;
  }

  /** 还原时不能重新裁剪越界浮块，也不能让后续编辑污染历史数组。 */
  restoreGeometry(source: SelectionGeometry): void {
    if (source.w <= 0 || source.h <= 0) { this.pastePending = false; }
    if (source.w <= 0 || source.h <= 0) {
      this.clearSelection();
      return;
    }
    this.drafting = false;
    this.moving = false;
    this.mode = !source.raster && source.path.length >= 6 ? 1 : 0;
    this.x = source.x;
    this.y = source.y;
    this.w = source.w;
    this.h = source.h;
    this.path = source.raster ? [] : source.path.slice();
    this.raster = source.raster;
    this.rowOffsets = source.rowOffsets.slice();
    this.runs = source.runs.slice();
    this.active = true;
    this.maskVersion++;
  }

  clearSelection(): void {
    const wasActive = this.active;
    this.active = false;
    this.drafting = false;
    this.moving = false;
    this.w = 0;
    this.h = 0;
    this.path = [];
    this.raster = false;
    this.rowOffsets = [];
    this.runs = [];
    if (wasActive) {
      this.maskVersion++;
    }
  }

  /** 状态栏中栏：选区尺寸文本（无选区时为空，列宽仍占位） */
  selectionText(): string {
    if (!this.active) {
      return '';
    }
    return `${this.w} × ${this.h}像素`;
  }
}
