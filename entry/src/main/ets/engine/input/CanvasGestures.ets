import { paint } from '../../model/PaintModel';
import { PaintTool } from '../../model/PaintTypes';
import { canEditLayer } from '../tools/LayerEditing';
import { ToolRegistry, ToolEvent } from '../tools/ToolRegistry';
import { shapeTool } from '../tools/AllTools';
import { commitEditingText, TextBoxDrag } from '../tools/TextTool';
import { Preview } from '../render/Preview';
import { SelectionFloat } from '../selection/SelectionFloat';
import { BlurClearSession } from '../image/BlurClearSession';
import { CanvasResizeDrag } from './CanvasResizeDrag';
import { SelectionDrag } from './SelectionDrag';

// 只有 begin 参与优先级竞争；后续事件只送给接管本次手势的处理器。
interface CanvasDrag {
  begin(ev: ToolEvent, down: ToolEvent): boolean;
  update(ev: ToolEvent): void;
  finish(cancelled: boolean, last: ToolEvent): void;
}

class ClearDrag implements CanvasDrag {
  begin(ev: ToolEvent): boolean {
    if (!paint.blurClearMode) { return false; }
    BlurClearSession.begin(ev.x, ev.y);
    Preview.render();
    return true;
  }
  update(ev: ToolEvent): void {
    BlurClearSession.move(ev.x, ev.y);
    Preview.render();
  }
  finish(): void {
    BlurClearSession.end();
    Preview.render();
  }
}

class TextDrag implements CanvasDrag {
  private textDrag: TextBoxDrag = new TextBoxDrag();
  begin(ev: ToolEvent, down: ToolEvent): boolean {
    if (!paint.textEditing || paint.tool !== PaintTool.Text || !this.textDrag.begin(down)) { return false; }
    this.update(ev);
    return true;
  }
  update(ev: ToolEvent): void { this.textDrag.update(ev); }
  finish(): void {}
}

class ShapeDrag implements CanvasDrag {
  begin(ev: ToolEvent): boolean {
    if (!paint.shapeEditing || paint.tool !== PaintTool.Shape) { return false; }
    const hit = shapeTool.edit.hit(ev.x, ev.y);
    if (hit < 0) { return false; }
    shapeTool.edit.beginDrag(hit, ev.x, ev.y);
    return true;
  }
  update(ev: ToolEvent): void { shapeTool.edit.updateDrag(ev.x, ev.y); }
  finish(cancelled: boolean): void {
    if (cancelled) { shapeTool.edit.cancelDrag(); } else { shapeTool.edit.endDrag(); }
  }
}

class ToolDrag implements CanvasDrag {
  begin(ev: ToolEvent): boolean {
    if (paint.tool !== PaintTool.Select) { SelectionFloat.commitIfActive(); }
    ToolRegistry.current().onDown(ev);
    return true;
  }
  update(ev: ToolEvent): void { ToolRegistry.current().onMove(ev); }
  finish(cancelled: boolean, last: ToolEvent): void {
    // 自由选区即使取消也要按已采样顶点收口。
    ToolRegistry.current().onUp(last);
  }
}

export class CanvasGestures {
  readonly resize: CanvasResizeDrag = new CanvasResizeDrag();
  private handlers: CanvasDrag[] = [new ClearDrag(), new TextDrag(), new ShapeDrag(),
    new SelectionDrag(), this.resize, new ToolDrag()];
  private active: CanvasDrag | null = null;
  private last: ToolEvent = new ToolEvent(0, 0);
  /** 当前鼠标按键是否为右键（按下时更新，拖拽期间有效）：右键 = 用「另一个颜色」绘制 */
  private mouseRight: boolean = false;
  /** 最近一次按下的鼠标按键（onClick 在抬手后才触发，需保留下来供单击类工具使用） */
  private lastRight: boolean = false;
  /** 右键拖动进行中：右键拖拽由 onMouse 驱动（PanGesture 不保证响应鼠标右键） */
  private rightDrawing: boolean = false;
  private rightMoved: boolean = false;
  private rightDownX: number = 0;
  private rightDownY: number = 0;
  /** 右键按下已在 onMouse 中处理：若 onClick 也因右键触发，跳过一次避免重复落笔 */
  private suppressClick: boolean = false;

  private scaleFactor(): number {
    return paint.viewport.zoom / 100;
  }

  /** 逻辑坐标换算（物理事件 -> 画布逻辑坐标）；secondary = 鼠标右键 */
  private logical(lx: number, ly: number, secondary: boolean = false): ToolEvent {
    const k = this.scaleFactor();
    return new ToolEvent(lx / k, ly / k, secondary);
  }

  private allowTool(): boolean {
    return paint.tool === PaintTool.Picker || paint.tool === PaintTool.Magnifier || canEditLayer();
  }

