import { describe, expect, it } from '@ohos/hypium';
import { PaintState } from '../main/ets/model/PaintModel';
import { PaintTool } from '../main/ets/model/PaintTypes';
import { SelectionState } from '../main/ets/model/SelectionState';
import { SelectionSnapshot } from '../main/ets/engine/selection/SelectionMask';

export default function selectionStateTest(): void {
  describe('SelectionState', () => {
    it('reverseDragClipsAndRoundsOutward', 0, () => {
      const s = new SelectionState({ canvasW: 40, canvasH: 30 });
      s.setSelectionRect(45, 24.2, -49, -19);
      expect(s.x).assertEqual(0);
      expect(s.y).assertEqual(5);
      expect(s.selectionText()).assertEqual('40 × 20像素');
    });
    it('firstSmallFrameKeepsDraftUntilExplicitClear', 0, () => {
      const s = new SelectionState({ canvasW: 40, canvasH: 30 });
      s.drafting = true;
      s.setSelectionRect(8, 8, 1, 1);
      expect(s.active).assertFalse();
      expect(s.drafting).assertTrue();
      s.setSelectionRect(8, 8, 2, 2);
      expect(s.active).assertTrue();
      s.clearSelection();
      expect(s.drafting).assertFalse();
      expect(s.selectionText()).assertEqual('');
    });
    it('freePathClipsOnceAndMovesOutsideWithoutLosingVertices', 0, () => {
      const s = new SelectionState({ canvasW: 40, canvasH: 30 });
      s.setFreeSelection([-2, 3, 42, 3, 10, 33]);
      expect(s.path.join(',')).assertEqual('0,3,40,3,10,30');
      s.moveSelectionTo(-3.5, 8.9);
      expect(s.path.join(',')).assertEqual('-4,8,36,8,6,35');
      expect(s.selectionText()).assertEqual('40 × 27像素');
      s.setFreeSelection([2, 2, 3, 3]);
      expect(s.active).assertFalse();
    });
    it('rasterRunsStayLocalAndChangingShapeDropsOldMask', 0, () => {
      const s = new SelectionState({ canvasW: 40, canvasH: 30 });
      s.setFreeSelection([0, 0, 8, 0, 0, 8]);
      const v = s.maskVersion;
      s.setRasterSelection(2, 4, 6, 2, [0, 2, 6], [0, 6, 0, 2, 4, 6]);
      expect(s.path.length).assertEqual(0);
      expect(s.maskVersion).assertEqual(v + 1);
      s.moveSelectionTo(-2, 10);
      expect(s.runs.join(',')).assertEqual('0,6,0,2,4,6');
      s.setSelectionRect(3, 4, 5, 6);
      expect(s.raster).assertFalse();
      expect(s.rowOffsets.length + s.runs.length).assertEqual(0);
    });
    it('selectionUsesLiveDocumentBoundsAndIsIsolated', 0, () => {
      const a = new PaintState();
      const b = new PaintState();
      const s = a.selection;
      a.document.canvasW = 19;
      a.document.canvasH = 11;
      s.setSelectionRect(0, 0, 100, 100);
      expect(s.selectionText()).assertEqual('19 × 11像素');
      expect(b.selection.active).assertFalse();
      a.document.canvasW = 31;
      s.setSelectionRect(0, 0, 100, 100);
      expect(s.w).assertEqual(31);
    });
    it('restorePreservesOffCanvasGeometryWithoutAliasingHistory', 0, () => {
      const s = new SelectionState({ canvasW: 40, canvasH: 30 });
      const polygon = new SelectionSnapshot(-4, 0, 10, 6, [-4, 0, 6, 0, 0, 6]);
      s.restoreGeometry(polygon);
      expect(s.x).assertEqual(-4);
      expect(s.mode).assertEqual(1);
      s.path[0] = 0;
      expect(polygon.path[0]).assertEqual(-4);
      const mask = new SelectionSnapshot(0, 0, 3, 1, [], true, [0, 4], [0, 1, 2, 3]);
      s.restoreGeometry(mask);
      s.runs[1] = 2;
      s.rowOffsets[1] = 2;
      expect(mask.runs[1]).assertEqual(1);
      expect(mask.rowOffsets[1]).assertEqual(4);
      expect(s.maskVersion).assertEqual(2);
    });
    it('restoreEmptyEndsInteractionAndKeepsTransparency', 0, () => {
      const s = new SelectionState({ canvasW: 40, canvasH: 30 });
      s.setSelectionRect(1, 2, 3, 4);
      s.moving = true;
      s.transparent = true;
      s.restoreGeometry(new SelectionSnapshot(0, 0, 0, 0, []));
      expect(s.active || s.moving || s.drafting).assertFalse();
      expect(s.transparent).assertTrue();
    });
    it('leavingToolClearsGeometryButKeepsPreferences', 0, () => {
      const doc = new PaintState();
      doc.setTool(PaintTool.Select);
      const s = doc.selection;
      s.mode = 1;
      s.transparent = true;
      s.setSelectionRect(1, 2, 3, 4);
      doc.setTool(PaintTool.Pencil);
      expect(s.active).assertFalse();
      expect(s.mode).assertEqual(1);
      expect(s.transparent).assertTrue();
      s.setSelectionRect(2, 2, 4, 4);
      doc.resetDocument();
      expect(s.active).assertFalse();
    });
  });
}
