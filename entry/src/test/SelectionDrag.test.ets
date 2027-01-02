import { describe, it, expect, beforeEach, afterEach } from '@ohos/hypium';
import { paint } from '../main/ets/model/PaintModel';
import { ToolEvent } from '../main/ets/engine/tools/ToolRegistry';
import { SelectionDrag } from '../main/ets/engine/input/SelectionDrag';

export default function selectionDragTest(): void {
  describe('SelectionDrag', () => {
    let zoom: number = 100;
    beforeEach(() => {
      zoom = paint.viewport.zoom;
      paint.viewport.zoom = 100;
      paint.selection.setSelectionRect(100, 100, 200, 150);
    });
    afterEach(() => {
      paint.selection.clearSelection();
      paint.viewport.zoom = zoom;
    });

    // 本地测试没有位图上下文，验证框几何与手势归属，像素由模拟器验证。
    it('fastResizeIncludesFirstFrame', 0, () => {
      const drag = new SelectionDrag();
      expect(drag.begin(new ToolEvent(345, 270), new ToolEvent(300, 250))).assertTrue();
      expect(paint.selection.w).assertEqual(245);
      expect(paint.selection.h).assertEqual(170);
      drag.update(new ToolEvent(360, 280));
      expect(paint.selection.w).assertEqual(260);
      expect(paint.selection.h).assertEqual(180);
      drag.finish(false);
    });
    it('fastRotationStartsOnOriginalGrip', 0, () => {
      const drag = new SelectionDrag();
      expect(drag.begin(new ToolEvent(235, 105), new ToolEvent(200, 83))).assertTrue();
      drag.finish(true);
    });
    it('movingAcrossGripDoesNotStartResize', 0, () => {
      const drag = new SelectionDrag();
      expect(drag.begin(new ToolEvent(300, 250), new ToolEvent(260, 210))).assertFalse();
    });
  });
}
