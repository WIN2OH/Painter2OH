/**
 * 自由绘制工具：铅笔 / 画笔（9 种笔刷）/ 橡皮
 * 实时绘制走预览层（单路径重绘，半透明叠加均匀）；抬手提交到主画布并入历史。
 */
import { ToolEvent, ToolHandler } from './ToolRegistry';
import { ToolSession, history } from '../PaintCommand';
import { StrokeItem } from '../../model/StrokeItem';
import { StrokeCommand } from '../commands/StrokeCommands';
import { Preview } from '../render/Preview';
import { PaintTool, paint } from '../../model/PaintModel';

export class FreehandTool extends ToolHandler {
  /** ''=铅笔基线 | 'brush'=笔刷 | 'eraser'=橡皮 */
  private style: string;
  private widthScale: number;
  /** 所属工具：大小/不透明度按工具独立（铅笔与画笔互不影响） */
  private tool: PaintTool;

  constructor(style: string, widthScale: number, tool: PaintTool) {
    super();
    this.style = style;
    this.widthScale = widthScale;
    this.tool = tool;
  }

  private strokePx(): number {
    return (1 + paint.sizeOfTool(this.tool) / 100 * 29) * this.widthScale;
  }

  private makeStroke(x: number, y: number, secondary: boolean): StrokeItem {
    const s = new StrokeItem();
    s.kind = 'pencil';
    s.style = this.style;
    if (this.style === 'eraser') {
      s.color = '#FFFFFF';
      s.alpha = 1;
    } else {
      // 左键用活动颜色，右键用另一个颜色
      s.color = paint.primaryColor(secondary);
      s.alpha = paint.opacityOfTool(this.tool) / 100;
    }
    if (this.style === 'brush') {
      s.brushKind = paint.brushKind;
    }
    s.width = this.strokePx();
    s.pts.push(x, y);
    return s;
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

/** 形状拖拽工具：预览层实时预览，抬手提交（轮廓宽/填充模式/填充色来自形状组三下拉） */
export class ShapeTool extends ToolHandler {
  onDown(ev: ToolEvent): void {
    const s = new StrokeItem();
    s.kind = 'shape';
    s.isShape = true;
    s.shape = paint.shape;
    // 轮廓/文字用主色（左键=活动色 / 右键=另一个颜色），填充用互补的副色
    s.color = paint.primaryColor(ev.secondary);
    s.alpha = paint.opacity / 100;
    s.outlineWidth = paint.shapeOutlineWidth;
    s.width = paint.shapeOutlineWidth;
    s.fillMode = paint.shapeFillMode;
    s.fillColor = paint.secondaryColor(ev.secondary);
    s.fillSize = paint.shapeFillSize;
    s.x0 = ev.x;
    s.y0 = ev.y;
    s.x1 = ev.x;
    s.y1 = ev.y;
    ToolSession.preview = s;
    Preview.render();
  }

  onMove(ev: ToolEvent): void {
    const s = ToolSession.preview;
    if (s === null || !s.isShape) {
      return;
    }
    s.x1 = ev.x;
    s.y1 = ev.y;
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
}
