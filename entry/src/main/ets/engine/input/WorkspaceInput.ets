import { paint } from '../../model/PaintModel';
import { PaintTool } from '../../model/PaintTypes';
import { ToolRegistry, ToolEvent } from '../tools/ToolRegistry';
import { shapeTool } from '../tools/AllTools';
import { SelectionFloat } from '../selection/SelectionFloat';
import { SelectionMask } from '../selection/SelectionMask';
import { deselect } from '../selection/SelectionCommands';
import { CanvasResizeDrag } from './CanvasResizeDrag';

export function canvasOrigin(view: number, content: number, offset: number, pad: number): number {
  const spare = view - content;
  return pad + (spare >= 0 ? spare / 2 : -offset);
}

export class WorkspaceInput {
  private resize: CanvasResizeDrag;
  private scroller: Scroller;
  private pad: number;
  private outsideSelectionDrag: boolean = false;
  private last: ToolEvent = new ToolEvent(0, 0);

  constructor(resize: CanvasResizeDrag, scroller: Scroller, pad: number) {
    this.resize = resize;
    this.scroller = scroller;
    this.pad = pad;
  }

  private viewportPoint(x: number, y: number): ToolEvent {
    const offset = this.scroller.currentOffset();
    const z = paint.viewport.zoom / 100;
    const left = canvasOrigin(paint.viewport.width, paint.document.canvasW * z + 2 * this.pad, offset.xOffset, this.pad);
    const top = canvasOrigin(paint.viewport.height, paint.document.canvasH * z + 2 * this.pad, offset.yOffset, this.pad);
    return new ToolEvent((x - left) / z, (y - top) / z);
  }

  private outsideCanvas(ev: ToolEvent): boolean {
    return ev.x < 0 || ev.y < 0 || ev.x >= paint.document.canvasW || ev.y >= paint.document.canvasH;
  }

  private centeredPoint(x: number, y: number): ToolEvent {
    const z = paint.viewport.zoom / 100;
    return new ToolEvent((x - paint.viewport.width / 2) / z + paint.document.canvasW / 2,
      (y - paint.viewport.height / 2) / z + paint.document.canvasH / 2);
  }

  touch(e: TouchEvent): void {
    if (e.type === TouchType.Up || e.type === TouchType.Cancel) {
      if (this.outsideSelectionDrag) {
        this.outsideSelectionDrag = false;
        ToolRegistry.handlerOf(PaintTool.Select).onUp(this.last);
      } else {
        this.resize.finish();
      }
      return;
    }
    const t = e.touches[0];
    if (!t) { return; }
    if (e.type === TouchType.Down) {
      if (paint.shapeEditing && this.outsideCanvas(this.viewportPoint(t.x, t.y))) {
        shapeTool.edit.commit();
        return;
      }
      if (SelectionFloat.active && paint.tool === PaintTool.Select && !paint.selection.moving) {
        this.last = this.viewportPoint(t.x, t.y);
        if (this.outsideCanvas(this.last) && SelectionMask.contains(this.last.x, this.last.y)) {
          this.outsideSelectionDrag = true;
          ToolRegistry.current().onDown(this.last);
          return;
        }
      }
      const z = paint.viewport.zoom / 100;
      if (paint.document.canvasW * z <= paint.viewport.width && paint.document.canvasH * z <= paint.viewport.height) {
        this.resize.beginAt(this.centeredPoint(t.x, t.y), 3.5 / z);
      }
    } else if (e.type === TouchType.Move) {
      if (this.outsideSelectionDrag) {
        this.last = this.viewportPoint(t.x, t.y);
        ToolRegistry.handlerOf(PaintTool.Select).onMove(this.last);
      } else if (this.resize.active) {
        this.resize.update(this.centeredPoint(t.x, t.y));
      }
    }
  }

  click(e: ClickEvent): void {
    if (!paint.selection.active && !SelectionFloat.active) {
      return;
    }
    const ev = this.viewportPoint(e.x, e.y);
    if (!this.outsideCanvas(ev) || (SelectionFloat.active && SelectionMask.contains(ev.x, ev.y))) {
      return;
    }
    deselect();
  }
}
