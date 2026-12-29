import { paint } from '../../model/PaintModel';
import { DocumentBitmap } from '../render/DocumentBitmap';
import { layers } from '../layers/LayerState';
import { history } from '../PaintCommand';
import { BlurClearCommand } from '../commands/BlurClearCommand';
import { LengthMetricsUnit } from '@kit.ArkUI';

class BlurClearStroke {
  points: number[] = [];
  width: number;
  subtract: boolean;

  constructor(x: number, y: number, width: number, subtract: boolean) {
    this.points.push(x, y);
    this.width = width;
    this.subtract = subtract;
  }
}

/** Keeps the temporary add/subtract mask separate from document pixels until Apply. */
export class BlurClearSession {
  private static strokes: BlurClearStroke[] = [];
  private static active: BlurClearStroke | null = null;

  static hasMask(): boolean {
    return BlurClearSession.strokes.length > 0 || BlurClearSession.active !== null;
  }

  static begin(x: number, y: number): void {
    BlurClearSession.active = new BlurClearStroke(x, y,
      Math.max(4, 8 + paint.eraserSize * 0.48), paint.blurClearSubtract);
  }

  static move(x: number, y: number): void {
    if (BlurClearSession.active === null) { return; }
    BlurClearSession.active.points.push(x, y);
  }

  static end(): void {
    if (BlurClearSession.active !== null) {
      BlurClearSession.strokes.push(BlurClearSession.active);
      BlurClearSession.active = null;
    }
  }

  static cancel(): void {
    BlurClearSession.active = null;
    BlurClearSession.strokes = [];
  }

  static drawPreview(ctx: CanvasRenderer): void {
    ctx.save();
    try {
      ctx.lineCap = 'round';
      ctx.lineJoin = 'round';
      for (const stroke of BlurClearSession.strokes) {
        BlurClearSession.drawStroke(ctx, stroke);
      }
      if (BlurClearSession.active !== null) {
        BlurClearSession.drawStroke(ctx, BlurClearSession.active);
      }
      ctx.globalCompositeOperation = 'source-over';
    } finally {
      ctx.restore();
    }
  }

  private static drawStroke(ctx: CanvasRenderer, stroke: BlurClearStroke): void {
    ctx.globalCompositeOperation = stroke.subtract ? 'destination-out' : 'source-over';
    ctx.strokeStyle = 'rgba(0, 103, 192, 0.42)';
    ctx.fillStyle = 'rgba(0, 103, 192, 0.42)';
    ctx.lineWidth = stroke.width;
    ctx.beginPath();
    ctx.moveTo(stroke.points[0], stroke.points[1]);
    for (let i = 2; i + 1 < stroke.points.length; i += 2) {
      ctx.lineTo(stroke.points[i], stroke.points[i + 1]);
    }
    if (stroke.points.length <= 2) {
      ctx.arc(stroke.points[0], stroke.points[1], stroke.width / 2, 0, Math.PI * 2);
      ctx.fill();
    } else {
      ctx.stroke();
    }
  }

  static async apply(): Promise<boolean> {
    BlurClearSession.end();
    const w = Math.round(paint.canvasW);
    const h = Math.round(paint.canvasH);
    const d = DocumentBitmap.density > 0 ? DocumentBitmap.density : 1;
    const sourceCtx = DocumentBitmap.contextFor(layers.activeId);
    if (sourceCtx === null || w <= 0 || h <= 0 || BlurClearSession.strokes.length === 0) { return false; }
    paint.busy = true;
    paint.busyText = '正在处理清除区域…';
    // 让遮罩预览与忙碌提示先上屏，再做像素运算。
    await new Promise<void>((resolve: () => void) => {
      setTimeout(() => resolve(), 30);
    });
    try {
      const source = sourceCtx.getImageData(0, 0, w / d, h / d);
      if (source.width !== w || source.height !== h) { return false; }
      const maskCanvas = new OffscreenCanvas(w / d, h / d);
      const maskCtx = maskCanvas.getContext('2d', new RenderingContextSettings(true));
      maskCtx.setTransform(1 / d, 0, 0, 1 / d, 0, 0);
      maskCtx.lineCap = 'round';
      maskCtx.lineJoin = 'round';
      for (const stroke of BlurClearSession.strokes) {
        maskCtx.globalCompositeOperation = stroke.subtract ? 'destination-out' : 'source-over';
        maskCtx.strokeStyle = '#FFFFFF';
        maskCtx.fillStyle = '#FFFFFF';
        maskCtx.lineWidth = stroke.width;
        maskCtx.beginPath();
        maskCtx.moveTo(stroke.points[0], stroke.points[1]);
        for (let i = 2; i + 1 < stroke.points.length; i += 2) {
          maskCtx.lineTo(stroke.points[i], stroke.points[i + 1]);
        }
        if (stroke.points.length <= 2) {
          maskCtx.arc(stroke.points[0], stroke.points[1], stroke.width / 2, 0, Math.PI * 2);
          maskCtx.fill();
        } else {
          maskCtx.stroke();
        }
      }
      maskCtx.globalCompositeOperation = 'source-over';
      const mask = maskCtx.getImageData(0, 0, w / d, h / d);
      const result = BlurClearSession.blurRegion(source, mask, w, h);
      history.execute(new BlurClearCommand(result));
      BlurClearSession.cancel();
      return true;
    } catch (e) {
      return false;
    } finally {
      paint.busy = false;
    }
  }

