/** 放大镜：鼠标左键放大 25%、右键缩小 25%；触摸没有右键，只放大。 */
import { paint } from '../../model/PaintModel';
import { ToolEvent, ToolHandler } from './ToolRegistry';

export class MagnifierTool extends ToolHandler {
  private static readonly STEP: number = 25;

  /** 只读工具：隐藏图层上也允许缩放查看。 */
  needsEditableLayer(): boolean {
    return false;
  }

  isClickType(): boolean {
    return true;
  }

  onClick(ev: ToolEvent): void {
    paint.viewport.zoomBy(ev.secondary ? -MagnifierTool.STEP : MagnifierTool.STEP);
  }
}
