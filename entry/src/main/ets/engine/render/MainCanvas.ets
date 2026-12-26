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
import { themeMode } from '../theme/ThemeMode';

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

  static drawChecker(ctx: CanvasRenderingContext2D, w: number, h: number, zoom: number): void {
    const cell = 8;
    // 深色主题用深灰棋盘，浅色用白/浅灰（Canvas 只认字符串色值，取主题镜像）
    const light = themeMode.dark ? '#3A3A3A' : '#FFFFFF';
    const dark = themeMode.dark ? '#2A2A2A' : '#E5E5E5';
    ctx.save();
    ctx.setTransform(zoom, 0, 0, zoom, 0, 0);
    ctx.fillStyle = light;
    ctx.fillRect(0, 0, w, h);
    ctx.fillStyle = dark;
    for (let y = 0; y < h; y += cell) {
      for (let x = 0; x < w; x += cell) {
        if ((Math.floor(x / cell) + Math.floor(y / cell)) % 2 === 0) {
          ctx.fillRect(x, y, Math.min(cell, w - x), Math.min(cell, h - y));
        }
      }
    }
    ctx.restore();
  }

  /** 重投屏幕：图层合成快照 → 最近邻 drawImage 拉伸到 W×zoom、H×zoom */
  static refresh(): void {
    const ctx = MainCanvas.screenCtx;
    if (ctx === null) {
      return;
    }
    const w = DocumentBitmap.docW > 0 ? DocumentBitmap.docW : Math.max(1, Math.round(paint.canvasW));
    const h = DocumentBitmap.docH > 0 ? DocumentBitmap.docH : Math.max(1, Math.round(paint.canvasH));
    const z = paint.zoom / 100;
    ctx.setTransform(1, 0, 0, 1, 0, 0);
    ctx.imageSmoothingEnabled = false;
    ctx.clearRect(0, 0, w * z, h * z);
    if (!layers.backgroundVisible) { MainCanvas.drawChecker(ctx, w, h, z); }
    const pm = DocumentBitmap.composite();
    if (pm !== null) {
      ctx.drawImage(pm, 0, 0, w * z, h * z);
      MainCanvas.retainForCanvas(pm);
      return;
    }
    // 合成快照不可用时直接按层绘制；drawLayers 可能抛出（例如位图分配失败）。
    ctx.setTransform(z, 0, 0, z, 0, 0);
    try {
      if (layers.backgroundVisible) {
        ctx.fillStyle = layers.background;
        ctx.fillRect(0, 0, w, h);
      } else {
        MainCanvas.drawChecker(ctx, w, h, z);
      }
      DocumentBitmap.drawLayers(ctx, 0, layers.items.length);
    } catch (e) {
      // Keep the failed frame clear rather than showing stale pixels.
    }
  }

  /** 预览全场景接管显示时调用，避免透明孔洞透出旧合成帧。 */
  static clear(): void {
    const ctx = MainCanvas.screenCtx;
    if (ctx === null) { return; }
    ctx.setTransform(1, 0, 0, 1, 0, 0);
    ctx.clearRect(0, 0, Math.max(1, paint.canvasW * paint.zoom / 100),
      Math.max(1, paint.canvasH * paint.zoom / 100));
  }

}
