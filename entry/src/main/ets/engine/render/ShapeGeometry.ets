/**
 * 形状几何库：PaintShape -> Canvas 路径（纯函数，无组件依赖）
 * 从 view/PaintCanvasArea.ets 抽出，供渲染与预览共用。
 */
import { PaintShape } from '../../model/PaintModel';

export class ShapeGeometry {
  /** 在 (x0,y0)-(x1,y1) 包围盒内构建形状路径（不描边；直线/曲线例外，直接 stroke） */
  static buildPath(ctx: CanvasRenderer, shape: PaintShape,
    x0: number, y0: number, x1: number, y1: number): boolean {
    const left = Math.min(x0, x1);
    const right = Math.max(x0, x1);
    const top = Math.min(y0, y1);
    const bottom = Math.max(y0, y1);
    const w = right - left;
    const h = bottom - top;
    const cx = left + w / 2;
    const cy = top + h / 2;
    ctx.beginPath();
    switch (shape) {
      case PaintShape.Line:
        ctx.moveTo(x0, y0);
        ctx.lineTo(x1, y1);
        return false; // 开放路径：只描边
      case PaintShape.Curve: {
        ctx.moveTo(x0, y0);
        ctx.quadraticCurveTo(cx - (y1 - y0) * 0.4, cy + (x1 - x0) * 0.4, x1, y1);
        return false; // 开放路径
      }
      case PaintShape.Oval:
        ctx.ellipse(cx, cy, Math.max(w / 2, 1), Math.max(h / 2, 1), 0, 0, Math.PI * 2);
        return true;
      case PaintShape.Rect:
        ctx.rect(left, top, Math.max(w, 1), Math.max(h, 1));
        return true;
      case PaintShape.RRect: {
        const r = Math.min(w, h) * 0.18;
        ShapeGeometry.roundRectPath(ctx, left, top, Math.max(w, 1), Math.max(h, 1), r);
        return true;
      }
      case PaintShape.Polygon:
        ShapeGeometry.polyPath(ctx, [[0.50, 0.00], [1.00, 0.30], [0.80, 1.00], [0.20, 1.00], [0.00, 0.30]], left, top, w, h);
        return true;
      case PaintShape.Triangle:
        ShapeGeometry.polyPath(ctx, [[0.50, 0.00], [1.00, 1.00], [0.00, 1.00]], left, top, w, h);
        return true;
      case PaintShape.RTriangle:
        ctx.moveTo(left, top);
        ctx.lineTo(left, bottom);
        ctx.lineTo(right, bottom);
        ctx.closePath();
        return true;
      case PaintShape.Diamond:
        ShapeGeometry.polyPath(ctx, [[0.50, 0.00], [1.00, 0.50], [0.50, 1.00], [0.00, 0.50]], left, top, w, h);
        return true;
      case PaintShape.Pentagon:
        ShapeGeometry.ngonPath(ctx, cx, cy, Math.min(w, h) / 2, 5, -Math.PI / 2);
        return true;
      case PaintShape.Hexagon:
        ShapeGeometry.ngonPath(ctx, cx, cy, Math.min(w, h) / 2, 6, -Math.PI / 2);
        return true;
      case PaintShape.ArrowR:
        ShapeGeometry.polyPath(ctx,
          [[0.00, 0.30], [0.60, 0.30], [0.60, 0.00], [1.00, 0.50], [0.60, 1.00], [0.60, 0.70], [0.00, 0.70]], left, top, w, h);
        return true;
      case PaintShape.ArrowL:
        ShapeGeometry.polyPath(ctx,
          [[1.00, 0.30], [0.40, 0.30], [0.40, 0.00], [0.00, 0.50], [0.40, 1.00], [0.40, 0.70], [1.00, 0.70]], left, top, w, h);
        return true;
      case PaintShape.ArrowU:
        ShapeGeometry.polyPath(ctx,
          [[0.30, 1.00], [0.30, 0.40], [0.00, 0.40], [0.50, 0.00], [1.00, 0.40], [0.70, 0.40], [0.70, 1.00]], left, top, w, h);
        return true;
      case PaintShape.ArrowD:
        ShapeGeometry.polyPath(ctx,
          [[0.30, 0.00], [0.30, 0.60], [0.00, 0.60], [0.50, 1.00], [1.00, 0.60], [0.70, 0.60], [0.70, 0.00]], left, top, w, h);
        return true;
      case PaintShape.Star4:
        ShapeGeometry.starPath(ctx, cx, cy, Math.min(w, h) / 2, 4, 0.42);
        return true;
      case PaintShape.Star5:
        ShapeGeometry.starPath(ctx, cx, cy, Math.min(w, h) / 2, 5, 0.45);
        return true;
      case PaintShape.Star6:
        ShapeGeometry.starPath(ctx, cx, cy, Math.min(w, h) / 2, 6, 0.55);
        return true;
      case PaintShape.CalloutRRect: {
        const r = Math.min(w, h) * 0.14;
        const bodyH = Math.max(h * 0.75, 1);
        ShapeGeometry.roundRectPath(ctx, left, top, Math.max(w, 1), bodyH, r);
        ctx.moveTo(left + w * 0.28, top + bodyH);
        ctx.lineTo(left + w * 0.22, top + h);
        ctx.lineTo(left + w * 0.44, top + bodyH);
        return true;
      }
      case PaintShape.CalloutOval: {
        const bodyH = Math.max(h * 0.75, 1);
        ctx.ellipse(cx, top + bodyH / 2, Math.max(w / 2, 1), Math.max(bodyH / 2, 1), 0, 0, Math.PI * 2);
        ctx.moveTo(left + w * 0.30, top + bodyH * 0.88);
        ctx.lineTo(left + w * 0.22, top + h);
        ctx.lineTo(left + w * 0.46, top + bodyH * 0.96);
        return true;
      }
      case PaintShape.Cloud:
        ShapeGeometry.cloudPath(ctx, left, top, Math.max(w, 1), Math.max(h, 1));
        return true;
      case PaintShape.Heart: {
        const px = (u: number): number => left + u * w;
        const py = (v: number): number => top + v * h;
        ctx.moveTo(px(0.5), py(0.96));
        ctx.bezierCurveTo(px(-0.06), py(0.62), px(0.10), py(0.08), px(0.5), py(0.30));
        ctx.bezierCurveTo(px(0.90), py(0.08), px(1.06), py(0.62), px(0.5), py(0.96));
        return true;
      }
      case PaintShape.Lightning:
        ShapeGeometry.polyPath(ctx,
          [[0.55, 0.00], [0.10, 0.60], [0.45, 0.60], [0.35, 1.00], [0.90, 0.40], [0.55, 0.40]], left, top, w, h);
        return true;
      default:
        return false;
    }
  }

