import { image } from '@kit.ImageKit';
import { history, PaintCommand } from '../PaintCommand';
import { DocumentBitmap } from '../render/DocumentBitmap';
import { finishLayerEditing } from '../tools/LayerEditing';
import { layers, PaintLayer } from './LayerState';
import { paint } from '../../model/PaintModel';

/** 元数据与像素分离：排序、显隐、删除不复制整张图。 */
class LayerLayout {
  items: PaintLayer[] = layers.items.slice();
  activeId: number = layers.activeId;
  background: string = layers.background;
  backgroundVisible: boolean = layers.backgroundVisible;
  visible: Map<number, boolean> = new Map<number, boolean>();

  constructor() {
    for (const item of this.items) { this.visible.set(item.id, item.visible); }
  }

  restore(): void {
    DocumentBitmap.ensure(this.items);
    for (const layer of layers.items) {
      if (!this.visible.has(layer.id) || this.items.indexOf(layer) < 0) { layer.replaceThumb(null); }
    }
    for (const layer of this.items) { layer.visible = this.visible.get(layer.id) ?? true; }
    layers.items = this.items.slice();
    layers.activeId = this.activeId;
    layers.background = this.background;
    layers.backgroundVisible = this.backgroundVisible;
    DocumentBitmap.bind(layers.activeId);
    paint.selection.clearSelection();
  }
}

/** 复制与合并只保存目标层当时的内容，源层后来被删除也能独立重放。 */
class LayerCommand extends PaintCommand {
  private readonly before: LayerLayout = new LayerLayout();
  private readonly after: LayerLayout;
  private readonly pixels: image.PixelMap | null;
  private readonly w: number = DocumentBitmap.docW;
  private readonly h: number = DocumentBitmap.docH;

  constructor(label: string, after: LayerLayout, pixels: image.PixelMap | null) {
    super();
    this.label = label;
    this.after = after;
    this.pixels = pixels;
  }

  apply(): void {
    this.after.restore();
    this.replayPixels();
  }

  replayPixels(): void {
    if (this.pixels === null) { return; }
    const ctx = DocumentBitmap.contextFor(this.after.activeId);
    if (ctx === null) { return; }
    ctx.clearRect(0, 0, DocumentBitmap.docW, DocumentBitmap.docH);
    ctx.drawImage(this.pixels, 0, 0, this.w, this.h);
    DocumentBitmap.invalidate(this.after.activeId);
  }

  revert(): void {
    this.before.restore();
    history.needsReplay = true;
  }
}

export class LayerActions {
  private static commit(label: string, next: LayerLayout, pixels: image.PixelMap | null = null): void {
    try {
      history.execute(new LayerCommand(label, next, pixels));
    } catch (e) {
      DocumentBitmap.failure();
    }
  }

  static select(id: number): void {
    if (layers.activeId === id || layers.indexOf(id) < 0) { return; }
    finishLayerEditing();
    layers.activeId = id;
    DocumentBitmap.bind(id);
    history.notify();
  }

  static add(): void {
    LayerActions.insert(layers.activeId, false);
  }

  static duplicate(id: number): void {
    LayerActions.insert(id, true);
  }

  private static insert(id: number, copy: boolean): void {
    const i = layers.indexOf(id);
    if (i < 0) { return; }
    finishLayerEditing();
    let pm: image.PixelMap | null = null;
    if (copy) {
      DocumentBitmap.bind(id);
      pm = DocumentBitmap.snapshot();
      DocumentBitmap.bind(layers.activeId);
      if (pm === null) { DocumentBitmap.failure(); return; }
    }
    const next = new LayerLayout();
    const layer = new PaintLayer();
    next.items.splice(i + 1, 0, layer);
    next.activeId = layer.id;
    next.visible.set(layer.id, true);
    LayerActions.commit(copy ? '复制层' : '创建新层', next, pm);
  }

  static toggle(id: number): void {
    const i = layers.indexOf(id);
    if (i < 0) { return; }
    finishLayerEditing();
    const next = new LayerLayout();
    next.visible.set(id, !next.items[i].visible);
    LayerActions.commit('图层显隐', next);
  }

  static move(id: number, index: number): void {
    const i = layers.indexOf(id);
    if (i < 0 || index < 0 || index >= layers.items.length || index === i) { return; }
    finishLayerEditing();
    const next = new LayerLayout();
    const moved = next.items.splice(i, 1)[0];
    next.items.splice(index, 0, moved);
    next.activeId = id;
    LayerActions.commit('移动图层', next);
  }

  static remove(id: number): void {
    const i = layers.indexOf(id);
    if (i < 0 || layers.items.length < 2) { return; }
    finishLayerEditing();
    const next = new LayerLayout();
    next.items.splice(i, 1);
    if (next.activeId === id) { next.activeId = next.items[Math.max(0, i - 1)].id; }
    LayerActions.commit('删除图层', next);
  }

  static merge(id: number): void {
    const i = layers.indexOf(id);
    if (i < 1 || !layers.items[i].visible || !layers.items[i - 1].visible) { return; }
    finishLayerEditing();
    const pm = DocumentBitmap.composite(i - 1, i + 1, false);
    if (pm === null) { DocumentBitmap.failure(); return; }
    const next = new LayerLayout();
    next.items.splice(i, 1);
    next.activeId = next.items[i - 1].id;
    LayerActions.commit('向下合并', next, pm);
  }

  static toggleBackground(): void {
    finishLayerEditing();
    const next = new LayerLayout();
    next.backgroundVisible = !next.backgroundVisible;
    LayerActions.commit('背景显隐', next);
  }

  static setBackground(color: string): void {
    if (color === layers.background && layers.backgroundVisible) { return; }
    finishLayerEditing();
    const next = new LayerLayout();
    next.background = color;
    next.backgroundVisible = true;
    LayerActions.commit('设置背景颜色', next);
  }
}
