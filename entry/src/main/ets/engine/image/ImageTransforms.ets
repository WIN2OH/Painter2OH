/**
 * 图像变换入口（图像组：裁剪 / 翻转 / 旋转 / 重设大小与倾斜）。
 *
 * 实现方式：**纯像素运算**（`getImageData` 读文档位图 → 数组搬运/映射 → `putImageData` 写回）。
 * 之所以不用「离屏画布 + drawImage + translate/rotate」：实测该路径在文档位图（OffscreenCanvas）
 * 上会产出空白内容（裁剪/移动都出现目标区为空），而 getImageData/putImageData 通道
 * 已被油漆桶（PixelOps.floodFill）长期验证可靠。倾斜的重采样/平移纯算法见 PixelShear。
 *
 * 坐标语义：文档位图物理尺寸 = 文档像素（1:1），而 getImageData 按 vp 取区域
 * （vp = 像素 / density），所以整幅读取用 (0,0,W/d,H/d)，拿到的 ImageData 正好是 W×H 像素。
 */
import { history } from '../PaintCommand';
import { paint } from '../../model/PaintModel';
import { DocumentBitmap } from '../render/DocumentBitmap';
import { DocumentTransformCommand } from '../commands/DocumentTransformCommand';
import { SelectionMask } from '../selection/SelectionMask';
import { PixelShear } from './PixelShear';
import { LengthMetricsUnit } from '@kit.ArkUI';

export class ImageTransforms {
  /** 读整幅文档像素（无位图/失败返回 null） */
  static docImage(): ImageData | null {
    const ctx = DocumentBitmap.ctx;
    if (ctx === null) {
      return null;
    }
    const d = DocumentBitmap.density > 0 ? DocumentBitmap.density : 1;
    const w = Math.max(1, Math.round(paint.canvasW));
    const h = Math.max(1, Math.round(paint.canvasH));
    try {
      return ctx.getImageData(0, 0, w / d, h / d);
    } catch (e) {
      return null;
    }
  }

  /** 缓冲像素 ↔ 文档像素 的比例（getImageData 返回尺寸可能不等于文档像素数） */
  private static ratio(img: ImageData, docSize: number): number {
    const r = docSize / Math.max(1, img.width);
    return r > 0 && isFinite(r) ? r : 1;
  }

  /**
   * 新建空白像素缓冲（尺寸按文档像素给出）。实测 createImageData 参数按 vp 解释、
   * 返回的 ImageData 是物理像素（createImageData(1152,648) → 2304x1296 @density2），
   * 必须传 w/d、h/d 才能与 getImageData 的「文档像素」缓冲对齐，否则写回错行、内容重复。
   */
  private static blank(w: number, h: number): ImageData | null {
    const ctx = DocumentBitmap.ctx;
    if (ctx === null) {
      return null;
    }
    try {
      // 显式 PX：createImageData 默认按 vp，会在 density=2 时得到 2×宽高；
      // ImageData 的 PX 构造确保缓冲像素严格等于文档像素，连续倾斜不会缩放/错行。
      const img = new ImageData(w, h, undefined, LengthMetricsUnit.PX);
      const data = img.data;
      for (let i = 0; i + 3 < data.length; i += 4) {
        data[i] = 0;
        data[i + 1] = 0;
        data[i + 2] = 0;
        data[i + 3] = 0;
      }
      return img;
    } catch (e) {
      return null;
    }
  }

  /** 提交变换（入历史；apply 内重建位图并写回像素） */
  private static commit(img: ImageData | null, oldW: number, oldH: number,
    newW: number, newH: number, label: string): boolean {
    if (img === null) {
      return false;
    }
    history.execute(new DocumentTransformCommand(img, oldW, oldH, newW, newH, label));
    return true;
  }

  /** 裁剪到选区包围盒（无选区 = 无操作） */
  static crop(): boolean {
    if (!SelectionMask.active()) {
      return false;
    }
    const oldW = Math.max(1, Math.round(paint.canvasW));
    const oldH = Math.max(1, Math.round(paint.canvasH));
    const x = Math.max(0, Math.min(oldW - 1, Math.round(paint.selX)));
    const y = Math.max(0, Math.min(oldH - 1, Math.round(paint.selY)));
    const w = Math.max(1, Math.min(oldW - x, Math.round(paint.selW)));
    const h = Math.max(1, Math.min(oldH - y, Math.round(paint.selH)));
    if (w === oldW && h === oldH && x === 0 && y === 0) {
      return false;
    }
    const src = ImageTransforms.docImage();
    if (src === null || src.width < 1) {
      return false;
    }
    // 文档坐标 → 缓冲像素
    const fx = src.width / oldW;
    const fy = src.height / oldH;
    const bx = Math.round(x * fx);
    const by = Math.round(y * fy);
    const bw = Math.max(1, Math.round(w * fx));
    const bh = Math.max(1, Math.round(h * fy));
    const out = ImageTransforms.blank(bw, bh);
    if (out === null) {
      return false;
    }
    const sw = src.width;
    const sd = src.data;
    const od = out.data;
    for (let row = 0; row < bh; row++) {
      for (let col = 0; col < bw; col++) {
        const si = ((row + by) * sw + (col + bx)) * 4;
        const di = (row * bw + col) * 4;
        od[di] = sd[si];
        od[di + 1] = sd[si + 1];
        od[di + 2] = sd[si + 2];
        od[di + 3] = sd[si + 3];
      }
    }
    return ImageTransforms.commit(out, oldW, oldH, Math.max(1, Math.round(bw / fx)), Math.max(1, Math.round(bh / fy)), 'crop');
  }