  /** 画布点击统一入口：文字编辑框外先提交，再交给当前工具单击（左键 / 右键共用） */
  private tapAt(ev: ToolEvent): void {
    if (!this.allowTool()) { return; }
    if (this.insideEditBox(ev.x, ev.y)) {
      return;
    }
    if (paint.textEditing) {
      commitEditingText();
    }
    ToolRegistry.current().onClick(ev);
  }

  /** 右键按下：单击类工具立即执行，绘制类工具开始笔画（右键拖动由 onMouse 后续驱动） */
  private beginRight(ev: ToolEvent): void {
    if (!this.allowTool()) { return; }
    this.last = ev;
    this.rightDrawing = true;
    this.rightMoved = false;
    this.rightDownX = ev.x;
    this.rightDownY = ev.y;
    if (paint.textEditing) {
      commitEditingText();
    }
    const h = ToolRegistry.current();
    if (h.isClickType()) {
      h.onClick(ev);
    } else {
      h.onDown(ev);
    }
  }

  /** 点击是否落在文字编辑框内（逻辑坐标；框内点击交给 TextArea 定位光标） */
  private insideEditBox(lx: number, ly: number): boolean {
    if (!paint.textEditing || paint.tool !== PaintTool.Text) {
      return false;
    }
    const grip = 4 / this.scaleFactor();
    return lx >= paint.textX - grip && lx <= paint.textX + paint.textBoxW + grip
      && ly >= paint.textY - grip && ly <= paint.textY + paint.textBoxH + grip;
  }

  click(e: ClickEvent): void {
    if (paint.blurClearMode) { return; }
    const right = this.lastRight;
    // 右键已在 onMouse 按下时处理过：若 onClick 也因右键触发则跳过，避免重复落笔
    if (right && this.suppressClick) {
      this.suppressClick = false;
      return;
    }
    this.suppressClick = false;
    this.tapAt(this.logical(e.x, e.y, right));
  }

  hover(isHover: boolean): void {
    // 兜底：右键拖拽中指针移出画布后收不到 Release，按抬起处理，避免笔迹卡在预览态
    if (!isHover) {
      if (this.rightDrawing) {
        this.rightDrawing = false;
        this.mouseRight = false;
        ToolRegistry.current().onUp(this.last);
      }
      // 鼠标离开画布：状态栏位置显示清空
      paint.viewport.clearPointerPos();
    }
  }

  mouse(e: MouseEvent): void {
    // 状态栏「鼠标位置」：画布逻辑像素坐标（随缩放折算）
    const pos = this.logical(e.x, e.y);
    paint.viewport.setPointerPos(pos.x, pos.y);
    if (e.action === MouseAction.Press) {
      const right = e.button === MouseButton.Right;
      this.mouseRight = right;
      this.lastRight = right;
      this.suppressClick = right;
      if (!right) {
        this.rightDrawing = false;
        return;
      }
      const ev = this.logical(e.x, e.y, true);
      if (this.insideEditBox(ev.x, ev.y)) {
        return;
      }
      this.beginRight(ev);
    } else if (e.action === MouseAction.Move) {
      if (!this.rightDrawing) {
        return;
      }
      const ev = this.logical(e.x, e.y, true);
      this.last = ev;
      if (!this.rightMoved
        && Math.abs(ev.x - this.rightDownX) + Math.abs(ev.y - this.rightDownY) > 0.5) {
        this.rightMoved = true;
      }
      if (this.rightMoved) {
        ToolRegistry.current().onMove(ev);
      }
    } else if (e.action === MouseAction.Release) {
      if (!this.rightDrawing) {
        return;
      }
      this.rightDrawing = false;
      this.mouseRight = false;
      // 单击类工具的按下即完成，onUp 为空实现；绘制类在此提交（含零位移的点）
      ToolRegistry.current().onUp(this.logical(e.x, e.y, true));
    }
  }

  start(e: GestureEvent): void {
    const finger = e.fingerList[0];
    if (this.rightDrawing || !finger || !this.allowTool()) { return; }
    this.last = this.logical(finger.localX, finger.localY, this.mouseRight);
    const down = this.logical(finger.localX - e.offsetX, finger.localY - e.offsetY);
    for (const handler of this.handlers) {
      if (handler.begin(this.last, down)) {
        this.active = handler;
        return;
      }
    }
  }

  move(e: GestureEvent): void {
    const finger = e.fingerList[0];
    if (this.rightDrawing || !finger || !this.active) { return; }
    this.last = this.logical(finger.localX, finger.localY, this.mouseRight);
    this.active.update(this.last);
  }

  finish(cancelled: boolean): void {
    const handler = this.active;
    this.active = null;
    handler?.finish(cancelled, this.last);
  }
}
