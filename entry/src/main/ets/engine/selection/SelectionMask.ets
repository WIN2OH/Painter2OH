/**
 * 选区掩码：矩形选区 / 自由格式（套索）选区 / 反向选区的统一判定与路径构建。
 *
 * 关键点：
 * - 选区几何 = 包围盒 (selX/Y/W/H) + 多边形顶点 (selPath，空=矩形) + inverted 标志；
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
  inverted: boolean = false;

  constructor(x: number, y: number, w: number, h: number, path: number[], inverted: boolean) {
    this.x = x;
    this.y = y;
    this.w = w;
    this.h = h;
    this.path = path;
    this.inverted = inverted;
  }

  static capture(): SelectionSnapshot {
    if (!paint.selectionActive) {
      return new SelectionSnapshot(0, 0, 0, 0, [], false);
    }
    return new SelectionSnapshot(paint.selX, paint.selY, paint.selW, paint.selH,
      paint.selPath.slice(), paint.selInverted);
  }

  equals(other: SelectionSnapshot): boolean {
    if (this.x !== other.x || this.y !== other.y || this.w !== other.w || this.h !== other.h
      || this.inverted !== other.inverted || this.path.length !== other.path.length) {
      return false;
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
    paint.selectionMode = this.path.length >= 6 ? 1 : 0;
    paint.selX = this.x;
    paint.selY = this.y;
    paint.selW = this.w;
    paint.selH = this.h;
    paint.selPath = this.path.slice();
    paint.selInverted = this.inverted;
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
    return SelectionMask.hit(new SelectionSnapshot(paint.selX, paint.selY, paint.selW, paint.selH,
      paint.selPath, paint.selInverted), x, y);
  }

  /** 快照判定：包围盒外 → 反向选区算命中；包围盒内 → 多边形（空则矩形全选）再按反向取反 */
  static hit(sel: SelectionSnapshot, x: number, y: number): boolean {
    if (sel.w <= 0 || sel.h <= 0) {
      return false;
    }
    const inBox = x >= sel.x && x < sel.x + sel.w && y >= sel.y && y < sel.y + sel.h;
    let inside = inBox;
    if (inBox && sel.path.length >= 6) {
      inside = SelectionMask.inPolygon(sel.path, x + 0.5, y + 0.5);
    }
    return sel.inverted ? !inside : inside;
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
