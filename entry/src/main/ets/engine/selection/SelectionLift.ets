import { SelectionMask, SelectionSnapshot } from './SelectionMask';

/** 同一次采样生成浮块和原位补片。补片外透明；擦除模式仅使用补片的 alpha。 */
export function buildSourcePatch(pixels: Uint8Array, stride: number, w: number, h: number,
  sel: SelectionSnapshot, fillColor: string): Uint8Array {
  const patch = new Uint8Array(w * h * 4);
  const rgb = fillColor === '' ? 0 : parseInt(fillColor.slice(-6), 16);
  for (let y = 0; y < h; y++) {
    const docY = sel.y + Math.floor(y * sel.h / h);
    for (let x = 0; x < w; x++) {
      const docX = sel.x + Math.floor(x * sel.w / w);
      if (SelectionMask.hit(sel, docX, docY)) {
        const p = (y * w + x) * 4;
        patch[p] = (rgb >> 16) & 255;
        patch[p + 1] = (rgb >> 8) & 255;
        patch[p + 2] = rgb & 255;
        patch[p + 3] = 255;
      } else {
        const i = y * stride + x * 4;
        pixels.fill(0, i, i + 4);
      }
    }
  }
  return patch;
}
