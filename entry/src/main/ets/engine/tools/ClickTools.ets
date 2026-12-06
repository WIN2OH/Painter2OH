/**
 * 单击类工具：油漆桶填充 / 取色器
 */
import { ToolEvent, ToolHandler } from './ToolRegistry';
import { history, RenderContext } from '../PaintCommand';
import { FillCommand } from '../commands/FillCommand';
import { PixelOps } from '../ops/PixelOps';
import { paint } from '../../model/PaintModel';

export class FillTool extends ToolHandler {
  onClick(ev: ToolEvent): void {
    history.execute(new FillCommand(ev.x, ev.y, paint.color1, paint.fillTolerance));
  }
}

export class PickerTool extends ToolHandler {
  onClick(ev: ToolEvent): void {
    const rc = RenderContext.instance;
    if (rc.ctx === null) {
      return;
    }
    const c = PixelOps.pickColor(rc.ctx, rc.canvasW, rc.canvasH, ev.x, ev.y);
    if (c !== '') {
      paint.color1 = c;
      paint.activeColor = 1;
    }
  }
}
