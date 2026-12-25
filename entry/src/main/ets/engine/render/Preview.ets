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
import { DocumentBitmap } from './DocumentBitmap';
import { layers } from '../layers/LayerState';
import { MainCanvas } from './MainCanvas';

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
  /** True while this transparent Canvas displays a complete replacement scene. */
  private static replacesMain: boolean = false;
  /** 橡皮预览用的「当前层副本」位图（本层像素 + 擦除结果） */
  private static scratch: OffscreenCanvas | null = null;
  private static scratchCtx: OffscreenCanvasRenderingContext2D | null = null;
  private static scratchW: number = 0;
  private static scratchH: number = 0;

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
      if (Preview.replacesMain) {
        Preview.replacesMain = false;
        MainCanvas.refresh();
      }
      Preview.lassoPhase = drawSelectionOutline(sc, Preview.lasso, z, false);
      return;
    }
    const hasCanvasPreview = ToolSession.preview !== null || SelectionFloat.active;
    if (!hasCanvasPreview) {
      if (Preview.replacesMain) {
        Preview.replacesMain = false;
        MainCanvas.refresh();
      }
      return;
    }
    if (!Preview.replacesMain) {
      Preview.replacesMain = true;
      MainCanvas.clear();
    }
    Preview.ensure();
    const ctx = Preview.ctx;
    if (ctx === null) {
      return;
    }
    const w = Preview.docW;
    const h = Preview.docH;
    // 1) 文档分辨率重绘预览笔画（AA 落在文档像素上）。
    ctx.setTransform(1 / Preview.density, 0, 0, 1 / Preview.density, 0, 0);
    ctx.clearRect(0, 0, w, h);
    // 2) 在屏幕目标上按真实堆叠顺序重建整个场景。destination-out 橡皮
    //    因而作用于当前层已画内容，而不是一张透明的独立预览位图。
    sc.setTransform(z, 0, 0, z, 0, 0);
    try {
      if (layers.backgroundVisible) {
        sc.fillStyle = layers.background;
        sc.fillRect(0, 0, w, h);
      } else {
        // 透明背景：预览接管主画布后必须自己铺棋盘格，否则编辑中画布会变成"真透明"
        MainCanvas.drawChecker(sc, w, h, z);
      }
      const activeIndex = layers.activeIndex;
      DocumentBitmap.drawLayers(sc, 0, activeIndex);
      if (layers.active.visible) {
        const eraserPreview = ToolSession.preview !== null && ToolSession.preview.style === 'eraser';
    if (eraserPreview) {
      // 橡皮必须擦在「本层副本」上再合成：直接擦屏幕会把下面的层一起挖掉。
      try {
        Preview.renderErasedLayer(sc, w, h);
      } catch (err) {
        // 橡皮预览失败时保持上一帧，不影响提交路径
      }
        } else {
          const active = DocumentBitmap.snapshot();
          if (active !== null) {
            try {
              sc.drawImage(active, 0, 0, w, h);
            } finally {
              active.release().catch(() => {});
            }
          }
        }
        if (!eraserPreview && ToolSession.preview !== null) {
          StrokeRenderers.render(ctx, ToolSession.preview);
          sc.imageSmoothingEnabled = false;
          try {
            sc.drawImage(ctx.transferToImageBitmap(), 0, 0, w, h);
          } catch (e) {
            try {
              const frame = ctx.getPixelMap(0, 0, w / Preview.density, h / Preview.density);
              try { sc.drawImage(frame, 0, 0, w, h); } finally { frame.release().catch(() => {}); }
            } catch (e2) {
            }
          }
        }
        if (SelectionFloat.active) {
          SelectionFloat.renderOnScreen(sc, z);
        }
      }
      DocumentBitmap.drawLayers(sc, activeIndex + 1, layers.items.length);
    } catch (e) {
      // Clear failed partial composition; next render can retry once layer surfaces recover.
      sc.setTransform(1, 0, 0, 1, 0, 0);
      sc.clearRect(0, 0, w * z, h * z);
    }
    sc.setTransform(1, 0, 0, 1, 0, 0);
  }

  /** 清空预览层（笔画已提交到主画布后调用） */
  private static ensureScratch(w: number, h: number): void {
    const d = Preview.density;
    if (Preview.scratchCtx !== null && Preview.scratchW === w && Preview.scratchH === h) {
      return;
    }
    Preview.scratch = new OffscreenCanvas(w / d, h / d);
    Preview.scratchCtx = Preview.scratch.getContext('2d', new RenderingContextSettings(true));
    Preview.scratchCtx.imageSmoothingEnabled = false;
    Preview.scratchW = w;
    Preview.scratchH = h;
  }

  private static renderErasedLayer(sc: CanvasRenderingContext2D, w: number, h: number): void {
    const stroke = ToolSession.preview;
    const src = DocumentBitmap.contextFor(layers.activeId);
    if (stroke === null || src === null) {
      return;
    }
    const d = Preview.density;
    Preview.ensureScratch(w, h);
    const sctx = Preview.scratchCtx;
    if (sctx === null) {
      return;
    }
    sctx.setTransform(1 / d, 0, 0, 1 / d, 0, 0);
    sctx.clearRect(0, 0, w, h);
    try {
      const pm = src.getPixelMap(0, 0, w / d, h / d);
      try {
        sctx.drawImage(pm, 0, 0, w, h);
      } finally {
        pm.release().catch(() => {});
      }
    } catch (e) {
      return;
    }
    StrokeRenderers.render(sctx, stroke);
    sc.imageSmoothingEnabled = false;
    try {
      sc.drawImage(sctx.transferToImageBitmap(), 0, 0, w, h);
    } catch (e) {
      try {
        const frame = sctx.getPixelMap(0, 0, w / d, h / d);
        try {
          sc.drawImage(frame, 0, 0, w, h);
        } finally {
          frame.release().catch(() => {});
        }
      } catch (e2) {
      }
    }
  }

  static clear(): void {
    ToolSession.preview = null;
    Preview.render();
  }
}
