/**
 * 画布尺寸命令（画布控制柄拖拽用）：可撤销/重做。
 * - apply：切换到新尺寸并清空选区（与图像属性一致）；
 * - revert：恢复旧尺寸；
 * 实际重绘由 PaintCanvasArea 的 Canvas.onAreaChange → replayAll 完成。
 */
import { PaintCommand } from '../PaintCommand';
import { paint } from '../../model/PaintModel';

export class CanvasResizeCommand extends PaintCommand {
  private readonly oldW: number;
  private readonly oldH: number;
  private readonly newW: number;
  private readonly newH: number;

  constructor(oldW: number, oldH: number, newW: number, newH: number) {
    super();
    this.oldW = oldW;
    this.oldH = oldH;
    this.newW = newW;
    this.newH = newH;
    this.label = 'resize-canvas';
  }

  apply(): void {
    paint.canvasW = this.newW;
    paint.canvasH = this.newH;
    paint.clearSelection();
  }

  revert(): void {
    paint.canvasW = this.oldW;
    paint.canvasH = this.oldH;
    paint.clearSelection();
  }
}
