/**
 * 油漆桶填充命令：apply = 对当前画布像素洪水填充（种子点重放语义自洽）
 */
import { PaintCommand, RenderContext, history } from '../PaintCommand';
import { PixelOps } from '../ops/PixelOps';

export class FillCommand extends PaintCommand {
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

  apply(): void {
    const rc = RenderContext.instance;
    if (rc.ctx !== null) {
      PixelOps.floodFill(rc.ctx, rc.canvasW, rc.canvasH, this.seedX, this.seedY, this.color, this.tolerance);
    }
  }

  revert(): void {
    history.needsReplay = true;
  }
}
