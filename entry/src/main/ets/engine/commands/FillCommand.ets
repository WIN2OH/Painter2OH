/**
 * 油漆桶填充命令：apply = 对当前画布像素洪水填充（种子点重放语义自洽）
 */
import { PaintCommand, RenderContext, history } from '../PaintCommand';
import { PixelOps } from '../ops/PixelOps';

export class FillCommand extends PaintCommand {
  readonly seedX: number;
  readonly seedY: number;
  readonly color: string;

  constructor(x: number, y: number, color: string) {
    super();
    this.seedX = x;
    this.seedY = y;
    this.color = color;
    this.label = 'fill';
  }

  apply(): void {
    const rc = RenderContext.instance;
    if (rc.ctx !== null) {
      PixelOps.floodFill(rc.ctx, rc.canvasW, rc.canvasH, this.seedX, this.seedY, this.color);
    }
  }

  revert(): void {
    history.needsReplay = true;
  }
}
