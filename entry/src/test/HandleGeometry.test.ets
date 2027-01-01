import { describe, expect, it } from '@ohos/hypium';
import { HandleGeometry } from '../main/ets/engine/input/HandleGeometry';
import { ToolEvent } from '../main/ets/engine/tools/ToolRegistry';

// 独立列出实际抓取位置、拖动后的宽高与原点平移。选框左上角为 (20, 30)。
function verifyDrag(z: number, gap: number, d: number): void {
  const left = 20 - gap;
  const right = 120 + gap;
  const top = 30 - gap;
  const bottom = 110 + gap;
  const cases: number[][] = [
    [left, top, 100 - d, 80 - d, -d, -d],
    [70, top, 100, 80 - d, 0, -d],
    [right, top, 100 + d, 80 - d, 0, -d],
    [left, 70, 100 - d, 80, -d, 0],
    [right, 70, 100 + d, 80, 0, 0],
    [left, bottom, 100 - d, 80 + d, -d, 0],
    [70, bottom, 100, 80 + d, 0, 0],
    [right, bottom, 100 + d, 80 + d, 0, 0]
  ];
  for (let i = 0; i < cases.length; i++) {
    const row = cases[i];
    const start = new ToolEvent(row[0], row[1]);
    const hit = HandleGeometry.hit(start, 20, 30, 100, 80, 10 / z, gap);
    expect(hit).assertEqual(i);
    const bounds = new HandleGeometry();
    bounds.begin(i, start, 100, 80);
    const end = new ToolEvent(start.x + d, start.y + d);
    const w = bounds.widthAt(end);
    const h = bounds.heightAt(end);
    expect(Math.abs(w - row[2]) < 1e-9).assertTrue();
    expect(Math.abs(h - row[3]) < 1e-9).assertTrue();
    expect(Math.abs(bounds.shiftX(w) - row[4]) < 1e-9).assertTrue();
    expect(Math.abs(bounds.shiftY(h) - row[5]) < 1e-9).assertTrue();
  }
}

export default function handleGeometryTest(): void {
  describe('HandleGeometry', () => {
    for (const z of [0.125, 1, 10]) {
      for (const gap of [0, 3.5 / z]) {
        for (const d of [-130, -4, 0, 6, 150]) {
          it(`eightHandles_zoom${z}_gap${gap}_delta${d}`, 0, () => {
            verifyDrag(z, gap, d);
          });
        }
      }
    }
    it('inclusiveRadiusAndMiss', 0, () => {
      expect(HandleGeometry.hit(new ToolEvent(14, 22), 20, 30, 100, 80, 10)).assertEqual(0);
      expect(HandleGeometry.hit(new ToolEvent(14, 21), 20, 30, 100, 80, 10)).assertEqual(-1);
    });
    it('equalDistancesPreferLaterHandle', 0, () => {
      expect(HandleGeometry.hit(new ToolEvent(45, 30), 20, 30, 100, 80, 25)).assertEqual(1);
    });
    it('successiveMovesUseOriginalAnchorAndIndependentAxes', 0, () => {
      const bounds = new HandleGeometry();
      bounds.begin(0, new ToolEvent(20, 30), 100, 80);
      expect(bounds.widthAt(new ToolEvent(30, 12))).assertEqual(90);
      const end = new ToolEvent(15, 50);
      expect(bounds.widthAt(end)).assertEqual(105);
      expect(bounds.heightAt(end)).assertEqual(60);
    });
  });
}
