/** 画布控制柄和图像属性共用的尺寸操作，不缩放原图。 */
import { history } from '../PaintCommand';
import { paint } from '../../model/PaintModel';
import { settleSelection } from '../selection/SelectionCommands';
import { DocumentBitmap } from '../render/DocumentBitmap';
import { layers } from '../layers/LayerState';
import { LengthMetricsUnit } from '@kit.ArkUI';
import { DocumentTransformCommand } from './DocumentTransformCommand';

export class CanvasResizeCommand {
  /** dx/dy 是旧图原点在新画布中的文档像素坐标。 */
  static resize(newW: number, newH: number, dx: number = 0, dy: number = 0): void {
    const oldW = paint.document.canvasW;
    const oldH = paint.document.canvasH;
    if (newW === oldW && newH === oldH) { return; }
    settleSelection();
    const ids: number[] = [];
    const pixels: ImageData[] = [];
    const d = DocumentBitmap.density;
    const x = Math.max(0, -dx);
    const y = Math.max(0, -dy);
    const w = Math.min(oldW - x, newW - x - dx);
    const h = Math.min(oldH - y, newH - y - dy);
    try {
      for (const layer of layers.items) {
        const ctx = DocumentBitmap.contextFor(layer.id);
        if (ctx === null) { DocumentBitmap.failure(); return; }
        // 只有 getImageData 的入参用 vp；返回的 RGBA、行宽和偏移均为文档像素。
        const src = ctx.getImageData(0, 0, oldW / d, oldH / d);
        if (src.width !== oldW || src.height !== oldH) { DocumentBitmap.failure(); return; }
        const data = new Uint8ClampedArray(newW * newH * 4);
        for (let row = y; row < y + h; row++) {
          const from = (row * oldW + x) * 4;
          const to = ((row + dy) * newW + x + dx) * 4;
          data.set(src.data.subarray(from, from + w * 4), to);
        }
        pixels.push(new ImageData(newW, newH, data, LengthMetricsUnit.PX));
        ids.push(layer.id);
      }
    } catch (e) {
      DocumentBitmap.failure();
      return;
    }
    // 整图变换作为重放起点，撤销后续笔画时仍保留本次裁剪和位移。
    history.execute(new DocumentTransformCommand(ids, pixels, oldW, oldH, newW, newH, 'resize-canvas'));
  }

  static applyProperties(w: number, h: number, unit: string, dpi: number): void {
    const d = dpi > 0 && !isNaN(dpi) ? dpi : 120;
    const scale = unit === 'in' ? d : (unit === 'cm' ? d / 2.54 : 1);
    const width = Math.max(1, Math.min(10000, Math.round(w * scale)));
    const height = Math.max(1, Math.min(10000, Math.round(h * scale)));
    paint.document.dpi = d;
    CanvasResizeCommand.resize(width, height);
  }
}
