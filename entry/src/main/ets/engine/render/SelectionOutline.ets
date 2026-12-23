/** 套索轮廓：拖动时只追加已走过的线段，松手后才连回起点。虚线节距使用屏幕 vp。 */
const DASH = 4;

export function drawSelectionOutline(ctx: CanvasRenderingContext2D, points: number[], zoom: number,
  closed: boolean, start: number = 0, phase: number = 0): number {
  if (points.length < start + 4) {
    return phase;
  }
  ctx.save();
  ctx.beginPath();
  ctx.moveTo(points[start] * zoom, points[start + 1] * zoom);
  let length = 0;
  for (let i = start + 2; i + 1 < points.length; i += 2) {
    ctx.lineTo(points[i] * zoom, points[i + 1] * zoom);
    if (!closed) {
      const dx = points[i] - points[i - 2];
      const dy = points[i + 1] - points[i - 1];
      length += Math.sqrt(dx * dx + dy * dy) * zoom;
    }
  }
  if (closed) {
    ctx.closePath();
  }
  ctx.lineWidth = 1;
  ctx.strokeStyle = '#FFFFFF';
  ctx.setLineDash([]);
  ctx.stroke();
  ctx.strokeStyle = '#000000';
  ctx.setLineDash([DASH, DASH]);
  ctx.lineDashOffset = phase;
  ctx.stroke();
  ctx.restore();
  // 续接上段的黑白间隔，避免高频采样时每一小段都从黑色开始。
  return (phase + length) % (2 * DASH);
}

/** 画补集选区的边界：逐行合并水平边，并画每行左右边界的竖边。 */
export function drawRasterOutline(ctx: CanvasRenderingContext2D, selX: number, selY: number,
  selW: number, selH: number, rowOffsets: number[], runs: number[], zoom: number): void {
  if (selW <= 0 || selH <= 0 || rowOffsets.length < 2 || runs.length === 0) {
    return;
  }
  ctx.save();
  ctx.lineWidth = 1;
  ctx.setLineDash([4, 4]);
  for (let pass = 0; pass < 2; pass++) {
    ctx.strokeStyle = pass === 0 ? '#FFFFFF' : '#000000';
    ctx.beginPath();
    // 水平边界：只在相邻两行的区间端点之间扫描，避免逐像素函数调用拖慢主线程。
    for (let by = 0; by <= selH; by++) {
      const edges = rowXor(rowOffsets, runs, by - 1, by, selW);
      const y = (selY + by) * zoom;
      for (let i = 0; i + 1 < edges.length; i += 2) {
        ctx.moveTo((selX + edges[i]) * zoom, y);
        ctx.lineTo((selX + edges[i + 1]) * zoom, y);
      }
    }
    // 竖边界：每一行的区间左右端点。
    for (let ry = 0; ry < selH; ry++) {
      const start = rowOffsets[ry] !== undefined ? rowOffsets[ry] : 0;
      const end = rowOffsets[ry + 1] !== undefined ? rowOffsets[ry + 1] : start;
      const yTop = (selY + ry) * zoom;
      const yBottom = (selY + ry + 1) * zoom;
      for (let k = start; k + 1 < end; k += 2) {
        const a = runs[k];
        const b = runs[k + 1];
        const left = (selX + a) * zoom;
        const right = (selX + b) * zoom;
        ctx.moveTo(left, yTop);
        ctx.lineTo(left, yBottom);
        ctx.moveTo(right, yTop);
        ctx.lineTo(right, yBottom);
      }
    }
    ctx.stroke();
  }
  ctx.restore();
}

function rasterSelected(offsets: number[], runs: number[], row: number, x: number): boolean {
  if (row < 0 || row + 1 >= offsets.length) {
    return false;
  }
  for (let k = offsets[row]; k + 1 < offsets[row + 1]; k += 2) {
    if (x >= runs[k] && x < runs[k + 1]) {
      return true;
    }
  }
  return false;
}

/** 两行选中状态不同的区间（端点扫描，区间数远小于画布宽）。 */
function rowXor(offsets: number[], runs: number[], rowA: number, rowB: number, width: number): number[] {
  const xs: number[] = [0, width];
  collectEndpoints(offsets, runs, rowA, xs);
  collectEndpoints(offsets, runs, rowB, xs);
  xs.sort((a: number, b: number): number => a - b);
  const result: number[] = [];
  for (let i = 0; i + 1 < xs.length; i++) {
    const a = xs[i];
    const b = xs[i + 1];
    if (b <= a) {
      continue;
    }
    const on = rasterSelected(offsets, runs, rowA, a) !== rasterSelected(offsets, runs, rowB, a);
    if (on) {
      result.push(a, b);
    }
  }
  return result;
}

function collectEndpoints(offsets: number[], runs: number[], row: number, out: number[]): void {
  if (row < 0 || row + 1 >= offsets.length) {
    return;
  }
  for (let k = offsets[row]; k + 1 < offsets[row + 1]; k += 2) {
    out.push(runs[k], runs[k + 1]);
  }
}
