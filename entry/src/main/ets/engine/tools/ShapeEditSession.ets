/**
 * 形状矢量编辑会话：形状绘制完成后先停留在预览层，用户可移动/缩放/旋转，
 * 点击外部或切换工具时才通过 StrokeCommand 一次性写入文档位图，避免中途栅格化。
 */
import { StrokeItem } from '../../model/StrokeItem';
import { paint } from '../../model/PaintModel';
import { ToolSession, history } from '../PaintCommand';
import { Preview } from '../render/Preview';
import { StrokeCommand } from '../commands/StrokeCommands';

export class ShapeEditSession {
  private item: StrokeItem | null = null;
  private mode: number = 0; // 1 缩放 2 旋转 3 移动
  private handle: number = 0;
  private startX: number = 0;
  private startY: number = 0;
  private baseLeft: number = 0;
  private baseTop: number = 0;
  private baseW: number = 1;
  private baseH: number = 1;
  private baseX0: number = 0;
  private baseY0: number = 0;
  private baseX1: number = 0;
  private baseY1: number = 0;
  private basePts: number[] = [];
  private baseRotation: number = 0;
  private startAngle: number = 0;
  private outlineSlot: number = 1;
  private fillSlot: number = 2;

  active(): boolean {
    return this.item !== null;
  }

  begin(item: StrokeItem, secondary: boolean = false): void {
    this.item = item;
    const active = paint.activeColor;
    this.outlineSlot = secondary ? (active === 1 ? 2 : 1) : active;
    this.fillSlot = this.outlineSlot === 1 ? 2 : 1;
    paint.shapeEditing = true;
    this.sync();
    ToolSession.preview = item;
    Preview.render();
  }

  /** 形状编辑中实时跟随颜色/轮廓/填充设置，而不是只影响下一次绘制。 */
  applyStyle(): void {
    const item = this.item;
    if (item === null) {
      return;
    }
    item.color = this.outlineSlot === 2 ? paint.color2 : paint.color1;
    item.fillColor = this.fillSlot === 2 ? paint.color2 : paint.color1;
    item.alpha = paint.opacity / 100;
    item.outlineWidth = paint.shapeOutlineWidth;
    item.width = paint.shapeOutlineWidth;
    item.fillMode = paint.shapeFillMode;
    item.fillSize = paint.shapeFillSize;
    Preview.render();
  }

  /** 检查点击位置：0..7 八个缩放柄，8 旋转柄，9 框内，-1 框外。 */
  hit(x: number, y: number): number {
    const item = this.item;
    if (item === null) {
      return -1;
    }
    const b = this.bounds(item);
    const cx = b[0] + b[2] / 2;
    const cy = b[1] + b[3] / 2;
    const radius = 10 * 100 / paint.zoom;
    const pts: number[][] = [
      [b[0], b[1]], [cx, b[1]], [b[0] + b[2], b[1]],
      [b[0], cy], [b[0] + b[2], cy],
      [b[0], b[1] + b[3]], [cx, b[1] + b[3]], [b[0] + b[2], b[1] + b[3]]
    ];
    const rp = this.rotatePoint(cx, b[1] - 17 * 100 / paint.zoom, cx, cy, item.rotation);
    if (Math.hypot(x - rp[0], y - rp[1]) <= Math.max(radius, 14 * 100 / paint.zoom)) {
      return 8;
    }
    for (let i = 0; i < pts.length; i++) {
      const p = this.rotatePoint(pts[i][0], pts[i][1], cx, cy, item.rotation);
      if (Math.hypot(x - p[0], y - p[1]) <= radius) {
        return i;
      }
    }
    const lp = this.rotatePoint(x, y, cx, cy, -item.rotation);
    if (lp[0] >= b[0] && lp[0] <= b[0] + b[2] && lp[1] >= b[1] && lp[1] <= b[1] + b[3]) {
      return 9;
    }
    return -1;
  }

  beginDrag(hit: number, x: number, y: number): void {
    const item = this.item;
    if (item === null) {
      return;
    }
    const b = this.bounds(item);
    this.mode = hit < 8 ? 1 : (hit === 8 ? 2 : 3);
    this.handle = hit;
    this.startX = x;
    this.startY = y;
    this.baseLeft = b[0];
    this.baseTop = b[1];
    this.baseW = Math.max(1, b[2]);
    this.baseH = Math.max(1, b[3]);
    this.baseX0 = item.x0;
    this.baseY0 = item.y0;
    this.baseX1 = item.x1;
    this.baseY1 = item.y1;
    this.basePts = item.pts.slice(0);
    this.baseRotation = item.rotation;
    const cx = b[0] + b[2] / 2;
    const cy = b[1] + b[3] / 2;
    this.startAngle = Math.atan2(y - cy, x - cx);
  }

