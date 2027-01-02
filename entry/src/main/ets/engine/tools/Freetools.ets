/**
 * 自由绘制工具：铅笔 / 画笔（9 种笔刷）/ 橡皮
 * 实时绘制走预览层（单路径重绘，半透明叠加均匀）；抬手提交到主画布并入历史。
 */
import { ToolEvent, ToolHandler } from './ToolRegistry';
import { ToolSession, history } from '../PaintCommand';
import { StrokeItem } from '../../model/StrokeItem';
import { StrokeCommand } from '../commands/StrokeCommands';
import { Preview } from '../render/Preview';
import { PaintShape, PaintTool } from '../../model/PaintTypes';
import { paint } from '../../model/PaintModel';
import { ShapeEditSession } from './ShapeEditSession';
import { ToolSliderKind } from './ToolCapabilities';

export class FreehandTool extends ToolHandler {
  /** ''=铅笔基线 | 'brush'=笔刷 | 'eraser'=橡皮 */
  private style: string;
  private widthScale: number;
  /** 所属工具：大小/不透明度按工具独立（铅笔、画笔与橡皮互不影响） */
  private tool: PaintTool;

  constructor(style: string, widthScale: number, tool: PaintTool) {
    super();
    this.style = style;
    this.widthScale = widthScale;
    this.tool = tool;
  }

  private strokePx(): number {
    return (1 + paint.toolSettings.sizeOf(this.tool) / 100 * 29) * this.widthScale;
  }

  private makeStroke(x: number, y: number, secondary: boolean): StrokeItem {
    const s = new StrokeItem();
    s.kind = 'pencil';
    s.style = this.style;
    s.color = this.style === 'eraser' ? '#FFFFFF' : paint.primaryColor(secondary);
    s.alpha = paint.toolSettings.opacityOf(this.tool) / 100;
    if (this.style === 'brush') {
      s.brushKind = paint.brushKind;
    }
    s.width = this.strokePx();
    s.pts.push(x, y);
    return s;
  }

  /** 铅笔/画笔/橡皮共用大小与不透明度两张滑条卡。 */
  sliders(): ToolSliderKind[] {
    return [ToolSliderKind.Size, ToolSliderKind.Opacity];
  }

  /** 橡皮在大小卡底部提供生成式清除入口。 */
  hasBlurClearAction(): boolean {
    return this.style === 'eraser';
  }

  onDown(ev: ToolEvent): void {
    ToolSession.preview = this.makeStroke(ev.x, ev.y, ev.secondary);
    Preview.render();
  }

  onMove(ev: ToolEvent): void {
    const s = ToolSession.preview;
    if (s === null) {
      return;
    }
    s.pts.push(ev.x, ev.y);
    Preview.render();
  }

  onUp(_ev: ToolEvent): void {
    const s = ToolSession.preview;
    if (s === null) {
      return;
    }
    history.execute(new StrokeCommand(s));
    Preview.clear();
  }

  /** 单击也产生一个点（Pan distance 未达阈值时无 onMove） */
  onClick(ev: ToolEvent): void {
    if (ToolSession.preview === null) {
      ToolSession.preview = this.makeStroke(ev.x, ev.y, ev.secondary);
      history.execute(new StrokeCommand(ToolSession.preview));
      Preview.clear();
    }
  }
}

/**
 * 形状拖拽工具：预览层实时预览，抬手提交（轮廓宽/填充模式/填充色来自形状组三下拉）。
 * 多边形例外：先拖出第一条边，再依次点击各顶点，双击完成闭合。
 */
export class ShapeTool extends ToolHandler {
  readonly edit: ShapeEditSession = new ShapeEditSession();
  private polyActive: boolean = false;
  private polyFirstDrag: boolean = false;
  private polyPoints: number[] = [];
  private polyItem: StrokeItem | null = null;
  private polyLastClickAt: number = 0;
  private polyLastClickX: number = 0;
  private polyLastClickY: number = 0;
  private polySecondary: boolean = false;

  private isPolygonTool(): boolean {
    return paint.shape === PaintShape.Polygon;
  }

  private polygonItem(x: number, y: number, secondary: boolean): StrokeItem | null {
    const s = new StrokeItem();
    s.kind = 'shape';
    s.isShape = true;
    s.shape = PaintShape.Polygon;
    s.color = paint.primaryColor(secondary);
    s.alpha = paint.opacity / 100;
    s.outlineMode = paint.shapeOutlineMode;
    s.width = paint.shapeOutlineWidth;
    s.fillMode = paint.shapeFillMode;
    s.fillColor = paint.secondaryColor(secondary);
    s.x0 = x;
    s.y0 = y;
    s.x1 = x;
    s.y1 = y;
    s.polygonClosed = false;
    return s;
  }

