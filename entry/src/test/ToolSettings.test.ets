import { describe, expect, it } from '@ohos/hypium';
import { ToolSettings } from '../main/ets/model/ToolSettings';
import { PaintTool } from '../main/ets/model/PaintTypes';

export default function toolSettingsTest(): void {
  describe('ToolSettings', () => {
    it('defaultsAreSharedOnlyAsInitialValues', 0, () => {
      const s = new ToolSettings();
      expect(s.sizeOf(PaintTool.Brush)).assertEqual(38);
      expect(s.sizeOf(PaintTool.Pencil)).assertEqual(38);
      expect(s.sizeOf(PaintTool.Eraser)).assertEqual(38);
      expect(s.opacityOf(PaintTool.Brush)).assertEqual(100);
      expect(s.fillTolerance).assertEqual(10);
    });
    it('sizeAndOpacityAreIsolatedPerTool', 0, () => {
      const s = new ToolSettings();
      s.setSize(PaintTool.Pencil, 10);
      s.setSize(PaintTool.Brush, 20);
      s.setSize(PaintTool.Eraser, 30);
      expect(s.sizeOf(PaintTool.Pencil)).assertEqual(10);
      expect(s.sizeOf(PaintTool.Brush)).assertEqual(20);
      expect(s.sizeOf(PaintTool.Eraser)).assertEqual(30);
      s.setOpacity(PaintTool.Pencil, 40);
      s.setOpacity(PaintTool.Brush, 50);
      s.setOpacity(PaintTool.Eraser, 60);
      expect(s.opacityOf(PaintTool.Pencil)).assertEqual(40);
      expect(s.opacityOf(PaintTool.Brush)).assertEqual(50);
      expect(s.opacityOf(PaintTool.Eraser)).assertEqual(60);
    });
    it('nonFreehandToolUsesBrushBucket', 0, () => {
      const s = new ToolSettings();
      s.setSize(PaintTool.Brush, 12);
      s.setOpacity(PaintTool.Brush, 70);
      expect(s.sizeOf(PaintTool.Fill)).assertEqual(12);
      expect(s.opacityOf(PaintTool.Text)).assertEqual(70);
      s.setSize(PaintTool.Fill, 99);
      expect(s.sizeOf(PaintTool.Brush)).assertEqual(99);
    });
    it('fillToleranceIsIndependentOfSizes', 0, () => {
      const s = new ToolSettings();
      s.fillTolerance = 55;
      expect(s.fillTolerance).assertEqual(55);
      expect(s.sizeOf(PaintTool.Fill)).assertEqual(38);
    });
  });
}
