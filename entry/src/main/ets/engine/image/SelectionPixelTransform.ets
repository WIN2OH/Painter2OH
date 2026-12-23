/**
 * 选区级像素变换：把选区内容从文档位图抬起，变换后再按实际掩码写回。
 * 坐标系与 SelectionMask 一致（文档像素、选区包围盒本地坐标），不改变画布尺寸。
 */
import { SelectionMask, SelectionSnapshot } from '../selection/SelectionMask';
import { PixelRotate } from './PixelRotate';

class LocalPixels {
  data: Uint8ClampedArray;
  mask: Uint8Array;
  w: number;
  h: number;

  constructor(data: Uint8ClampedArray, mask: Uint8Array, w: number, h: number) {
    this.data = data;
    this.mask = mask;
    this.w = w;
    this.h = h;
  }
}

export class SelectionTransformResult {
  pixels: Uint8ClampedArray;
  width: number;
  height: number;
  after: SelectionSnapshot;

  constructor(pixels: Uint8ClampedArray, width: number, height: number, after: SelectionSnapshot) {
    this.pixels = pixels;
    this.width = width;
    this.height = height;
    this.after = after;
  }
}

export class SelectionPixelTransform {
  /** 旋转选区内容（顺时针为正；画布尺寸不变，超出画布的内容裁掉）。 */
  static rotate(src: ImageData, sel: SelectionSnapshot, degrees: number): SelectionTransformResult | null {
    const local = SelectionPixelTransform.extract(src, sel);
    if (local === null) {
      return null;
    }
    const turned = SelectionPixelTransform.turn(local, degrees, false, false);
    if (turned === null) {
      return null;
    }
    const tx = Math.round(sel.x + (sel.w - turned.w) / 2);
    const ty = Math.round(sel.y + (sel.h - turned.h) / 2);
    return SelectionPixelTransform.writeBack(src, local, turned, sel, tx, ty);
  }

  /** 翻转选区内容：horizontal=true 左右翻转，false 上下翻转。 */
  static flip(src: ImageData, sel: SelectionSnapshot, horizontal: boolean): SelectionTransformResult | null {
    const local = SelectionPixelTransform.extract(src, sel);
    if (local === null) {
      return null;
    }
    const turned = SelectionPixelTransform.turn(local, 0, horizontal, !horizontal);
    if (turned === null) {
      return null;
    }
    return SelectionPixelTransform.writeBack(src, local, turned, sel,
      Math.round(sel.x), Math.round(sel.y));
  }

  /** 从整幅文档像素里提取选区本地内容，同时保留原始选区掩码。 */
  private static extract(src: ImageData, sel: SelectionSnapshot): LocalPixels | null {
    const sx = Math.max(0, Math.round(sel.x));
    const sy = Math.max(0, Math.round(sel.y));
    const sw = Math.min(src.width - sx, Math.max(1, Math.round(sel.w)));
    const sh = Math.min(src.height - sy, Math.max(1, Math.round(sel.h)));
    if (sw <= 0 || sh <= 0) {
      return null;
    }
    const data = new Uint8ClampedArray(sw * sh * 4);
    const mask = new Uint8Array(sw * sh);
    for (let y = 0; y < sh; y++) {
      for (let x = 0; x < sw; x++) {
        if (!SelectionMask.hit(sel, sx + x, sy + y)) {
          continue;
        }
        const i = y * sw + x;
        const si = ((sy + y) * src.width + (sx + x)) * 4;
        mask[i] = 255;
        data[i * 4] = src.data[si];
        data[i * 4 + 1] = src.data[si + 1];
        data[i * 4 + 2] = src.data[si + 2];
        data[i * 4 + 3] = src.data[si + 3];
      }
    }
    return new LocalPixels(data, mask, sw, sh);
  }

  /** 离散/任意角度变换；掩码与内容使用同一套采样。 */
  private static turn(local: LocalPixels, degrees: number,
    flipH: boolean, flipV: boolean): LocalPixels | null {
    let cur = local;
    if (flipH || flipV) {
      cur = SelectionPixelTransform.flipLocal(cur, flipH, flipV);
    }
    if (degrees === 0) {
      return cur;
    }
    if (degrees === 90 || degrees === 180 || degrees === 270) {
      return SelectionPixelTransform.rotateDiscrete(cur, degrees);
    }
    const maskRgba = new Uint8ClampedArray(cur.w * cur.h * 4);
    for (let i = 0; i < cur.mask.length; i++) {
      if (cur.mask[i] !== 0) {
        maskRgba[i * 4] = 255;
        maskRgba[i * 4 + 1] = 255;
        maskRgba[i * 4 + 2] = 255;
        maskRgba[i * 4 + 3] = 255;
      }
    }
    const dataR = PixelRotate.rotate(cur.data, cur.w, cur.h, degrees);
    const maskR = PixelRotate.rotate(maskRgba, cur.w, cur.h, degrees);
    if (dataR === null || maskR === null || dataR.w !== maskR.w || dataR.h !== maskR.h) {
      return null;
    }
    const mask = new Uint8Array(dataR.w * dataR.h);
    for (let i = 0; i < mask.length; i++) {
      if (maskR.out[i * 4 + 3] !== 0) {
        mask[i] = 255;
      }
    }
    return new LocalPixels(dataR.out, mask, dataR.w, dataR.h);
  }

