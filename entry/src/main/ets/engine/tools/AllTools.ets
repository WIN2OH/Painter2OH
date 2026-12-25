/**
 * 内置工具注册（幂等）：PaintCanvasArea.aboutToAppear 调用
 * 新工具 = 新文件 + 此处一行 register（OCP 扩展点）
 */
import { PaintTool } from '../../model/PaintModel';
import { ToolRegistry } from './ToolRegistry';
import { FreehandTool, ShapeTool } from './Freetools';
import { FillTool, PickerTool } from './ClickTools';
import { TextTool } from './TextTool';
import { SelectTool } from './SelectTool';
import { MagnifierTool } from './MagnifierTool';

export const shapeTool: ShapeTool = new ShapeTool();

export class AllTools {
  private static registered: boolean = false;

  static registerBuiltinTools(): void {
    if (AllTools.registered) {
      return;
    }
    AllTools.registered = true;
    ToolRegistry.register(PaintTool.Pencil, new FreehandTool('', 1, PaintTool.Pencil));
    ToolRegistry.register(PaintTool.Brush, new FreehandTool('brush', 1, PaintTool.Brush));
    ToolRegistry.register(PaintTool.Eraser, new FreehandTool('eraser', 2.6, PaintTool.Eraser));
    ToolRegistry.register(PaintTool.Shape, shapeTool);
    ToolRegistry.register(PaintTool.Fill, new FillTool());
    ToolRegistry.register(PaintTool.Picker, new PickerTool());
    ToolRegistry.register(PaintTool.Text, new TextTool());
    ToolRegistry.register(PaintTool.Select, new SelectTool());
    ToolRegistry.register(PaintTool.Magnifier, new MagnifierTool());
    // Crop/Rotate/Resize：后续 Phase 落地前为 Nop
  }
}
