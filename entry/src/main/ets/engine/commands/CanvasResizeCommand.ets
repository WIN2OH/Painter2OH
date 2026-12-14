/**
 * 画布尺寸命令（画布控制柄拖拽用）：可撤销/重做。
 * - apply：切换到新尺寸并清空选区（与图像属性一致）；
 * - revert：恢复旧尺寸；
 * 重绘链路（位图管线）：undo/redo 置 needsReplay → PaintCanvasArea.onHistoryChange
 * → DocumentBitmap.ensure()（尺寸变化重建空位图）→ replayAll 全量重放命令栈。
 * execute 时 Canvas.onAreaChange 同样走 ensure→replayAll（位图随组件尺寸重建并重放）。
 */
import { PaintCommand, history } from '../PaintCommand';
import { paint } from '../../model/PaintModel';
import { CanvasSizeStore } from '../persist/CanvasSizeStore';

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
    // 尺寸持久化跟随最新状态（undo/redo 都会经过 apply）
    CanvasSizeStore.save(undefined, this.newW, this.newH);
    if (history.undoStack.length > 0) {
      // redo 路径：全量重放重建位图（execute 路径由 onAreaChange 触发，不在此重复）
      history.needsReplay = true;
    }
  }

  revert(): void {
    paint.canvasW = this.oldW;
    paint.canvasH = this.oldH;
    paint.clearSelection();
    CanvasSizeStore.save(undefined, this.oldW, this.oldH);
    history.needsReplay = true;
  }
}
