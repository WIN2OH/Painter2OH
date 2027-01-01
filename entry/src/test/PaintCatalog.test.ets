import { describe, expect, it } from '@ohos/hypium';
import { PaintState } from '../main/ets/model/PaintModel';
import { BrushKind, PaintShape } from '../main/ets/model/PaintTypes';
import { BRUSH_ITEMS } from '../main/ets/model/BrushCatalog';
import { SHAPE_ROWS } from '../main/ets/model/ShapeCatalog';
import { PALETTE_ROW3 } from '../main/ets/model/ColorPalette';

export default function paintCatalogTest(): void {
  describe('PaintCatalog', () => {
    it('brushDisplayOrderIsIndependentOfEnumOrder', 0, () => {
      const order: BrushKind[] = [BrushKind.Round, BrushKind.CalligraphyBrush, BrushKind.CalligraphyPen,
        BrushKind.Airbrush, BrushKind.Oil, BrushKind.Crayon, BrushKind.Marker, BrushKind.NaturalPencil,
        BrushKind.Watercolor];
      expect(BRUSH_ITEMS.length).assertEqual(order.length);
      for (let i = 0; i < order.length; i++) {
        expect(BRUSH_ITEMS[i].kind).assertEqual(order[i]);
      }
    });
    it('shapeGridHasNoDuplicateOrMissingShapes', 0, () => {
      const shapes = new Set<PaintShape>();
      for (const row of SHAPE_ROWS) {
        for (const item of row) {
          expect(shapes.has(item.shape)).assertFalse();
          shapes.add(item.shape);
        }
      }
      expect(shapes.size).assertEqual(23);
    });
    it('customPaletteDoesNotMutateTemplateOrOtherDocuments', 0, () => {
      const first = new PaintState();
      const second = new PaintState();
      first.customPalette[0] = '#123456';
      expect(second.customPalette.length).assertEqual(10);
      expect(second.customPalette[0]).assertEqual('');
      expect(PALETTE_ROW3[0]).assertEqual('');
    });
  });
}
