import { image } from '@kit.ImageKit';
import { display, UIContext } from '@kit.ArkUI';
import { paint } from '../../model/PaintModel';
import { RenderContext } from '../PaintCommand';
import { layers, PaintLayer } from '../layers/LayerState';
import { toast } from '../export/Feedback';

export function screenDensity(): number {
  try {
    const d = display.getDefaultDisplaySync().densityPixels;
    return d > 0 ? d : 1;
  } catch (e) {
    return 1;
  }
}

/** 每个绘图层一张透明位图。绘图坐标用文档像素，原生像素访问 API 用 vp。 */
class LayerSurface {
  readonly canvas: OffscreenCanvas;
  readonly ctx: OffscreenCanvasRenderingContext2D;
  dirty: boolean = true;

  constructor(w: number, h: number, d: number) {
    this.canvas = new OffscreenCanvas(w / d, h / d);
    this.ctx = this.canvas.getContext('2d', new RenderingContextSettings(true));
    this.ctx.imageSmoothingEnabled = false;
    this.ctx.setTransform(1 / d, 0, 0, 1 / d, 0, 0);
  }
}

export class DocumentBitmap {
  private static surfaces: Map<number, LayerSurface> = new Map<number, LayerSurface>();
  static ctx: OffscreenCanvasRenderingContext2D | null = null;
  static density: number = 1;
  static docW: number = 0;
  static docH: number = 0;
  static ui: UIContext | null = null;

  static failure(): void {
    if (DocumentBitmap.ui !== null) {
      toast(DocumentBitmap.ui, '无法处理图层，请减小画布尺寸或减少图层。');
    }
  }

  static contextFor(id: number): OffscreenCanvasRenderingContext2D | null {
    return DocumentBitmap.surfaces.get(id)?.ctx ?? null;
  }

  static bind(id: number): void {
    DocumentBitmap.ctx = DocumentBitmap.contextFor(id);
    RenderContext.instance.ctx = DocumentBitmap.ctx;
  }

  static invalidate(id: number): void {
    const surface = DocumentBitmap.surfaces.get(id);
    if (surface !== undefined) { surface.dirty = true; }
  }

  /** 先分配，全部成功才替换；图层增删不重建其余位图。 */
  static ensure(items: PaintLayer[] = layers.items): boolean {
    const w = Math.max(1, Math.round(paint.document.canvasW));
    const h = Math.max(1, Math.round(paint.document.canvasH));
    const resized = DocumentBitmap.docW !== w || DocumentBitmap.docH !== h;
    const d = resized ? screenDensity() : DocumentBitmap.density;
    const next = new Map<number, LayerSurface>();
    let created = false;
    for (const layer of items) {
      let surface = resized ? undefined : DocumentBitmap.surfaces.get(layer.id);
      if (surface === undefined) {
        surface = new LayerSurface(w, h, d);
        created = true;
      }
      next.set(layer.id, surface);
    }
    DocumentBitmap.surfaces = next;
    DocumentBitmap.density = d;
    DocumentBitmap.docW = w;
    DocumentBitmap.docH = h;
    DocumentBitmap.bind(layers.activeId);
    return created;
  }

  static snapshot(): image.PixelMap | null {
    try {
      return DocumentBitmap.ctx?.getPixelMap(0, 0, DocumentBitmap.docW / DocumentBitmap.density,
        DocumentBitmap.docH / DocumentBitmap.density) ?? null;
    } catch (e) {
      return null;
    }
  }

  /** 只生成小缩略图，不在历史或面板保存全尺寸副本。 */
  static updateThumbs(): void {
    const d = DocumentBitmap.density;
    const w = DocumentBitmap.docW;
    const h = DocumentBitmap.docH;
    const scale = Math.min(1, 160 / Math.max(w, h));
    const tw = Math.max(1, Math.round(w * scale));
    const th = Math.max(1, Math.round(h * scale));
    for (const layer of layers.items) {
      const surface = DocumentBitmap.surfaces.get(layer.id);
      if (surface === undefined || !surface.dirty) { continue; }
      try {
        const small = new LayerSurface(tw, th, d);
        const src = surface.ctx.getPixelMap(0, 0, w / d, h / d);
        try {
          small.ctx.imageSmoothingEnabled = true;
          small.ctx.drawImage(src, 0, 0, tw, th);
          layer.replaceThumb(small.ctx.getPixelMap(0, 0, tw / d, th / d));
          surface.dirty = false;
        } finally {
          src.release().catch(() => {});
        }
      } catch (e) {
        // 缩略图失败保留上次的图，下次刷新重试，不阻塞绘制。
      }
    }
  }

  /** 绘制半开区间，不包含背景，供预览与向下合并复用。 */
  static drawLayers(ctx: CanvasRenderer, from: number, to: number): void {
    const w = DocumentBitmap.docW;
    const h = DocumentBitmap.docH;
    const d = DocumentBitmap.density;
    for (let i = from; i < to; i++) {
      const layer = layers.items[i];
      if (!layer.visible) { continue; }
      const source = DocumentBitmap.contextFor(layer.id);
      if (source === null) { throw new Error('Missing layer bitmap'); }
      const pm = source.getPixelMap(0, 0, w / d, h / d);
      try {
        ctx.drawImage(pm, 0, 0, w, h);
      } finally {
        pm.release().catch(() => {});
      }
    }
  }

  static composite(from: number = 0, to: number = layers.items.length,
    background: boolean = true): image.PixelMap | null {
    try {
      const w = DocumentBitmap.docW;
      const h = DocumentBitmap.docH;
      const d = DocumentBitmap.density;
      const target = new LayerSurface(w, h, d);
      if (background && layers.backgroundVisible) {
        target.ctx.fillStyle = layers.background;
        target.ctx.fillRect(0, 0, w, h);
      }
      DocumentBitmap.drawLayers(target.ctx, from, to);
      return target.ctx.getPixelMap(0, 0, w / d, h / d);
    } catch (e) {
      return null;
    }
  }
}
