import { paint } from '../../model/PaintModel';
import { ToolEvent } from '../tools/ToolRegistry';
import { Preview } from '../render/Preview';
import { SelectionFloat } from '../selection/SelectionFloat';
import { SelectionSnapshot } from '../selection/SelectionMask';
import { HandleGeometry } from './HandleGeometry';

export class SelectionDrag {
  private bounds: HandleGeometry = new HandleGeometry();
  private resizeBaseX: number = 0;
  private resizeBaseY: number = 0;
  /** 选区缩放是否已抬起像素（首次拖动捕获，缩放的是内容而非只缩框） */
  private selResizeFloating: boolean = false;
  /** 补集选区手柄缩放时的源形状（非补集为 null） */
  private resizeBaseSel: SelectionSnapshot | null = null;
  /** 旋转起始角（按下点相对选区中心）与按下时累计角 */
  private rotStartAngle: number = 0;
  private rotBase: number = 0;
  private rotating: boolean = false;

  /** 旋转手柄位置（画布逻辑坐标：选框上缘正中外 14 逻辑像素，覆盖层 28vp 圆钮折算） */
  private selectionRotateHandlePoint(): number[] {
    const z = paint.viewport.zoom / 100;
    // 与覆盖层同一规则：贴近画布上缘时圆钮移到框内 4..26vp（中心 15vp）。
    const cy = paint.selection.y * z - 28 < 0
      ? paint.selection.y + 15 / z
      : paint.selection.y - 17 / z;
    return [paint.selection.x + paint.selection.w / 2, cy];
  }

  /** 按下点相对 (cx, cy) 的角度（弧度，atan2） */
  private pointAngle(x: number, y: number, cx: number, cy: number): number {
    return Math.atan2(y - cy, x - cx);
  }

  begin(ev: ToolEvent, down: ToolEvent): boolean {
    if (!paint.selection.active || paint.selection.drafting) { return false; }
    // Pan 识别时指针可能已经移出手柄。命中与变换基准都取按下点，首帧位移单独应用。
    const z = paint.viewport.zoom / 100;
    const rp = this.selectionRotateHandlePoint();
    this.rotating = Math.hypot(down.x - rp[0], down.y - rp[1]) <= 14 / z;
    if (this.rotating) {
      this.rotBase = SelectionFloat.rot;
      this.rotStartAngle = this.pointAngle(down.x, down.y, paint.selection.x + paint.selection.w / 2, paint.selection.y + paint.selection.h / 2);
    } else {
      const index = HandleGeometry.hit(down, paint.selection.x, paint.selection.y, paint.selection.w, paint.selection.h, 10 / z);
      if (index < 0) { return false; }
      this.bounds.begin(index, down, paint.selection.w, paint.selection.h);
      this.resizeBaseX = paint.selection.x;
      this.resizeBaseY = paint.selection.y;
      this.resizeBaseSel = paint.selection.raster ? SelectionSnapshot.capture() : null;
    }
    this.selResizeFloating = SelectionFloat.begin();
    SelectionFloat.transforming = this.selResizeFloating;
    if (ev.x !== down.x || ev.y !== down.y) {
      this.update(ev);
    }
    return true;
  }

  update(ev: ToolEvent): void {
    if (this.rotating) {
      this.applySelectionRotate(ev);
      return;
    }
    const w = this.bounds.widthAt(ev);
    const h = this.bounds.heightAt(ev);
    const x = this.resizeBaseX - this.bounds.shiftX(w);
    const y = this.resizeBaseY - this.bounds.shiftY(h);
    let x0 = Math.min(x, x + w);
    let x1 = Math.max(x, x + w);
    let y0 = Math.min(y, y + h);
    let y1 = Math.max(y, y + h);
    x0 = Math.max(0, Math.min(paint.document.canvasW - 2, x0));
    y0 = Math.max(0, Math.min(paint.document.canvasH - 2, y0));
    x1 = Math.max(x0 + 2, Math.min(paint.document.canvasW, x1));
    y1 = Math.max(y0 + 2, Math.min(paint.document.canvasH, y1));
    if (this.resizeBaseSel !== null && this.resizeBaseSel.raster) {
      const scaled = this.resizeBaseSel.scaledTo(x0, y0, x1 - x0, y1 - y0);
      if (scaled.w > 0 && scaled.h > 0) {
        paint.selection.setRasterSelection(scaled.x, scaled.y, scaled.w, scaled.h, scaled.rowOffsets, scaled.runs);
      }
    } else {
      paint.selection.setSelectionRect(x0, y0, x1 - x0, y1 - y0);
    }
    if (this.selResizeFloating) {
      // 内容跟随选框缩放（目标矩形 = 新选框）
      SelectionFloat.scaleTo(paint.selection.w, paint.selection.h);
      Preview.render();
    }
  }

  /** 拖动旋转手柄：按指针围绕选区中心的角度增量旋转内容（选框/句柄保持轴对齐不变） */
  private applySelectionRotate(ev: ToolEvent): void {
    if (!this.selResizeFloating) {
      return;
    }
    const cx = paint.selection.x + paint.selection.w / 2;
    const cy = paint.selection.y + paint.selection.h / 2;
    const now = this.pointAngle(ev.x, ev.y, cx, cy);
    let delta = now - this.rotStartAngle;
    // 归一到 (-π, π]
    while (delta > Math.PI) {
      delta -= 2 * Math.PI;
    }
    while (delta < -Math.PI) {
      delta += 2 * Math.PI;
    }
    SelectionFloat.rotateTo(this.rotBase + delta);
    Preview.render();
  }

  finish(cancelled: boolean): void {
    this.resizeBaseSel = null;
    if (!this.selResizeFloating) { return; }
    this.selResizeFloating = false;
    if (cancelled && paint.selection.pastePending) {
      SelectionFloat.transforming = false;
      Preview.render();
      return;
    }
    if (cancelled) {
      SelectionFloat.cancelTransform();
    } else {
      SelectionFloat.commit();
    }
    Preview.clear();
  }
}
