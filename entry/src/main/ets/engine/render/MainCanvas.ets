/**
 * 屏幕主画布投递：把文档位图按当前缩放最近邻绘制到屏幕 Canvas。
 * 主画布不再执行任何矢量命令渲染（绘制逻辑全部在 engine/，本类即其显示出口）。
 * 放大时 1 位图像素 = zoom×density 屏幕像素方块（原版像素锯齿语义）；
 * 快照失败（像素访问不可用）时退回旧矢量直绘管线兜底。
 */
import { paint } from '../../model/PaintModel';
import { DocumentBitmap } from './DocumentBitmap';
import { layers } from '../layers/LayerState';
import { image } from '@kit.ImageKit';

export class MainCanvas {
  /** 屏幕主画布上下文（PaintCanvasArea 注入） */
  static screenCtx: CanvasRenderingContext2D | null = null;
  private static retained: image.PixelMap[] = [];

  /** Canvas drawImage may consume PixelMap asynchronously; retain a short frame window. */
  static retainForCanvas(pm: image.PixelMap): void {
    MainCanvas.retained.push(pm);
    while (MainCanvas.retained.length > 4) {
      const old = MainCanvas.retained.shift();
      if (old !== undefined) { old.release().catch(() => {}); }
    }
  }

  /** 重投屏幕：图层合成快照 → 最近邻 drawImage 拉伸到 W×zoom、H×zoom → 网格线装饰 */
  static refresh(): void {
    const ctx = MainCanvas.screenCtx;
    if (ctx === null) {
      return;
    }
    const w = DocumentBitmap.docW > 0 ? DocumentBitmap.docW : Math.max(1, Math.round(paint.document.canvasW));
    const h = DocumentBitmap.docH > 0 ? DocumentBitmap.docH : Math.max(1, Math.round(paint.document.canvasH));
    const z = paint.viewport.zoom / 100;
    ctx.setTransform(1, 0, 0, 1, 0, 0);
    ctx.imageSmoothingEnabled = false;
    ctx.clearRect(0, 0, w * z, h * z);
    const pm = DocumentBitmap.composite();
    if (pm !== null) {
      ctx.drawImage(pm, 0, 0, w * z, h * z);
      MainCanvas.retainForCanvas(pm);
      MainCanvas.drawGrid(ctx, w, h, z);
      return;
    }
    // 合成快照不可用时直接按层绘制；drawLayers 可能抛出（例如位图分配失败）。
    ctx.setTransform(z, 0, 0, z, 0, 0);
    try {
      if (layers.backgroundVisible) {
        ctx.fillStyle = layers.background;
        ctx.fillRect(0, 0, w, h);
      }
      DocumentBitmap.drawLayers(ctx, 0, layers.items.length);
    } catch (e) {
      // Keep the failed frame clear rather than showing stale pixels.
    }
    MainCanvas.drawGrid(ctx, w, h, z);
  }

  /** 网格线（查看菜单开关）：每 10 文档像素一条浅灰线；仅屏幕装饰，不进文档位图与导出 */
  private static drawGrid(ctx: CanvasRenderingContext2D, w: number, h: number, z: number): void {
    if (!paint.viewport.showGrid || 10 * z < 3) {
      return;
    }
    ctx.setTransform(1, 0, 0, 1, 0, 0);
    ctx.strokeStyle = 'rgba(0,0,0,0.12)';
    ctx.lineWidth = 1;
    ctx.beginPath();
    for (let x = 10; x < w; x += 10) {
      const sx = Math.round(x * z) + 0.5;
      if (sx >= w * z - 0.5) {
        break;
      }
      ctx.moveTo(sx, 0);
      ctx.lineTo(sx, h * z);
    }
    for (let y = 10; y < h; y += 10) {
      const sy = Math.round(y * z) + 0.5;
      if (sy >= h * z - 0.5) {
        break;
      }
      ctx.moveTo(0, sy);
      ctx.lineTo(w * z, sy);
    }
    ctx.stroke();
  }

  /** 预览全场景接管显示时调用，避免透明孔洞透出旧合成帧。 */
  static clear(): void {
    const ctx = MainCanvas.screenCtx;
    if (ctx === null) { return; }
    ctx.setTransform(1, 0, 0, 1, 0, 0);
    ctx.clearRect(0, 0, Math.max(1, paint.document.canvasW * paint.viewport.zoom / 100),
      Math.max(1, paint.document.canvasH * paint.viewport.zoom / 100));
  }

}