  /** 预览只复制最终顶点，不把鼠标临时点写进 polyPoints。 */
  private renderPolygon(extraX: number = NaN, extraY: number = NaN): void {
    const s = this.polyItem;
    if (s === null) {
      return;
    }
    const pts = this.polyPoints.slice(0);
    if (!isNaN(extraX) && !isNaN(extraY)) {
      pts.push(extraX, extraY);
    }
    s.pts = pts;
    s.x0 = pts.length >= 2 ? pts[0] : s.x0;
    s.y0 = pts.length >= 2 ? pts[1] : s.y0;
    s.x1 = pts.length >= 2 ? pts[pts.length - 2] : s.x1;
    s.y1 = pts.length >= 2 ? pts[pts.length - 1] : s.y1;
    ToolSession.preview = s;
    Preview.render();
  }

  private resetPolygon(): void {
    this.polyActive = false;
    this.polyFirstDrag = false;
    this.polyPoints = [];
    this.polyItem = null;
    this.polyLastClickAt = 0;
  }

  private finishPolygon(): void {
    const s = this.polyItem;
    if (s !== null && this.polyPoints.length >= 6) {
      s.polygonClosed = true;
      this.edit.begin(s, this.polySecondary);
    } else {
      Preview.clear();
    }
    this.resetPolygon();
  }

  /** 双击（或双击式触摸）收口；首击已经加入最后一个顶点。 */
  private onClickPolygon(ev: ToolEvent): void {
    if (!this.polyActive) {
      this.polyActive = true;
      this.polyFirstDrag = false;
      this.polySecondary = ev.secondary;
      this.polyItem = this.polygonItem(ev.x, ev.y, ev.secondary);
      this.polyPoints = [ev.x, ev.y];
      this.renderPolygon();
    } else {
      const now = Date.now();
      const dbl = now - this.polyLastClickAt < 350
        && Math.abs(ev.x - this.polyLastClickX) < 8
        && Math.abs(ev.y - this.polyLastClickY) < 8;
      if (dbl && this.polyPoints.length >= 6) {
        this.finishPolygon();
        return;
      }
      this.polyPoints.push(ev.x, ev.y);
      this.renderPolygon();
    }
    this.polyLastClickAt = Date.now();
    this.polyLastClickX = ev.x;
    this.polyLastClickY = ev.y;
  }

  onDown(ev: ToolEvent): void {
    if (this.edit.active()) {
      this.edit.commit();
    }
    if (this.isPolygonTool()) {
      if (this.polyActive) {
        return;
      }
      this.polyActive = true;
      this.polyFirstDrag = true;
      this.polySecondary = ev.secondary;
      this.polyItem = this.polygonItem(ev.x, ev.y, ev.secondary);
      this.polyPoints = [ev.x, ev.y];
      this.renderPolygon(ev.x, ev.y);
      return;
    }
    if (this.polyActive) {
      this.resetPolygon();
    }
    const s = new StrokeItem();
    s.kind = 'shape';
    s.isShape = true;
    s.shape = paint.shape;
    // 轮廓/文字用主色（左键=活动色 / 右键=另一个颜色），填充用互补的副色
    s.color = paint.primaryColor(ev.secondary);
    s.alpha = paint.opacity / 100;
    s.outlineMode = paint.shapeOutlineMode;
    s.width = paint.shapeOutlineWidth;
    s.fillMode = paint.shapeFillMode;
    s.fillColor = paint.secondaryColor(ev.secondary);
    s.x0 = ev.x;
    s.y0 = ev.y;
    s.x1 = ev.x;
    s.y1 = ev.y;
    ToolSession.preview = s;
    Preview.render();
  }

  onMove(ev: ToolEvent): void {
    if (this.isPolygonTool()) {
      if (this.polyActive && this.polyFirstDrag) {
        this.renderPolygon(ev.x, ev.y);
      }
      return;
    }
    const s = ToolSession.preview;
    if (s === null || !s.isShape) {
      return;
    }
    s.x1 = ev.x;
    s.y1 = ev.y;
    Preview.render();
  }

  onUp(_ev: ToolEvent): void {
    if (this.isPolygonTool()) {
      if (this.polyActive && this.polyFirstDrag) {
        this.polyPoints.push(_ev.x, _ev.y);
        this.polyFirstDrag = false;
        this.renderPolygon();
      }
      return;
    }
    const s = ToolSession.preview;
    if (s === null) {
      return;
    }
    this.edit.begin(s, _ev.secondary);
  }

  onClick(ev: ToolEvent): void {
    if (this.edit.active()) {
      if (!this.edit.contains(ev.x, ev.y)) {
        this.edit.commit();
      }
      return;
    }
    if (this.isPolygonTool()) {
      this.onClickPolygon(ev);
    }
  }

  /** 切换工具/形状时自动把未闭合的多边形收口（不足三个顶点则丢弃）。 */
  onDeactivate(): void {
    if (this.polyActive) {
      this.finishPolygon();
    }
    if (this.edit.active()) {
      this.edit.commit();
    }
  }
}
