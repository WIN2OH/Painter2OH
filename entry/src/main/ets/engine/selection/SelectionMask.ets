/**
 * 选区掩码：普通选区与反向选择生成的补集选区统一使用同一套像素判定。
 *
 * 关键点：
 * - 反选会生成新的实际范围，不再保留反向开关；补集用画布内水平区间表示。
 * - `contains` 供像素级操作使用（删除、填充、变换判定），命令行内保存 `SelectionSnapshot`
 *   以免重放时受「当前选区已改变」影响（撤销/重做必须按当时的选区语义还原）；
 * - `buildPath` 只构建文档坐标路径，是否 clip / fill 由调用方决定。
 */
import { paint, PaintTool } from '../../model/PaintModel';
import { DocumentBitmap } from '../render/DocumentBitmap';

/** 选区几何快照（命令保存用；与 PaintState 实时状态解耦） */
export class SelectionSnapshot {
  x: number = 0;
  y: number = 0;
  w: number = 0;
  h: number = 0;
  /** 多边形顶点（扁平 x,y；空数组 = 矩形选区） */
  path: number[] = [];
  /** 反向选择生成的实际范围：每行若干 [left,right) 本地区间（相对 x/y）。 */
  raster: boolean = false;
  rowOffsets: number[] = [];
  runs: number[] = [];

  constructor(x: number, y: number, w: number, h: number, path: number[],
    raster: boolean = false, rowOffsets: number[] = [], runs: number[] = []) {
    this.x = x;
    this.y = y;
    this.w = w;
    this.h = h;
    this.path = path;
    this.raster = raster;
    this.rowOffsets = rowOffsets;
    this.runs = runs;
  }

  static capture(): SelectionSnapshot {
    if (!paint.selectionActive) {
      return new SelectionSnapshot(0, 0, 0, 0, [], false);
    }
    return new SelectionSnapshot(paint.selX, paint.selY, paint.selW, paint.selH,
      paint.selPath.slice(), paint.selRaster, paint.selRowOffsets.slice(), paint.selRuns.slice());
  }

  /** 将当前普通选区转换成画布内的实际补集（不改变原选区或历史快照）。 */
  complement(): SelectionSnapshot {
    const width = Math.max(1, Math.round(paint.canvasW));
    const height = Math.max(1, Math.round(paint.canvasH));
    if (this.w <= 0 || this.h <= 0) {
      return SelectionSnapshot.empty();
    }
    const allRuns: number[] = [];
    const allOffsets: number[] = [0];
    let minX = width;
    let maxX = -1;
    let minY = height;
    let maxY = -1;
    for (let y = 0; y < height; y++) {
      let start = -1;
      for (let x = 0; x < width; x++) {
        const selected = SelectionMask.hit(this, x, y);
        if (!selected && start < 0) {
          start = x;
        }
        if (selected && start >= 0) {
          allRuns.push(start, x);
          if (start < minX) {
            minX = start;
          }
          if (x - 1 > maxX) {
            maxX = x - 1;
          }
          start = -1;
        }
      }
      if (start >= 0) {
        allRuns.push(start, width);
        if (start < minX) {
          minX = start;
        }
        if (width - 1 > maxX) {
          maxX = width - 1;
        }
      }
      allOffsets.push(allRuns.length);
      if (allOffsets[y + 1] > allOffsets[y]) {
        if (y < minY) {
          minY = y;
        }
        if (y > maxY) {
          maxY = y;
        }
      }
    }
    if (allRuns.length === 0 || maxX < minX || maxY < minY) {
      return SelectionSnapshot.empty();
    }
    const bh = maxY - minY + 1;
    const bw = maxX - minX + 1;
    const base = allOffsets[minY];
    const localRuns = allRuns.slice(base, allOffsets[maxY + 1]);
    for (let i = 0; i < localRuns.length; i += 2) {
      localRuns[i] -= minX;
      localRuns[i + 1] -= minX;
    }
    const offsets: number[] = [];
    for (let r = 0; r <= bh; r++) {
      offsets.push(allOffsets[minY + r] - base);
    }
    return new SelectionSnapshot(minX, minY, bw, bh, [], true, offsets, localRuns);
  }

  private static empty(): SelectionSnapshot {
    return new SelectionSnapshot(0, 0, 0, 0, [], false);
  }

