/**
 * 工具处理器接口 + 注册表（OCP 扩展点：新工具 = 新文件 + AllTools 一行注册）
 * 事件坐标已是逻辑坐标（画布坐标系，除以缩放后）。
 */
import { PaintTool } from '../../model/PaintTypes';
import { paint } from '../../model/PaintModel';
import { ToolSession } from '../PaintCommand';
import { ToolSliderKind } from './ToolCapabilities';

export class ToolEvent {
  x: number = 0;
  y: number = 0;
  /** 鼠标右键：使用「另一个颜色」（左键用活动颜色） */
  secondary: boolean = false;

  constructor(x: number, y: number, secondary: boolean = false) {
    this.x = x;
    this.y = y;
    this.secondary = secondary;
  }
}

export abstract class ToolHandler {
  onActivate(): void {
  }

  /** 切换到其他工具前调用：工具可在此收口未完成的多段操作。 */
  onDeactivate(): void {
  }

  /** 按下（笔画/拖拽起点） */
  onDown(ev: ToolEvent): void {
  }

  /** 拖动 */
  onMove(ev: ToolEvent): void {
  }

  /** 抬起（笔画/拖拽终点） */
  onUp(ev: ToolEvent): void {
  }

  /** 单击（无拖动 tap：填充/取色/文字落点等） */
  onClick(ev: ToolEvent): void {
  }

  /**
   * 是否「按下即完成」的单击类工具（填充/取色/文字）。
   * 鼠标右键不一定会触发 onClick，此类工具在右键按下时直接执行 onClick；
   * 绘制类工具则走按下/拖动/抬起（右键拖动由画布 onMouse 驱动）。
   */
  isClickType(): boolean {
    return false;
  }

  /** 是否需要可编辑图层：取色器/放大镜等只读工具覆盖为 false。 */
  needsEditableLayer(): boolean {
    return true;
  }

  /** 左侧浮动滑条声明；新工具覆盖此方法即可，画布外壳无需改动。 */
  sliders(): ToolSliderKind[] {
    return [];
  }

  /** 是否在大小卡底部提供「生成式清除」按钮（橡皮专用）。 */
  hasBlurClearAction(): boolean {
    return false;
  }
}

class NopTool extends ToolHandler {
}

export class ToolRegistry {
  private static handlers: Map<number, ToolHandler> = new Map();
  private static nop: ToolHandler = new NopTool();

  static register(tool: PaintTool, handler: ToolHandler): void {
    ToolRegistry.handlers.set(tool, handler);
  }

  static handlerOf(tool: PaintTool): ToolHandler {
    const h = ToolRegistry.handlers.get(tool);
    if (h !== undefined) {
      return h;
    }
    return ToolRegistry.nop;
  }

  /** 便捷：当前工具 */
  static current(): ToolHandler {
    return ToolRegistry.handlerOf(paint.tool);
  }

  /** 工具切换唯一入口：先让旧工具收口未完成操作，再切换状态并激活新工具。 */
  static switchTo(tool: PaintTool): void {
    ToolRegistry.handlerOf(paint.tool).onDeactivate();
    paint.setTool(tool);
    ToolRegistry.handlerOf(tool).onActivate();
  }
}

export { ToolSession };
