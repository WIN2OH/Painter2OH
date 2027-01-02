/**
 * 单击类工具：油漆桶填充 / 取色器
 */
import { ToolEvent, ToolHandler } from './ToolRegistry';
import { history, RenderContext } from '../PaintCommand';
import { FillCommand } from '../commands/FillCommand';
import { PixelOps } from '../ops/PixelOps';
import { paint } from '../../model/PaintModel';
import { canEditLayer } from './LayerEditing';

export class FillTool extends ToolHandler {
  isClickType(): boolean {
    return true;
  }

  onClick(ev: ToolEvent): void {
    if (!canEditLayer()) { return; }
    // 左键用活动颜色，右键用另一个颜色
    history.execute(new FillCommand(ev.x, ev.y, paint.primaryColor(ev.secondary), paint.fillTolerance));
  }
}

export class PickerTool extends ToolHandler {
  isClickType(): boolean {
    return true;
  }

  onClick(ev: ToolEvent): void {
    const rc = RenderContext.instance;
    if (rc.ctx === null) {
      return;
    }
    const c = PixelOps.pickCompositeColor(paint.document.canvasW, paint.document.canvasH, ev.x, ev.y);
    if (c === '') {
      return;
    }
    if (ev.secondary) {
      // 右键取色写入另一个颜色（不改活动色）
      paint.setAlternateColor(c);
    } else {
      paint.setActiveColor(c);
    }
  }
}