  /** 落地后只能重新选取画布内的像素。保留套索顶点，用相交包围盒限制命中范围。 */
  clippedToCanvas(): SelectionSnapshot {
    if (this.raster) {
      const left = Math.max(0, this.x);
      const top = Math.max(0, this.y);
      const right = Math.min(paint.canvasW, this.x + this.w);
      const bottom = Math.min(paint.canvasH, this.y + this.h);
      if (right <= left || bottom <= top) {
        return SelectionSnapshot.empty();
      }
      const localLeft = left - this.x;
      const localRight = right - this.x;
      const localTop = top - this.y;
      const localBottom = bottom - this.y;
      const runs: number[] = [];
      const offsets: number[] = [0];
      for (let ly = localTop; ly < localBottom; ly++) {
        const start = this.rowOffsets[ly] !== undefined ? this.rowOffsets[ly] : 0;
        const end = this.rowOffsets[ly + 1] !== undefined ? this.rowOffsets[ly + 1] : this.runs.length;
        for (let k = start; k + 1 < end; k += 2) {
          const a = Math.max(localLeft, this.runs[k]);
          const b = Math.min(localRight, this.runs[k + 1]);
          if (a < b) {
            runs.push(a - localLeft, b - localLeft);
          }
        }
        offsets.push(runs.length);
      }
      if (runs.length === 0) {
        return SelectionSnapshot.empty();
      }
      return new SelectionSnapshot(left, top, right - left, bottom - top, [], true, offsets, runs);
    }
    const left = Math.max(0, this.x);
    const top = Math.max(0, this.y);
    const right = Math.min(paint.canvasW, this.x + this.w);
    const bottom = Math.min(paint.canvasH, this.y + this.h);
    if (right <= left || bottom <= top) {
      return new SelectionSnapshot(0, 0, 0, 0, [], false);
    }
    return new SelectionSnapshot(left, top, right - left, bottom - top, this.path, false);
  }

  /** 随选框缩放的补集掩码：目标像素反查源行/列，保持硬像素最近邻。 */
  scaledTo(x: number, y: number, w: number, h: number): SelectionSnapshot {
    const tw = Math.max(1, Math.round(w));
    const th = Math.max(1, Math.round(h));
    if (!this.raster || this.w <= 0 || this.h <= 0) {
      return new SelectionSnapshot(x, y, tw, th, [], false);
    }
    const runs: number[] = [];
    const offsets: number[] = [0];
    for (let ty = 0; ty < th; ty++) {
      const sy = Math.min(this.h - 1, Math.floor(ty * this.h / th));
      const start = this.rowOffsets[sy] !== undefined ? this.rowOffsets[sy] : 0;
      const end = this.rowOffsets[sy + 1] !== undefined ? this.rowOffsets[sy + 1] : start;
      for (let k = start; k + 1 < end; k += 2) {
        const a = Math.floor(this.runs[k] * tw / this.w);
        const b = Math.max(a + 1, Math.ceil(this.runs[k + 1] * tw / this.w));
        const n = runs.length;
        if (n >= 2 && a <= runs[n - 1]) {
          // 缩放取整后相邻区间可能相接，合并避免重复画边界。
          if (b > runs[n - 1]) {
            runs[n - 1] = b;
          }
        } else {
          runs.push(a, b);
        }
      }
      offsets.push(runs.length);
    }
    if (runs.length === 0) {
      return new SelectionSnapshot(0, 0, 0, 0, [], false);
    }
    return new SelectionSnapshot(x, y, tw, th, [], true, offsets, runs);
  }

  equals(other: SelectionSnapshot): boolean {
    if (this.x !== other.x || this.y !== other.y || this.w !== other.w || this.h !== other.h
      || this.raster !== other.raster || this.path.length !== other.path.length
      || this.rowOffsets.length !== other.rowOffsets.length || this.runs.length !== other.runs.length) {
      return false;
    }
    if (this.raster) {
      for (let i = 0; i < this.runs.length; i++) {
        if (this.runs[i] !== other.runs[i]) {
          return false;
        }
      }
    }
    return this.path.every((point: number, i: number): boolean => point === other.path[i]);
  }

  restore(): void {
    paint.selDrafting = false;
    paint.selMoving = false;
    if (this.w <= 0 || this.h <= 0) {
      paint.clearSelection();
      return;
    }
    paint.setTool(PaintTool.Select);
    paint.selectionMode = !this.raster && this.path.length >= 6 ? 1 : 0;
    paint.selX = this.x;
    paint.selY = this.y;
    paint.selW = this.w;
    paint.selH = this.h;
    paint.selPath = this.raster ? [] : this.path.slice();
    paint.selRaster = this.raster;
    paint.selRowOffsets = this.rowOffsets.slice();
    paint.selRuns = this.runs.slice();
    paint.selectionActive = true;
    paint.selMaskVersion++;
  }

