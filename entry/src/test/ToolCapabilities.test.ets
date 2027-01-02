import { describe, expect, it } from '@ohos/hypium';
import { paint } from '../main/ets/model/PaintModel';
import { PaintTool } from '../main/ets/model/PaintTypes';
import { AllTools } from '../main/ets/engine/tools/AllTools';
import { ToolHandler, ToolRegistry } from '../main/ets/engine/tools/ToolRegistry';
import { ToolSliderKind } from '../main/ets/engine/tools/ToolCapabilities';

class SwitchSpy extends ToolHandler {
  log: string = '';

  onActivate(): void {
    this.log += 'activate;';
  }

  onDeactivate(): void {
    this.log += 'deactivate;';
  }
}

export default function toolCapabilitiesTest(): void {
  describe('ToolCapabilities', () => {
    it('freehandAndFillDeclareSliders', 0, () => {
      AllTools.registerBuiltinTools();
      const pencil = ToolRegistry.handlerOf(PaintTool.Pencil);
      expect(pencil.sliders().includes(ToolSliderKind.Size)).assertTrue();
      expect(pencil.sliders().includes(ToolSliderKind.Opacity)).assertTrue();
      expect(pencil.hasBlurClearAction()).assertFalse();
      const brush = ToolRegistry.handlerOf(PaintTool.Brush);
      expect(brush.hasBlurClearAction()).assertFalse();
      const eraser = ToolRegistry.handlerOf(PaintTool.Eraser);
      expect(eraser.sliders().length).assertEqual(2);
      expect(eraser.hasBlurClearAction()).assertTrue();
      const fill = ToolRegistry.handlerOf(PaintTool.Fill);
      expect(fill.sliders().length).assertEqual(1);
      expect(fill.sliders().includes(ToolSliderKind.Tolerance)).assertTrue();
    });
    it('readOnlyToolsDoNotNeedEditableLayer', 0, () => {
      AllTools.registerBuiltinTools();
      expect(ToolRegistry.handlerOf(PaintTool.Picker).needsEditableLayer()).assertFalse();
      expect(ToolRegistry.handlerOf(PaintTool.Magnifier).needsEditableLayer()).assertFalse();
      expect(ToolRegistry.handlerOf(PaintTool.Pencil).needsEditableLayer()).assertTrue();
      expect(ToolRegistry.handlerOf(PaintTool.Select).sliders().length).assertEqual(0);
      expect(ToolRegistry.handlerOf(PaintTool.Text).sliders().length).assertEqual(0);
    });
    it('switchToRunsDeactivateThenActivate', 0, () => {
      const spy = new SwitchSpy();
      ToolRegistry.register(PaintTool.Crop, spy);
      paint.setTool(PaintTool.Brush);
      spy.log = '';
      ToolRegistry.switchTo(PaintTool.Crop);
      expect(paint.tool).assertEqual(PaintTool.Crop);
      expect(spy.log).assertEqual('activate;');
      ToolRegistry.switchTo(PaintTool.Brush);
      expect(paint.tool).assertEqual(PaintTool.Brush);
      expect(spy.log).assertEqual('activate;deactivate;');
    });
  });
}
