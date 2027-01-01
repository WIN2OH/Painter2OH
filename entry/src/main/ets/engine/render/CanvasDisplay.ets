import { history } from '../PaintCommand';
import { Preview } from './Preview';
import { DocumentBitmap } from './DocumentBitmap';
import { MainCanvas } from './MainCanvas';
import { replayLayers } from '../layers/LayerReplay';

export class CanvasDisplay {
  private settings: RenderingContextSettings = new RenderingContextSettings(true);
  readonly ctx: CanvasRenderingContext2D = new CanvasRenderingContext2D(this.settings);
  private previewSettings: RenderingContextSettings = new RenderingContextSettings(true);
  readonly previewCtx: CanvasRenderingContext2D = new CanvasRenderingContext2D(this.previewSettings);
  private historyListener: number = 0;

  detach(): void {
    history.unsubscribe(this.historyListener);
    if (MainCanvas.screenCtx === this.ctx) {
      MainCanvas.screenCtx = null;
      DocumentBitmap.ui = null;
    }
    if (Preview.screenCtx === this.previewCtx) {
      Preview.screenCtx = null;
    }
  }

  attach(ui: UIContext): void {
    // 位图显示管线：命令渲染进文档分辨率离屏位图（DocumentBitmap，经 RenderContext 注入），
    // 屏幕主画布/预览层只做最近邻位图投递（MainCanvas/Preview）——
    // 放大 = 像素锯齿（对齐原版 DIB 语义），100% 时与矢量直绘逐像素等价。
    MainCanvas.screenCtx = this.ctx;
    Preview.screenCtx = this.previewCtx;
    DocumentBitmap.ui = ui;
    this.historyListener = history.subscribe(() => this.onHistoryChange());
  }

  resized(): void {
    // 画布组件尺寸变化（缩放/文档尺寸）：文档位图未重建（纯缩放）则只重投屏幕；
    // 文档尺寸变化时 ensure 重建空位图 → 全量重放命令栈
    if (DocumentBitmap.ensure()) {
      this.replayAll();
    } else {
      MainCanvas.refresh();
      Preview.render();
    }
  }

  /** 历史变化：撤销/重做/新建/清空置 needsReplay 时全量重放文档位图；
   *  其余变化（execute/redo 增量命令已直接画进位图）只需重投屏幕 */
  private onHistoryChange(): void {
    if (history.needsReplay) {
      history.needsReplay = false;
      this.replayAll();
    } else {
      DocumentBitmap.updateThumbs();
      MainCanvas.refresh();
    }
  }

  /** 全量重放：清空文档位图并按序重放命令栈，重投屏幕与预览层（撤销/新建/文档尺寸变化） */
  replayAll(): void {
    replayLayers();
    DocumentBitmap.updateThumbs();
    MainCanvas.refresh();
    Preview.render();
  }
}
