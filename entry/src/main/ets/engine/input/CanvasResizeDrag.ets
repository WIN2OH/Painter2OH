import { paint } from '../../model/PaintModel';
import { ToolEvent } from '../tools/ToolRegistry';
import { CanvasResizeCommand } from '../commands/CanvasResizeCommand';
import { HandleGeometry } from './HandleGeometry';

@ObservedV2
export class CanvasResizeDrag {
  @Trace active: boolean = false;
  @Trace targetW: number = 0;
  @Trace targetH: number = 0;
  private bounds: HandleGeometry = new HandleGeometry();

  begin(ev: ToolEvent): boolean {
    return this.beginAt(ev, 0);
  }

  beginAt(ev: ToolEvent, gap: number): boolean {
    if (paint.selection.active || paint.textEditing) { return false; }
    const index = HandleGeometry.hit(ev, 0, 0, paint.canvasW, paint.canvasH, 1000 / paint.zoom, gap);
    if (index < 0) { return false; }
    this.bounds.begin(index, ev, paint.canvasW, paint.canvasH);
    this.targetW = paint.canvasW;
    this.targetH = paint.canvasH;
    this.active = true;
    return true;
  }

  update(ev: ToolEvent): void {
    this.targetW = Math.max(10, Math.min(10000, Math.round(this.bounds.widthAt(ev))));
    this.targetH = Math.max(10, Math.min(10000, Math.round(this.bounds.heightAt(ev))));
  }

  offsetX(): number { return -this.bounds.shiftX(this.targetW) * paint.zoom / 100; }
  offsetY(): number { return -this.bounds.shiftY(this.targetH) * paint.zoom / 100; }

  finish(): void {
    if (!this.active) { return; }
    this.active = false;
    CanvasResizeCommand.resize(this.targetW, this.targetH,
      this.bounds.shiftX(this.targetW), this.bounds.shiftY(this.targetH));
  }
}
