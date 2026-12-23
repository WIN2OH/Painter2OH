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
