/**
 * 历史栈 + 命令基类（统一于一个模块，避免循环导入）
 * - HistoryCommand: 历史条目基类
 * - PaintCommand:   可撤销命令（apply/revert）
 * - CommandHistory: 撤销/重做/执行/订阅（@ObservedV2 驱动命令栏按钮态）
 */
import { StrokeItem } from '../model/StrokeItem';
import { paint } from '../model/PaintModel';

/** 历史条目基类（undoStack/redoStack 的元素类型） */
export abstract class HistoryCommand {
  label: string = '';
}

/** 可撤销命令：一切可撤销操作的 OCP 扩展点（新操作 = 新命令类，不改本文件） */
export abstract class PaintCommand extends HistoryCommand {
  readonly modifiesDocument: boolean = true;
  /** 执行（含重做重放：把效果渲染到画布像素，不得再触发通知） */
  abstract apply(): void;
  /** 重建位图时只还原像素；仅改变文档状态的命令应覆盖为空操作。 */
  replayPixels(): void {
    this.apply();
  }
  /** 撤销（笔画类命令只需置 needsReplay，由渲染层全量重放） */
  abstract revert(): void;
}

@ObservedV2
export class CommandHistory {
  @Trace canUndo: boolean = false;
  @Trace canRedo: boolean = false;
  /** 撤销后需全量重放标记（PaintCanvasArea 消费并清零） */
  needsReplay: boolean = false;

  readonly undoStack: HistoryCommand[] = [];
  readonly redoStack: HistoryCommand[] = [];
  private listenerSeq: number = 0;
  private listeners: Map<number, () => void> = new Map();

  /** 订阅历史变化（execute/undo/redo/clear）；返回订阅 id，退订用 unsubscribe */
  subscribe(fn: () => void): number {
    this.listenerSeq += 1;
    this.listeners.set(this.listenerSeq, fn);
    return this.listenerSeq;
  }

  /** 退订（id 来自 subscribe 返回值） */
  unsubscribe(id: number): void {
    this.listeners.delete(id);
  }

  notify(): void {
    this.listeners.forEach((fn: () => void) => {
      fn();
    });
  }

  private markDirty(): void {
    this.canUndo = this.undoStack.length > 0;
    this.canRedo = this.redoStack.length > 0;
  }

  /** 执行命令并入栈（命令先 apply 渲染，再入历史） */
  execute(cmd: PaintCommand): void {
    cmd.apply();
    this.undoStack.push(cmd);
    this.redoStack.splice(0, this.redoStack.length);
    if (cmd.modifiesDocument) { paint.document.modified = true; }
    this.markDirty();
    this.notify();
  }

  /** 活跃笔画直接并入历史（已渲染完成，如自由笔画抬手时） */
  commitRendered(cmd: PaintCommand): void {
    this.undoStack.push(cmd);
    this.redoStack.splice(0, this.redoStack.length);
    if (cmd.modifiesDocument) { paint.document.modified = true; }
    this.markDirty();
    this.notify();
  }

  undo(): void {
    const cmd = this.undoStack.pop();
    if (cmd === undefined) {
      return;
    }
    (cmd as PaintCommand).revert();
    this.redoStack.push(cmd);
    if ((cmd as PaintCommand).modifiesDocument) { paint.document.modified = true; }
    this.markDirty();
    this.notify();
  }

  redo(): void {
    const cmd = this.redoStack.pop();
    if (cmd === undefined) {
      return;
    }
    (cmd as PaintCommand).apply();
    this.undoStack.push(cmd);
    if ((cmd as PaintCommand).modifiesDocument) { paint.document.modified = true; }
    this.markDirty();
    this.notify();
  }

  /** 新建文档：清空全部历史（不可撤销/重做），触发全量重放清空画布 */
  clear(): void {
    this.undoStack.splice(0, this.undoStack.length);
    this.redoStack.splice(0, this.redoStack.length);
    this.needsReplay = true;
    paint.document.modified = false;
    this.markDirty();
    this.notify();
  }
}

export const history: CommandHistory = new CommandHistory();

/** 可重放的渲染上下文：由 PaintCanvasArea 注入当前 ctx 与画布尺寸 */
export class RenderContext {
  static instance: RenderContext = new RenderContext();
  ctx: CanvasRenderer | null = null;
  canvasW: number = 1024;
  canvasH: number = 768;
}

/** 当前活跃预览笔画（形状拖拽/自由笔画实时绘制；渲染层消费） */
export class ToolSession {
  static preview: StrokeItem | null = null;
}
