/**
 * 工具专属设置：各绘图工具的体积与不透明度独立保存，填充容差独立。
 * 与 PaintState 解耦，工具实现和滑条视图按工具取用，不互相影响。
 */
import { PaintTool } from './PaintTypes';

@ObservedV2
export class ToolSettings {
  @Trace brushSize: number = 38;
  @Trace pencilSize: number = 38;
  @Trace eraserSize: number = 38;
  @Trace brushOpacity: number = 100;
  @Trace pencilOpacity: number = 100;
  @Trace eraserOpacity: number = 100;
  /** 油漆桶填充宽容度 0-100（越大忽略越多颜色差异） */
  @Trace fillTolerance: number = 10;

  /** 工具专属大小：铅笔→pencilSize，橡皮→eraserSize，其余（画笔）→brushSize */
  sizeOf(tool: PaintTool): number {
    if (tool === PaintTool.Pencil) {
      return this.pencilSize;
    }
    if (tool === PaintTool.Eraser) {
      return this.eraserSize;
    }
    return this.brushSize;
  }

  setSize(tool: PaintTool, value: number): void {
    if (tool === PaintTool.Pencil) {
      this.pencilSize = value;
    } else if (tool === PaintTool.Eraser) {
      this.eraserSize = value;
    } else {
      this.brushSize = value;
    }
  }

  /** 工具专属不透明度：铅笔→pencilOpacity，橡皮→eraserOpacity，其余（画笔）→brushOpacity */
  opacityOf(tool: PaintTool): number {
    if (tool === PaintTool.Pencil) {
      return this.pencilOpacity;
    }
    if (tool === PaintTool.Eraser) {
      return this.eraserOpacity;
    }
    return this.brushOpacity;
  }

  setOpacity(tool: PaintTool, value: number): void {
    if (tool === PaintTool.Pencil) {
      this.pencilOpacity = value;
    } else if (tool === PaintTool.Eraser) {
      this.eraserOpacity = value;
    } else {
      this.brushOpacity = value;
    }
  }
}
