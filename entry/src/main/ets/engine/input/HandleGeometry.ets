import { ToolEvent } from '../tools/ToolRegistry';
// 按左上、上、右上、左、右、左下、下、右下排列，符号表示移动边。
const X_AXIS: number[] = [-1, 0, 1, -1, 1, -1, 0, 1];
const Y_AXIS: number[] = [-1, -1, -1, 0, 0, 1, 1, 1];

export class HandleGeometry {
  static hit(ev: ToolEvent, x: number, y: number, w: number, h: number, radius: number, gap: number = 0): number {
    let best = -1;
    let distance = radius;
    for (let i = 0; i < X_AXIS.length; i++) {
      const dx = ev.x - (x + w / 2 + X_AXIS[i] * (w / 2 + gap));
      const dy = ev.y - (y + h / 2 + Y_AXIS[i] * (h / 2 + gap));
      const d = Math.hypot(dx, dy);
      if (d <= distance) {
        distance = d;
        best = i;
      }
    }
    return best;
  }

  private start: ToolEvent = new ToolEvent(0, 0);
  private baseW: number = 0;
  private baseH: number = 0;
  private horizontal: number = 0;
  private vertical: number = 0;

  begin(index: number, ev: ToolEvent, w: number, h: number): void {
    this.start = ev;
    this.baseW = w;
    this.baseH = h;
    this.horizontal = X_AXIS[index];
    this.vertical = Y_AXIS[index];
  }

  widthAt(ev: ToolEvent): number { return this.baseW + this.horizontal * (ev.x - this.start.x); }
  heightAt(ev: ToolEvent): number { return this.baseH + this.vertical * (ev.y - this.start.y); }
  shiftX(w: number): number { return this.horizontal < 0 ? w - this.baseW : 0; }
  shiftY(h: number): number { return this.vertical < 0 ? h - this.baseH : 0; }
}
