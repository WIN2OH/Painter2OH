/**
 * 文档位图：文档分辨率的离屏画布（1 文档像素 = density 物理像素），命令的唯一渲染目标。
 *
 * 位图显示管线（对齐原版画图的 DIB 语义，2026-12-14）：
 * - 一切可撤销命令（笔画/填充/图片/文字/选区操作）都渲染进本文档位图，像素一经提交即为位图像素；
 * - 屏幕画布不再矢量重绘命令，只把位图快照按 zoom 最近邻投递（MainCanvas/Preview）：
 *   放大 = 硬像素锯齿（1 源像素 = zoom×density 屏幕像素方块），缩小 = 最近邻采样，
 *   100% 时与旧矢量直绘逐像素等价（同 density、同抗锯齿）；
 * - 渲染上下文（RenderContext.instance.ctx）恒指向本位图：命令增量执行与全量重放
 *   落在同一坐标系（文档像素 = vp），与缩放完全解耦——撤销重放不再随 zoom 变化。
 */
import { image } from '@kit.ImageKit';
import { display } from '@kit.ArkUI';
import { paint } from '../../model/PaintModel';
import { RenderContext } from '../PaintCommand';

/** 屏幕密度（vp → px 系数）；位图物理尺寸 = 文档像素 × 密度（读取失败兜底 1） */
export function screenDensity(): number {
  try {
    const d = display.getDefaultDisplaySync().densityPixels;
    return d > 0 ? d : 1;
  } catch (e) {
    return 1;
  }
}

export class DocumentBitmap {
  static off: OffscreenCanvas | null = null;
  static ctx: OffscreenCanvasRenderingContext2D | null = null;
  static density: number = 1;
  static docW: number = 0;
  static docH: number = 0;

  /**
   * 确保位图存在且与当前文档尺寸一致。
   * 返回 true = 位图（重）建（内容已清空，调用方需全量重放命令栈）；
   * 返回 false = 沿用现有位图（缩放变化只需重投屏幕，无需重放）。
   * 同时把 RenderContext.instance.ctx 指向本位图（命令渲染统一入口，
   * 也顺带恢复导出等流程临时换走的上下文）。
   */
  static ensure(): boolean {
    const w = Math.max(1, Math.round(paint.canvasW));
    const h = Math.max(1, Math.round(paint.canvasH));
    if (DocumentBitmap.ctx !== null && DocumentBitmap.docW === w && DocumentBitmap.docH === h) {
      RenderContext.instance.ctx = DocumentBitmap.ctx;
      return false;
    }
    const d = screenDensity();
    DocumentBitmap.density = d;
    DocumentBitmap.off = new OffscreenCanvas(w / d, h / d);
    DocumentBitmap.ctx = DocumentBitmap.off.getContext('2d', new RenderingContextSettings(true));
    DocumentBitmap.ctx.imageSmoothingEnabled = false;
    // 文档像素坐标 → 位图物理像素：1 文档像素 = 1/d vp = 1 物理像素 × d 采样（保留密度级 AA）
    DocumentBitmap.ctx.setTransform(1 / d, 0, 0, 1 / d, 0, 0);
    DocumentBitmap.docW = w;
    DocumentBitmap.docH = h;
    RenderContext.instance.ctx = DocumentBitmap.ctx;
    return true;
  }

  /**
   * 当前位图快照（严格文档像素 1:1；画布未画区域为透明——白底由显示组件/导出层负责）。
   * getPixelMap 忽略当前变换（vp 原生坐标），与 CanvasExporter 的既有用法一致。
   * 每次调用生成新 PixelMap（内存拷贝）；调用频率 = 历史/缩放变化次数，非逐帧。
   */
  static snapshot(): image.PixelMap | null {
    const ctx = DocumentBitmap.ctx;
    if (ctx === null) {
      return null;
    }
    try {
      return ctx.getPixelMap(0, 0, DocumentBitmap.docW / DocumentBitmap.density,
        DocumentBitmap.docH / DocumentBitmap.density);
    } catch (e) {
      return null;
    }
  }
}
