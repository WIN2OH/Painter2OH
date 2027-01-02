/**
 * 油漆桶填充命令：apply = 对当前画布像素洪水填充（种子点重放语义自洽）
 */
import { RenderContext, history } from '../PaintCommand';
import { LayerPixelCommand } from '../layers/LayerPixelCommand';
import { PixelOps } from '../ops/PixelOps';
import { paint } from '../../model/PaintModel';

export class FillCommand extends LayerPixelCommand {
  readonly seedX: number;
  readonly seedY: number;
  readonly color: string;
  /** 填充宽容度 0-100（重放语义自洽：记录当时滑条值） */
  readonly tolerance: number;

  constructor(x: number, y: number, color: string, tolerance: number) {
    super();
    this.seedX = x;
    this.seedY = y;
    this.color = color;
    this.tolerance = tolerance;
    this.label = 'fill';
  }

  paintPixels(): void {
    const rc = RenderContext.instance;
    if (rc.ctx !== null) {
      // 画布尺寸直读模型（RenderContext.canvasW 从不维护、恒为初值 1024×768 的历史遗留坑）
      PixelOps.floodFill(rc.ctx, paint.document.canvasW, paint.document.canvasH, this.seedX, this.seedY, this.color, this.tolerance);
    }
  }

  revert(): void {
    history.needsReplay = true;
  }
}