  /** 旋转（顺时针 90 / 180 / 270 度） */
  static rotate(degrees: number): boolean {
    const oldW = Math.max(1, Math.round(paint.canvasW));
    const oldH = Math.max(1, Math.round(paint.canvasH));
    const src = ImageTransforms.docImage();
    if (src === null || src.width < 1) {
      return false;
    }
    const sw = src.width;
    const sh = src.height;
    const sd = src.data;
    if (degrees === 180) {
      const out = ImageTransforms.blank(sw, sh);
      if (out === null) {
        return false;
      }
      const od = out.data;
      for (let y = 0; y < sh; y++) {
        for (let x = 0; x < sw; x++) {
          const si = (y * sw + x) * 4;
          const di = ((sh - 1 - y) * sw + (sw - 1 - x)) * 4;
          od[di] = sd[si];
          od[di + 1] = sd[si + 1];
          od[di + 2] = sd[si + 2];
          od[di + 3] = sd[si + 3];
        }
      }
      return ImageTransforms.commit(out, oldW, oldH, oldW, oldH, 'rotate-180');
    }
    // 90 / 270：宽高互换。顺时针 90：新(x', y') = 旧(x = y', y = sh-1-x')
    const nw = sh;
    const nh = sw;
    const out = ImageTransforms.blank(nw, nh);
    if (out === null) {
      return false;
    }
    const od = out.data;
    const clockwise = degrees !== 270;
    for (let y = 0; y < nh; y++) {
      for (let x = 0; x < nw; x++) {
        const sx = clockwise ? y : (nh - 1 - y);
        const sy = clockwise ? (sh - 1 - x) : x;
        const si = (sy * sw + sx) * 4;
        const di = (y * nw + x) * 4;
        od[di] = sd[si];
        od[di + 1] = sd[si + 1];
        od[di + 2] = sd[si + 2];
        od[di + 3] = sd[si + 3];
      }
    }
    return ImageTransforms.commit(out, oldW, oldH, nw, nh, clockwise ? 'rotate-90' : 'rotate-270');
  }

  /** 翻转：horizontal=true 左右翻转，false 上下翻转 */
  static flip(horizontal: boolean): boolean {
    const oldW = Math.max(1, Math.round(paint.canvasW));
    const oldH = Math.max(1, Math.round(paint.canvasH));
    const src = ImageTransforms.docImage();
    if (src === null || src.width < 1) {
      return false;
    }
    const sw = src.width;
    const sh = src.height;
    const sd = src.data;
    const out = ImageTransforms.blank(sw, sh);
    if (out === null) {
      return false;
    }
    const od = out.data;
    for (let y = 0; y < sh; y++) {
      for (let x = 0; x < sw; x++) {
        const sx = horizontal ? (sw - 1 - x) : x;
        const sy = horizontal ? y : (sh - 1 - y);
        const si = (sy * sw + sx) * 4;
        const di = (y * sw + x) * 4;
        od[di] = sd[si];
        od[di + 1] = sd[si + 1];
        od[di + 2] = sd[si + 2];
        od[di + 3] = sd[si + 3];
      }
    }
    return ImageTransforms.commit(out, oldW, oldH, oldW, oldH, horizontal ? 'flip-h' : 'flip-v');
  }

  /**
   * 重设大小 + 倾斜：目标像素尺寸缩放（最近邻，保持硬像素语义）+ 水平/垂直倾斜（度）。
   * 倾斜为**纯行列平移**（无重采样）：水平 = 逐行平移、垂直 = 逐列平移，画布按需要扩张，
   * 连续倾斜不缩小、不裁切。读写走 getImageData/putImageData 通道（与裁剪/旋转/翻转同源，
   * 文档位图上的 drawImage(PixelMap) 实测空白，故不用），纯平移算法在 PixelShear。
   */
  static resizeSkew(width: number, height: number, skewX: number, skewY: number): boolean {
    const oldW = Math.max(1, Math.round(paint.canvasW));
    const oldH = Math.max(1, Math.round(paint.canvasH));
    const a = Math.max(-89, Math.min(89, isNaN(skewX) ? 0 : skewX));
    const b = Math.max(-89, Math.min(89, isNaN(skewY) ? 0 : skewY));
    // 非法宽高回退为当前尺寸（对话框已校验，此处防御非有限值导致 NaN 尺寸）
    const tw = (isNaN(width) || width <= 0) ? oldW : Math.max(1, Math.min(10000, Math.round(width)));
    const th = (isNaN(height) || height <= 0) ? oldH : Math.max(1, Math.min(10000, Math.round(height)));
    const src = ImageTransforms.docImage();
    if (src === null || src.width < 1 || src.height < 1) {
      return false;
    }
    const sw = src.width;
    const sh = src.height;
    // 无变化：不产生空命令
    if (tw === sw && th === sh && a === 0 && b === 0) {
      return true;
    }
    const r = PixelShear.resizeAndShear(src.data, sw, sh, tw, th, a, b);
    if (r === null) {
      return false;
    }
    const out = ImageTransforms.blank(r.w, r.h);
    if (out === null) {
      return false;
    }
    // blank 返回的缓冲可能因 density 对齐而 ≥ r.w×r.h（奇数尺寸），只填 r.out 长度，其余保持透明
    const od = out.data;
    const n = Math.min(od.length, r.out.length);
    for (let i = 0; i < n; i++) {
      od[i] = r.out[i];
    }
    return ImageTransforms.commit(out, oldW, oldH, r.w, r.h, 'resize-skew');
  }
}