  private static flipLocal(local: LocalPixels, horizontal: boolean, vertical: boolean): LocalPixels {
    const data = new Uint8ClampedArray(local.data.length);
    const mask = new Uint8Array(local.mask.length);
    for (let y = 0; y < local.h; y++) {
      const sy = vertical ? local.h - 1 - y : y;
      for (let x = 0; x < local.w; x++) {
        const sx = horizontal ? local.w - 1 - x : x;
        const di = y * local.w + x;
        const si = sy * local.w + sx;
        mask[di] = local.mask[si];
        data[di * 4] = local.data[si * 4];
        data[di * 4 + 1] = local.data[si * 4 + 1];
        data[di * 4 + 2] = local.data[si * 4 + 2];
        data[di * 4 + 3] = local.data[si * 4 + 3];
      }
    }
    return new LocalPixels(data, mask, local.w, local.h);
  }

  private static rotateDiscrete(local: LocalPixels, degrees: number): LocalPixels {
    const swap = degrees !== 180;
    const nw = swap ? local.h : local.w;
    const nh = swap ? local.w : local.h;
    const data = new Uint8ClampedArray(nw * nh * 4);
    const mask = new Uint8Array(nw * nh);
    for (let y = 0; y < nh; y++) {
      for (let x = 0; x < nw; x++) {
        let sx = x;
        let sy = y;
        if (degrees === 90) {
          sx = y;
          sy = local.h - 1 - x;
        } else if (degrees === 180) {
          sx = local.w - 1 - x;
          sy = local.h - 1 - y;
        } else if (degrees === 270) {
          sx = local.w - 1 - y;
          sy = x;
        }
        const di = y * nw + x;
        const si = sy * local.w + sx;
        mask[di] = local.mask[si];
        data[di * 4] = local.data[si * 4];
        data[di * 4 + 1] = local.data[si * 4 + 1];
        data[di * 4 + 2] = local.data[si * 4 + 2];
        data[di * 4 + 3] = local.data[si * 4 + 3];
      }
    }
    return new LocalPixels(data, mask, nw, nh);
  }

  /** 清掉原选区后把变换结果写回画布，并生成落地后的实际选区。 */
  private static writeBack(src: ImageData, source: LocalPixels, turned: LocalPixels,
    sel: SelectionSnapshot, tx: number, ty: number): SelectionTransformResult | null {
    const out = new Uint8ClampedArray(src.data);
    const sx = Math.max(0, Math.round(sel.x));
    const sy = Math.max(0, Math.round(sel.y));
    for (let y = 0; y < source.h; y++) {
      for (let x = 0; x < source.w; x++) {
        if (source.mask[y * source.w + x] === 0) {
          continue;
        }
        const i = ((sy + y) * src.width + sx + x) * 4;
        out[i] = 255;
        out[i + 1] = 255;
        out[i + 2] = 255;
        out[i + 3] = 255;
      }
    }
    for (let y = 0; y < turned.h; y++) {
      const dy = ty + y;
      if (dy < 0 || dy >= src.height) {
        continue;
      }
      for (let x = 0; x < turned.w; x++) {
        const dx = tx + x;
        if (dx < 0 || dx >= src.width || turned.mask[y * turned.w + x] === 0) {
          continue;
        }
        const si = (y * turned.w + x) * 4;
        if (turned.data[si + 3] === 0) {
          continue;
        }
        const di = (dy * src.width + dx) * 4;
        out[di] = turned.data[si];
        out[di + 1] = turned.data[si + 1];
        out[di + 2] = turned.data[si + 2];
        out[di + 3] = turned.data[si + 3];
      }
    }
    const after = SelectionPixelTransform.maskSnapshot(turned, tx, ty);
    return new SelectionTransformResult(out, src.width, src.height, after);
  }

  /** 变换后的掩码转成逐行区间选区；孔洞/任意角度的透明角落都按实际形状保留。 */
  private static maskSnapshot(local: LocalPixels, tx: number, ty: number): SelectionSnapshot {
    let minX = local.w;
    let minY = local.h;
    let maxX = -1;
    let maxY = -1;
    for (let y = 0; y < local.h; y++) {
      for (let x = 0; x < local.w; x++) {
        if (local.mask[y * local.w + x] === 0) {
          continue;
        }
        if (x < minX) {
          minX = x;
        }
        if (x > maxX) {
          maxX = x;
        }
        if (y < minY) {
          minY = y;
        }
        if (y > maxY) {
          maxY = y;
        }
      }
    }
    if (maxX < minX || maxY < minY) {
      return new SelectionSnapshot(0, 0, 0, 0, [], false);
    }
    const w = maxX - minX + 1;
    const h = maxY - minY + 1;
    const runs: number[] = [];
    const offsets: number[] = [0];
    for (let y = minY; y <= maxY; y++) {
      let start = -1;
      for (let x = minX; x <= maxX; x++) {
        const on = local.mask[y * local.w + x] !== 0;
        if (on && start < 0) {
          start = x;
        }
        if (!on && start >= 0) {
          runs.push(start - minX, x - minX);
          start = -1;
        }
      }
      if (start >= 0) {
        runs.push(start - minX, w);
      }
      offsets.push(runs.length);
    }
    return new SelectionSnapshot(tx + minX, ty + minY, w, h, [], true, offsets, runs).clippedToCanvas();
  }
}
