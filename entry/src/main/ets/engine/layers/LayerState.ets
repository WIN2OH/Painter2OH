import { image } from '@kit.ImageKit';

/** 顺序始终为底到顶；ID 不随排序、撤销或新建文档复用。 */
@ObservedV2
export class PaintLayer {
  private static nextId: number = 1;
  readonly id: number = PaintLayer.nextId++;
  @Trace visible: boolean = true;
  @Trace thumb: image.PixelMap | null = null;

  replaceThumb(next: image.PixelMap | null): void {
    const old = this.thumb;
    this.thumb = next;
    if (old !== null) {
      old.release().catch(() => {});
    }
  }
}

@ObservedV2
export class PaintLayers {
  @Trace open: boolean = false;
  /** 背景颜色对话框开关（纯 UI，不参与文档历史，重置文档时保留） */
  @Trace bgColorOpen: boolean = false;
  @Trace items: PaintLayer[] = [new PaintLayer()];
  @Trace activeId: number = this.items[0].id;
  @Trace background: string = '#FFFFFF';
  @Trace backgroundVisible: boolean = true;

  indexOf(id: number): number {
    return this.items.findIndex((layer: PaintLayer): boolean => layer.id === id);
  }

  get activeIndex(): number {
    return Math.max(0, this.indexOf(this.activeId));
  }

  get active(): PaintLayer {
    return this.items[this.activeIndex];
  }

  reset(): void {
    this.items.forEach((layer: PaintLayer) => layer.replaceThumb(null));
    this.items = [new PaintLayer()];
    this.activeId = this.items[0].id;
    this.background = '#FFFFFF';
    this.backgroundVisible = true;
  }
}

export const layers: PaintLayers = new PaintLayers();
