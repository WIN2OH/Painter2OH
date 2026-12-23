/** 画布控制柄和图像属性共用的尺寸命令。 */
import { PaintCommand, history } from '../PaintCommand';
import { paint } from '../../model/PaintModel';
import { SelectionSnapshot } from '../selection/SelectionMask';
import { settleSelection } from '../selection/SelectionCommands';

export class CanvasResizeCommand extends PaintCommand {
  private readonly oldW: number;
  private readonly oldH: number;
  private readonly newW: number;
  private readonly newH: number;
  private readonly selectionBefore: SelectionSnapshot;

  constructor(oldW: number, oldH: number, newW: number, newH: number) {
    super();
    this.oldW = oldW;
    this.oldH = oldH;
    this.newW = newW;
    this.newH = newH;
    this.selectionBefore = SelectionSnapshot.capture();
    this.label = 'resize-canvas';
  }

  static applyProperties(w: number, h: number, unit: string, dpi: number): void {
    const d = dpi > 0 && !isNaN(dpi) ? dpi : 120;
    const scale = unit === 'in' ? d : (unit === 'cm' ? d / 2.54 : 1);
    const width = Math.max(1, Math.min(10000, Math.round(w * scale)));
    const height = Math.max(1, Math.min(10000, Math.round(h * scale)));
    paint.dpi = d;
    if (width !== paint.canvasW || height !== paint.canvasH) {
      settleSelection();
      history.execute(new CanvasResizeCommand(paint.canvasW, paint.canvasH, width, height));
    }
  }

  apply(): void {
    paint.applyImageSize(this.newW, this.newH);
    history.needsReplay = true;
  }

  revert(): void {
    paint.applyImageSize(this.oldW, this.oldH);
    this.selectionBefore.restore();
    history.needsReplay = true;
  }

  replayPixels(): void {
    // 位图已按当前尺寸创建，不能再用历史尺寸覆盖文档或偏好设置。
  }
}