  /** 只处理蒙版包围盒：可分离盒式模糊 + 5px 羽化边缘（全局数组，避免每个像素对象分配）。 */
  private static blurRegion(source: ImageData, mask: ImageData, w: number, h: number): ImageData {
    const radius = 7;
    const featherRadius = 3;
    let minX = w;
    let minY = h;
    let maxX = -1;
    let maxY = -1;
    for (let y = 0; y < h; y++) {
      const rowBase = y * w * 4;
      for (let x = 0; x < w; x++) {
        if (mask.data[rowBase + x * 4 + 3] > 6) {
          if (x < minX) { minX = x; }
          if (x > maxX) { maxX = x; }
          if (y < minY) { minY = y; }
          if (y > maxY) { maxY = y; }
        }
      }
    }
    const out = new Uint8ClampedArray(source.data);
    if (maxX < minX || maxY < minY) { return new ImageData(w, h, out, LengthMetricsUnit.PX); }
    const padX0 = Math.max(0, minX - radius - featherRadius - 2);
    const padY0 = Math.max(0, minY - radius - featherRadius - 2);
    const padX1 = Math.min(w - 1, maxX + radius + featherRadius + 2);
    const padY1 = Math.min(h - 1, maxY + radius + featherRadius + 2);
    const bw = padX1 - padX0 + 1;
    const bh = padY1 - padY0 + 1;
    const horizontal = new Float32Array(bw * bh * 4);
    const feather = new Float32Array(bw * bh);
    const feathered = new Float32Array(bw * bh);
    const span = radius * 2 + 1;
    for (let y = 0; y < bh; y++) {
      const srcRow = (padY0 + y) * w;
      for (let c = 0; c < 4; c++) {
        let sum = 0;
        for (let k = -radius; k <= radius; k++) {
          const xx = Math.max(padX0, Math.min(padX1, padX0 + k));
          sum += source.data[(srcRow + xx) * 4 + c];
        }
        for (let x = 0; x < bw; x++) {
          horizontal[(y * bw + x) * 4 + c] = sum / span;
          const addX = Math.min(padX1, padX0 + x + radius + 1);
          const dropX = Math.max(padX0, padX0 + x - radius);
          sum += source.data[(srcRow + addX) * 4 + c] - source.data[(srcRow + dropX) * 4 + c];
        }
      }
      for (let x = 0; x < bw; x++) {
        feather[y * bw + x] = mask.data[(srcRow + padX0 + x) * 4 + 3];
      }
    }
    const featherSpan = featherRadius * 2 + 1;
    for (let y = 0; y < bh; y++) {
      let sum = 0;
      for (let k = -featherRadius; k <= featherRadius; k++) {
        sum += feather[y * bw + Math.max(0, Math.min(bw - 1, k))];
      }
      for (let x = 0; x < bw; x++) {
        feathered[y * bw + x] = sum / featherSpan;
        sum += feather[y * bw + Math.min(bw - 1, x + featherRadius + 1)]
          - feather[y * bw + Math.max(0, x - featherRadius)];
      }
    }
    for (let x = 0; x < bw; x++) {
      let sum = 0;
      for (let k = -featherRadius; k <= featherRadius; k++) {
        sum += feathered[Math.max(0, Math.min(bh - 1, k)) * bw + x];
      }
      for (let y = 0; y < bh; y++) {
        const idx = y * bw + x;
        const blend = Math.min(1, sum / featherSpan / 255);
        sum += feathered[Math.min(bh - 1, y + featherRadius + 1) * bw + x]
          - feathered[Math.max(0, y - featherRadius) * bw + x];
        if (blend <= 0) { continue; }
        const docIdx = ((padY0 + y) * w + padX0 + x) * 4;
        for (let c = 0; c < 4; c++) {
          let blurSum = 0;
          for (let yy = Math.max(0, y - radius); yy <= Math.min(bh - 1, y + radius); yy++) {
            blurSum += horizontal[(yy * bw + x) * 4 + c];
          }
          const blurred = blurSum / (Math.min(bh - 1, y + radius) - Math.max(0, y - radius) + 1);
          out[docIdx + c] = source.data[docIdx + c] * (1 - blend) + blurred * blend;
        }
      }
    }
    return new ImageData(w, h, out, LengthMetricsUnit.PX);
  }
}
