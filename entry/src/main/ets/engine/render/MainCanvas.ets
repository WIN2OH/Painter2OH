/**
 * 屏幕主画布投递：把文档位图按当前缩放最近邻绘制到屏幕 Canvas。
 * 主画布不再执行任何矢量命令渲染（绘制逻辑全部在 engine/，本类即其显示出口）。
 * 放大时 1 位图像素 = zoom×density 屏幕像素方块（原版像素锯齿语义）；
 * 快照失败（像素访问不可用）时退回旧矢量直绘管线兜底。
 */
import { paint } from '../../model/PaintModel';
import { history, PaintCommand, RenderContext } from '../PaintCommand';
import { DocumentBitmap } from './DocumentBitmap';

export class MainCanvas {
  /** 屏幕主画布上下文（PaintCanvasArea 注入） */
  static screenCtx: CanvasRenderingContext2D | null = null;

  /** 重投屏幕：文档位图快照 → 最近邻 drawImage 拉伸到 W×zoom、H×zoom */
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
    const pm = DocumentBitmap.snapshot();
    if (pm !== null) {
      ctx.drawImage(pm, 0, 0, w * z, h * z);
      return;
    }
    // 兜底：快照不可用时按旧管线矢量直绘（z 变换下重放命令栈），保证内容不丢
    ctx.setTransform(z, 0, 0, z, 0, 0);
    const saved = RenderContext.instance.ctx;
    RenderContext.instance.ctx = ctx;
    for (const cmd of history.undoStack) {
      (cmd as PaintCommand).replayPixels();
    }
    RenderContext.instance.ctx = saved;
  }
}