  static roundRectPath(ctx: CanvasRenderer, l: number, t: number, w: number, h: number, r: number): void {
    const rr = Math.min(r, w / 2, h / 2);
    ctx.moveTo(l + rr, t);
    ctx.lineTo(l + w - rr, t);
    ctx.arc(l + w - rr, t + rr, rr, -Math.PI / 2, 0);
    ctx.lineTo(l + w, t + h - rr);
    ctx.arc(l + w - rr, t + h - rr, rr, 0, Math.PI / 2);
    ctx.lineTo(l + rr, t + h);
    ctx.arc(l + rr, t + h - rr, rr, Math.PI / 2, Math.PI);
    ctx.lineTo(l, t + rr);
    ctx.arc(l + rr, t + rr, rr, Math.PI, Math.PI * 1.5);
    ctx.closePath();
  }

  static polyPath(ctx: CanvasRenderer, norm: number[][], left: number, top: number, w: number, h: number): void {
    for (let i = 0; i < norm.length; i++) {
      const px = left + norm[i][0] * w;
      const py = top + norm[i][1] * h;
      if (i === 0) {
        ctx.moveTo(px, py);
      } else {
        ctx.lineTo(px, py);
      }
    }
    ctx.closePath();
  }

  /** 多边形工具的实际顶点（文档坐标扁平数组），不套用规则正多边形。 */
  static pointsPath(ctx: CanvasRenderer, pts: number[], close: boolean): void {
    ctx.beginPath();
    if (pts.length < 2) {
      return;
    }
    ctx.moveTo(pts[0], pts[1]);
    for (let i = 2; i + 1 < pts.length; i += 2) {
      ctx.lineTo(pts[i], pts[i + 1]);
    }
    if (close) {
      ctx.closePath();
    }
  }

  static ngonPath(ctx: CanvasRenderer, cx: number, cy: number, r: number, n: number, start: number): void {
    for (let i = 0; i < n; i++) {
      const a = start + i * (Math.PI * 2 / n);
      const px = cx + r * Math.cos(a);
      const py = cy + r * Math.sin(a);
      if (i === 0) {
        ctx.moveTo(px, py);
      } else {
        ctx.lineTo(px, py);
      }
    }
    ctx.closePath();
  }

  static starPath(ctx: CanvasRenderer, cx: number, cy: number, r: number, n: number, inner: number): void {
    for (let i = 0; i < n * 2; i++) {
      const a = -Math.PI / 2 + i * (Math.PI / n);
      const rr = i % 2 === 0 ? r : r * inner;
      const px = cx + rr * Math.cos(a);
      const py = cy + rr * Math.sin(a);
      if (i === 0) {
        ctx.moveTo(px, py);
      } else {
        ctx.lineTo(px, py);
      }
    }
    ctx.closePath();
  }

  static cloudPath(ctx: CanvasRenderer, l: number, t: number, w: number, h: number): void {
    const px = (u: number): number => l + u * w;
    const py = (v: number): number => t + v * h;
    ctx.moveTo(px(0.20), py(0.80));
    ctx.bezierCurveTo(px(0.02), py(0.80), px(0.02), py(0.50), px(0.18), py(0.45));
    ctx.bezierCurveTo(px(0.12), py(0.22), px(0.40), py(0.12), px(0.48), py(0.30));
    ctx.bezierCurveTo(px(0.56), py(0.10), px(0.84), py(0.16), px(0.82), py(0.36));
    ctx.bezierCurveTo(px(0.98), py(0.40), px(1.00), py(0.70), px(0.84), py(0.74));
    ctx.bezierCurveTo(px(0.86), py(0.90), px(0.62), py(0.96), px(0.56), py(0.84));
    ctx.bezierCurveTo(px(0.46), py(0.96), px(0.26), py(0.94), px(0.24), py(0.80));
    ctx.closePath();
  }
}
