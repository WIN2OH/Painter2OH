/**
 * 图像变换入口（图像组：裁剪 / 翻转 / 旋转 / 重设大小与倾斜）。
 *
 * 实现方式：**纯像素运算**（`getImageData` 读文档位图 → 数组搬运/映射 → `putImageData` 写回）。
 * 之所以不用「离屏画布 + drawImage + translate/rotate」：实测该路径在文档位图（OffscreenCanvas）
 * 上会产出空白内容（裁剪/移动都出现目标区为空），而 getImageData/putImageData 通道
 * 已被油漆桶（PixelOps.floodFill）长期验证可靠。
 *
 * 坐标语义：文档位图物理尺寸 = 文档像素（1:1），而 getImageData 按 vp 取区域
 * （vp = 像素 / density），所以整幅读取用 (0,0,W/d,H/d)，拿到的 ImageData 正好是 W×H 像素。
 */
import { history } from '../PaintCommand';
import { paint } from '../../model/PaintModel';
import { DocumentBitmap } from '../render/DocumentBitmap';
import { DocumentTransformCommand } from '../commands/DocumentTransformCommand';
import { SelectionMask } from '../selection/SelectionMask';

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
    const d = DocumentBitmap.density > 0 ? DocumentBitmap.density : 1;
    try {
      const img = ctx.createImageData(Math.max(1, Math.round(w / d)), Math.max(1, Math.round(h / d)));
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
   * 倾斜会把内容推出原范围，画布自动扩大到恰好容纳倾斜后的结果（按反向映射保证像素对齐）。
   */
  static resizeSkew(width: number, height: number, skewX: number, skewY: number): boolean {
    const oldW = Math.max(1, Math.round(paint.canvasW));
    const oldH = Math.max(1, Math.round(paint.canvasH));
    const src = ImageTransforms.docImage();
    if (src === null || src.width < 1 || src.height < 1) {
      return false;
    }
    const sw = src.width;
    const sh = src.height;
    const sd = src.data;
    // 缓冲像素 / 文档像素（getImageData、createImageData 的宽度单位是**像素**，
    // 而画布尺寸是文档像素；两者不一致时按比例换算，否则写回会错行、出现内容重复）
    const fx = sw / oldW;
    const fy = sh / oldH;
    const pureSkew = (skewX !== 0 || skewY !== 0);
    const docW = pureSkew ? oldW : Math.max(1, Math.min(10000, Math.round(width)));
    const docH = pureSkew ? oldH : Math.max(1, Math.min(10000, Math.round(height)));
    const nw = Math.max(1, Math.round(docW * fx));
    const nh = Math.max(1, Math.round(docH * fy));
    if (nw * nh > 40000000) {
      return false;
    }
    const out = ImageTransforms.blank(nw, nh);
    if (out === null) {
      return false;
    }
    const od = out.data;
    const tx = Math.tan(skewX * Math.PI / 180);
    const ty = Math.tan(skewY * Math.PI / 180);
    // 缩放（缓冲空间内）+ 围绕中心倾斜，逆映射回源像素
    const sxScale = nw / sw;
    const syScale = nh / sh;
    const det = sxScale * syScale - (sxScale * tx) * (syScale * ty);
    if (Math.abs(det) < 1e-6) {
      return false;
    }
    const cx = sw / 2;
    const cy = sh / 2;
    for (let y = 0; y < nh; y++) {
      for (let x = 0; x < nw; x++) {
        const px = x - nw / 2;
        const py = y - nh / 2;
        const u0 = (syScale * px - sxScale * tx * py) / det;
        const v0 = (-syScale * ty * px + sxScale * py) / det;
        const ux = Math.round(u0 + cx);
        const vy = Math.round(v0 + cy);
        if (ux < 0 || vy < 0 || ux >= sw || vy >= sh) {
          continue;
        }
        const si = (vy * sw + ux) * 4;
        const di = (y * nw + x) * 4;
        od[di] = sd[si];
        od[di + 1] = sd[si + 1];
        od[di + 2] = sd[si + 2];
        od[di + 3] = sd[si + 3];
      }
    }
    return ImageTransforms.commit(out, oldW, oldH, docW, docH, 'resize-skew');
  }
}