  updateDrag(x: number, y: number): void {
    const item = this.item;
    if (item === null) {
      return;
    }
    if (this.mode === 2) {
      const cx = this.baseLeft + this.baseW / 2;
      const cy = this.baseTop + this.baseH / 2;
      let deg = this.baseRotation + (Math.atan2(y - cy, x - cx) - this.startAngle) * 180 / Math.PI;
      deg = ((deg % 360) + 360) % 360;
      if (deg > 180) {
        deg -= 360;
      }
      item.rotation = Math.round(deg * 10) / 10;
      paint.shapeEditAngle = item.rotation;
      Preview.render();
      return;
    }
    if (this.mode === 3) {
      const dx = x - this.startX;
      const dy = y - this.startY;
      this.translate(item, dx, dy);
      this.sync();
      Preview.render();
      return;
    }
    if (this.mode !== 1) {
      return;
    }
    // 旋转后的缩放按未旋转的本地包围盒计算。
    const cx = this.baseLeft + this.baseW / 2;
    const cy = this.baseTop + this.baseH / 2;
    const p = this.rotatePoint(x, y, cx, cy, -item.rotation);
    let left = this.baseLeft;
    let top = this.baseTop;
    let right = this.baseLeft + this.baseW;
    let bottom = this.baseTop + this.baseH;
    const minSize = 4;
    if (this.handle === 0 || this.handle === 3 || this.handle === 5) {
      left = Math.min(right - minSize, p[0]);
    } else if (this.handle === 2 || this.handle === 4 || this.handle === 7) {
      right = Math.max(left + minSize, p[0]);
    }
    if (this.handle === 0 || this.handle === 1 || this.handle === 2) {
      top = Math.min(bottom - minSize, p[1]);
    } else if (this.handle === 5 || this.handle === 6 || this.handle === 7) {
      bottom = Math.max(top + minSize, p[1]);
    }
    const nw = Math.max(minSize, right - left);
    const nh = Math.max(minSize, bottom - top);
    this.resizeGeometry(item, left, top, nw, nh);
    this.sync();
    Preview.render();
  }

  endDrag(): void {
    this.mode = 0;
  }

  cancelDrag(): void {
    this.mode = 0;
  }

  contains(x: number, y: number): boolean {
    const item = this.item;
    if (item === null) {
      return false;
    }
    return this.hit(x, y) >= 0;
  }

  commit(): void {
    const item = this.item;
    if (item === null) {
      return;
    }
    this.item = null;
    paint.shapeEditing = false;
    ToolSession.preview = item;
    history.execute(new StrokeCommand(item));
    Preview.clear();
  }

  cancel(): void {
    this.item = null;
    paint.shapeEditing = false;
    Preview.clear();
  }

  private sync(): void {
    const item = this.item;
    if (item === null) {
      return;
    }
    const b = this.bounds(item);
    paint.shapeEditX = b[0];
    paint.shapeEditY = b[1];
    paint.shapeEditW = b[2];
    paint.shapeEditH = b[3];
    paint.shapeEditAngle = item.rotation;
  }

  private bounds(item: StrokeItem): number[] {
    if (item.pts.length >= 4) {
      let minX = item.pts[0];
      let maxX = item.pts[0];
      let minY = item.pts[1];
      let maxY = item.pts[1];
      for (let i = 2; i + 1 < item.pts.length; i += 2) {
        minX = Math.min(minX, item.pts[i]);
        maxX = Math.max(maxX, item.pts[i]);
        minY = Math.min(minY, item.pts[i + 1]);
        maxY = Math.max(maxY, item.pts[i + 1]);
      }
      return [minX, minY, Math.max(1, maxX - minX), Math.max(1, maxY - minY)];
    }
    return [Math.min(item.x0, item.x1), Math.min(item.y0, item.y1),
      Math.max(1, Math.abs(item.x1 - item.x0)), Math.max(1, Math.abs(item.y1 - item.y0))];
  }

  private translate(item: StrokeItem, dx: number, dy: number): void {
    item.x0 = this.baseX0 + dx;
    item.y0 = this.baseY0 + dy;
    item.x1 = this.baseX1 + dx;
    item.y1 = this.baseY1 + dy;
    if (this.basePts.length > 0) {
      const ptsArray: number[] = [];
      for (let i = 0; i + 1 < this.basePts.length; i += 2) {
        ptsArray.push(this.basePts[i] + dx, this.basePts[i + 1] + dy);
      }
      item.pts = ptsArray;
    }
  }

  private resizeGeometry(item: StrokeItem, left: number, top: number, w: number, h: number): void {
    const bw = this.baseW;
    const bh = this.baseH;
    item.x0 = left + (this.baseX0 - this.baseLeft) * w / bw;
    item.y0 = top + (this.baseY0 - this.baseTop) * h / bh;
    item.x1 = left + (this.baseX1 - this.baseLeft) * w / bw;
    item.y1 = top + (this.baseY1 - this.baseTop) * h / bh;
    if (this.basePts.length > 0) {
      const pts: number[] = [];
      for (let i = 0; i + 1 < this.basePts.length; i += 2) {
        pts.push(left + (this.basePts[i] - this.baseLeft) * w / bw,
          top + (this.basePts[i + 1] - this.baseTop) * h / bh);
      }
      item.pts = pts;
    }
  }

  private rotatePoint(px: number, py: number, cx: number, cy: number, deg: number): number[] {
    const r = deg * Math.PI / 180;
    const dx = px - cx;
    const dy = py - cy;
    return [cx + dx * Math.cos(r) - dy * Math.sin(r),
      cy + dx * Math.sin(r) + dy * Math.cos(r)];
  }
}
