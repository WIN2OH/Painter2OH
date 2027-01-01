import { describe, expect, it } from '@ohos/hypium';
import { SelectionSnapshot } from '../main/ets/engine/selection/SelectionMask';
import { buildSourcePatch } from '../main/ets/engine/selection/SelectionLift';

export default function selectionLiftTest(): void {
  describe('SelectionLift', () => {
    const triangle = new SelectionSnapshot(10, 20, 4, 4, [10, 20, 14, 20, 10, 24]);
    it('redPatchLeavesTransparentCornersUntouched', 0, () => {
      const patch = buildSourcePatch(new Uint8Array(64), 16, 4, 4, triangle, '#ED1C24');
      expect(patch.slice(0, 4).join(',')).assertEqual('237,28,36,255');
      expect(patch.slice(60).join(',')).assertEqual('0,0,0,0');
    });
    it('eraseMaskAndLiftUseSameOutlineWithPaddedRows', 0, () => {
      const pixels = new Uint8Array(80);
      pixels.fill(125);
      const patch = buildSourcePatch(pixels, 20, 4, 4, triangle, '');
      expect(patch[19]).assertEqual(255);
      expect(patch[31]).assertEqual(0);
      expect(pixels[23]).assertEqual(125);
      expect(pixels[35]).assertEqual(0);
      expect(pixels[36]).assertEqual(125);
    });
    it('rasterHoleIsNotFilledOrMoved', 0, () => {
      const sel = new SelectionSnapshot(5, 8, 3, 1, [], true, [0, 4], [0, 1, 2, 3]);
      const pixels = new Uint8Array(12);
      pixels.fill(255);
      const patch = buildSourcePatch(pixels, 12, 3, 1, sel, '#123456');
      expect(patch.join(',')).assertEqual('18,52,86,255,0,0,0,0,18,52,86,255');
      expect(pixels[7]).assertEqual(0);
    });
  });
}