  /** 文档整数像素是否落在本快照语义的选区内 */
  contains(px: number, py: number): boolean {
    return SelectionMask.hit(this, px, py);
  }
}

export class SelectionMask {
  /** 当前是否有活动选区 */
  static active(): boolean {
    return paint.selectionActive && paint.selW > 0 && paint.selH > 0;
  }

  /** 实时选区判定（文档整数像素；无选区 = false） */
  static contains(x: number, y: number): boolean {
    if (!SelectionMask.active()) {
      return false;
    }
    return SelectionMask.hit(SelectionSnapshot.capture(), x, y);
  }

  /** 快照判定：包围盒外 → 反向选区算命中；包围盒内 → 多边形（空则矩形全选）再按反向取反 */
  static hit(sel: SelectionSnapshot, x: number, y: number): boolean {
    if (sel.w <= 0 || sel.h <= 0) {
      return false;
    }
    if (sel.raster) {
      const rx = x - sel.x;
      const ry = y - sel.y;
      if (rx < 0 || ry < 0 || rx >= sel.w || ry >= sel.h || ry >= sel.rowOffsets.length - 1) {
        return false;
      }
      const start = sel.rowOffsets[ry];
      const end = sel.rowOffsets[ry + 1];
      for (let k = start; k + 1 < end; k += 2) {
        if (rx >= sel.runs[k] && rx < sel.runs[k + 1]) {
          return true;
        }
      }
      return false;
    }
    const inBox = x >= sel.x && x < sel.x + sel.w && y >= sel.y && y < sel.y + sel.h;
    if (!inBox) {
      return false;
    }
    return sel.path.length >= 6 ? SelectionMask.inPolygon(sel.path, x + 0.5, y + 0.5) : true;
  }

  /** 射线法点在多边形内判定（顶点为文档坐标，允许自交） */
  private static inPolygon(path: number[], px: number, py: number): boolean {
    let inside = false;
    const n = path.length;
    for (let i = 0, j = n - 2; i + 1 < n; j = i, i += 2) {
      const xi = path[i];
      const yi = path[i + 1];
      const xj = path[j];
      const yj = path[j + 1];
      if ((yi > py) !== (yj > py)) {
        const xCross = xi + (py - yi) / (yj - yi) * (xj - xi);
        if (px < xCross) {
          inside = !inside;
        }
      }
    }
    return inside;
  }

  /** 在 ctx 上构建选区路径（文档坐标；调用方需先 beginPath，自行 clip/fill） */
  static buildPath(ctx: CanvasRenderer, sel: SelectionSnapshot): void {
    if (sel.path.length >= 6) {
      ctx.moveTo(sel.path[0], sel.path[1]);
      for (let i = 2; i + 1 < sel.path.length; i += 2) {
        ctx.lineTo(sel.path[i], sel.path[i + 1]);
      }
      ctx.closePath();
    } else {
      ctx.rect(sel.x, sel.y, sel.w, sel.h);
    }
  }

  /**
   * 把快照选中区域按掩码擦成白色（移动/删除选区内容用）。
   * 逐像素精确（自由格式多边形/反向选择都能正确处理），只在包围盒内取放像素。
   */
  static eraseSelected(ctx: CanvasRenderer, sel: SelectionSnapshot): void {
    if (sel.w <= 0 || sel.h <= 0) {
      return;
    }
    const d = DocumentBitmap.density > 0 ? DocumentBitmap.density : 1;
    let img: ImageData;
    try {
      img = ctx.getImageData(sel.x / d, sel.y / d, sel.w / d, sel.h / d);
    } catch (e) {
      return;
    }
    const w = img.width;
    const h = img.height;
    const data = img.data;
    for (let y = 0; y < h; y++) {
      const docY = sel.y + Math.floor(y * sel.h / h);
      for (let x = 0; x < w; x++) {
        const docX = sel.x + Math.floor(x * sel.w / w);
        if (!SelectionMask.hit(sel, docX, docY)) {
          continue;
        }
        const i = (y * w + x) * 4;
        data[i] = 255;
        data[i + 1] = 255;
        data[i + 2] = 255;
        data[i + 3] = 255;
      }
    }
    ctx.putImageData(img, sel.x / d, sel.y / d);
  }
}
