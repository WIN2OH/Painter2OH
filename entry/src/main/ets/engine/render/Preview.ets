/**
 * 预览层渲染（位图显示管线，2026-12-14）：
 * 活跃笔画（ToolSession.preview）+ 浮动选区（SelectionFloat）先渲染到
 * **文档分辨率的离屏预览位图**（与 DocumentBitmap 同尺寸同坐标系），
 * 再经 transferToImageBitmap 最近邻投递到屏幕预览 Canvas。
 * 效果：编辑中笔画与提交后的像素外观在任何缩放下逐像素一致
 * （放大时同样呈现像素锯齿，对齐原版画图）；100% 时与旧矢量直绘等价。
 */
import { ToolSession } from '../PaintCommand';
import { StrokeRenderers } from './RendererRegistry';
import { drawSelectionOutline } from './SelectionOutline';
import { SelectionFloat } from '../selection/SelectionFloat';
import { paint } from '../../model/PaintModel';
import { display } from '@kit.ArkUI';

function previewDensity(): number {
  try {
    const d = display.getDefaultDisplaySync().densityPixels;
    return d > 0 ? d : 1;
  } catch (e) {
    return 1;
  }
}

export class Preview {
  /** 屏幕预览层上下文（PaintCanvasArea 注入） */
  static screenCtx: CanvasRenderingContext2D | null = null;
  private static off: OffscreenCanvas | null = null;
  private static ctx: OffscreenCanvasRenderingContext2D | null = null;
  private static density: number = 1;
  private static docW: number = 0;
  private static docH: number = 0;
  /** 与选择工具共用未提交的采样点，不逐帧写入可观察的选区模型。 */
  private static lasso: number[] | null = null;
  private static lassoPhase: number = 0;

  /** 正常拖动只描最后一段，画布缩放重绘时再从头描。 */
  static previewLasso(points: number[]): void {
    const sc = Preview.screenCtx;
    if (sc === null) {
      return;
    }
    if (Preview.lasso !== points) {
      Preview.lasso = points;
      Preview.render();
      return;
    }
    Preview.lassoPhase = drawSelectionOutline(sc, points, paint.zoom / 100, false,
      points.length - 4, Preview.lassoPhase);
  }

  static endLasso(): void {
    if (Preview.lasso !== null) {
      Preview.lasso = null;
      Preview.render();
    }
  }

  /** 确保预览位图与当前文档同尺寸（文档像素分辨率，与主位图一致） */
  private static ensure(): void {
    const w = Math.max(1, Math.round(paint.canvasW));
    const h = Math.max(1, Math.round(paint.canvasH));
    if (Preview.ctx !== null && Preview.docW === w && Preview.docH === h) {
      return;
    }
    const d = previewDensity();
    Preview.density = d;
    Preview.off = new OffscreenCanvas(w / d, h / d);
    Preview.ctx = Preview.off.getContext('2d', new RenderingContextSettings(true));
    Preview.ctx.imageSmoothingEnabled = false;
    Preview.ctx.setTransform(1 / d, 0, 0, 1 / d, 0, 0);
    Preview.docW = w;
    Preview.docH = h;
  }

  /** 清空预览位图并重绘当前预览笔画 + 浮动选区，然后投屏（含缩放） */
  static render(): void {
    const sc = Preview.screenCtx;
    if (sc === null) {
      return;
    }
    const z = paint.zoom / 100;
    sc.setTransform(1, 0, 0, 1, 0, 0);
    sc.clearRect(0, 0, paint.canvasW * z, paint.canvasH * z);
    if (Preview.lasso !== null && paint.selDrafting) {
      Preview.lassoPhase = drawSelectionOutline(sc, Preview.lasso, z, false);
      return;
    }
    Preview.ensure();
    const ctx = Preview.ctx;
    if (ctx === null) {
      return;
    }
    const w = Preview.docW;
    const h = Preview.docH;
    // 1) 文档分辨率重绘（AA 落在文档像素上，与提交后的位图内容同源）
    ctx.setTransform(1 / Preview.density, 0, 0, 1 / Preview.density, 0, 0);
    ctx.clearRect(0, 0, w, h);
    if (ToolSession.preview !== null) {
      StrokeRenderers.render(ctx, ToolSession.preview);
    }
    // 浮动选区内容改在屏幕层绘制（见下方 sc 分支），离屏位图上 drawImage 不落地
    // 2) 最近邻投屏（与主画布同一条像素管线）
    sc.imageSmoothingEnabled = false;
    try {
      sc.drawImage(ctx.transferToImageBitmap(), 0, 0, w * z, h * z);
    } catch (e) {
      // 兜底：transfer 不可用时退回 PixelMap 快照投递
      try {
        sc.drawImage(ctx.getPixelMap(0, 0, w / Preview.density, h / Preview.density), 0, 0, w * z, h * z);
      } catch (e2) {
      }
    }
    // 浮动选区：直接画在屏幕预览层（原位挖白 + 目标贴图）
    try {
      SelectionFloat.renderOnScreen(sc, z);
    } catch (e3) {
    }
  }

  /** 清空预览层（笔画已提交到主画布后调用） */
  static clear(): void {
    ToolSession.preview = null;
    Preview.render();
  }
}
