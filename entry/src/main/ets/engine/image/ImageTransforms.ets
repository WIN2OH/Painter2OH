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
import { SelectionTransformCommand } from '../commands/SelectionTransformCommand';
import { SelectionMask, SelectionSnapshot } from '../selection/SelectionMask';
import { settleSelection } from '../selection/SelectionCommands';
import { PixelShear } from './PixelShear';
import { PixelRotate } from './PixelRotate';
import { SelectionPixelTransform, SelectionTransformResult } from './SelectionPixelTransform';
import { LengthMetricsUnit } from '@kit.ArkUI';
import { layers } from '../layers/LayerState';

export class ImageTransforms {
  /** 读整幅文档像素（无位图/失败返回 null） */
  static docImage(id: number = layers.activeId): ImageData | null {
    settleSelection();
    const ctx = DocumentBitmap.contextFor(id);
    if (ctx === null) {
      return null;
    }
    const d = DocumentBitmap.density > 0 ? DocumentBitmap.density : 1;
    const w = Math.max(1, Math.round(paint.document.canvasW));
    const h = Math.max(1, Math.round(paint.document.canvasH));
    try {
      return ctx.getImageData(0, 0, w / d, h / d);
    } catch (e) {
      return null;
    }
  }

  /** 显式提供完整 RGBA 数组，像素行宽不经过 vp 取整。 */
  private static blank(w: number, h: number, pixels?: Uint8ClampedArray): ImageData | null {
    try {
      const data = pixels ?? new Uint8ClampedArray(w * h * 4);
      const img = new ImageData(w, h, data, LengthMetricsUnit.PX);
      if (img.width === w && img.height === h && img.data.length === w * h * 4) {
        return img;
      }
    } catch (e) {
      return null;
    }
    return null;
  }

  /** 提交变换（入历史；apply 内重建位图并写回像素） */
  private static commit(imgs: ImageData[], oldW: number, oldH: number,
    newW: number, newH: number, label: string): boolean {
    if (imgs.length !== layers.items.length) {
      return false;
    }
    const ids: number[] = [];
    for (const layer of layers.items) { ids.push(layer.id); }
    history.execute(new DocumentTransformCommand(ids, imgs, oldW, oldH, newW, newH, label));
    return true;
  }

  private static docImages(): ImageData[] | null {
    const result: ImageData[] = [];
    for (const layer of layers.items) {
      const img = ImageTransforms.docImage(layer.id);
      if (img === null) { return null; }
      result.push(img);
    }
    return result;
  }

  /** 提交选区级变换（画布尺寸不变，选区随实际内容更新）。 */
  private static commitSelection(sel: SelectionSnapshot,
    result: SelectionTransformResult | null, label: string): boolean {
    if (result === null) {
      return false;
    }
    const img = ImageTransforms.blank(result.width, result.height, result.pixels);
    if (img === null) {
      return false;
    }
    history.execute(new SelectionTransformCommand(img, sel, result.after, label));
    return true;
  }

  /** 裁剪到选区包围盒（无选区 = 无操作） */
  static crop(): boolean {
    // 先落地，避免用越界前的宽高裁到未选中的相邻内容。
    settleSelection();
    if (!SelectionMask.active()) {
      return false;
    }
    const oldW = Math.max(1, Math.round(paint.document.canvasW));
    const oldH = Math.max(1, Math.round(paint.document.canvasH));
    const x = Math.max(0, Math.min(oldW - 1, Math.round(paint.selection.x)));
    const y = Math.max(0, Math.min(oldH - 1, Math.round(paint.selection.y)));
    const w = Math.max(1, Math.min(oldW - x, Math.round(paint.selection.w)));
    const h = Math.max(1, Math.min(oldH - y, Math.round(paint.selection.h)));
    if (w === oldW && h === oldH && x === 0 && y === 0) {
      return false;
    }
    const sources = ImageTransforms.docImages();
    if (sources === null || sources.length === 0 || sources[0].width < 1) {
      return false;
    }
    const outputs: ImageData[] = [];
    for (const src of sources) {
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
    outputs.push(out);
    }
    return ImageTransforms.commit(outputs, oldW, oldH, w, h, 'crop');
  }

  /** 旋转（顺时针 90 / 180 / 270 度） */
  static rotate(degrees: number): boolean {
    if (SelectionMask.active()) {
      if (!layers.active.visible) { return false; }
      settleSelection();
      const src = ImageTransforms.docImage();
      if (src === null) {
        return false;
      }
      const sel = SelectionSnapshot.capture();
      const result = SelectionPixelTransform.rotate(src, sel, degrees);
      return ImageTransforms.commitSelection(sel, result, 'rotate-selection');
    }
    const oldW = Math.max(1, Math.round(paint.document.canvasW));
    const oldH = Math.max(1, Math.round(paint.document.canvasH));
    const sources = ImageTransforms.docImages();
    if (sources === null || sources.length === 0 || sources[0].width < 1) {
      return false;
    }
    const outputs: ImageData[] = [];
    for (const src of sources) {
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
      outputs.push(out);
      continue;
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
    outputs.push(out);
    }
    const isHalf = degrees === 180;
    return ImageTransforms.commit(outputs, oldW, oldH, isHalf ? oldW : oldH,
      isHalf ? oldH : oldW, degrees === 180 ? 'rotate-180' : (degrees === 270 ? 'rotate-270' : 'rotate-90'));
  }

  /**
   * 旋转自定义：任意角度（**顺时针为正**，与「向右旋转 90°」一致），画布按外接矩形扩张。
   * 90 的整数倍走上面的精确像素路径（宽高互换、无重采样）；其余角度走 PixelRotate 最近邻反解。
   * 0° 视为无操作（返回 true，不产生空命令）。
   */
  static rotateCustom(degrees: number): boolean {
    if (!Number.isFinite(degrees)) {
      return false;
    }
    let a = degrees % 360;
    if (a <= -180) {
      a += 360;
    } else if (a > 180) {
      a -= 360;
    }
    if (a === 0) {
      return true;
    }
    if (SelectionMask.active()) {
      if (!layers.active.visible) { return false; }
      settleSelection();
      const src = ImageTransforms.docImage();
      if (src === null) {
        return false;
      }
      const sel = SelectionSnapshot.capture();
      const result = a === 90 || a === 180 || a === -90
        ? SelectionPixelTransform.rotate(src, sel, a === -90 ? 270 : a)
        : SelectionPixelTransform.rotate(src, sel, a);
      return ImageTransforms.commitSelection(sel, result, 'rotate-selection');
    }
    if (a === 90 || a === 180 || a === -90) {
      return ImageTransforms.rotate(a === -90 ? 270 : a);
    }
    const oldW = Math.max(1, Math.round(paint.document.canvasW));
    const oldH = Math.max(1, Math.round(paint.document.canvasH));
    const sources = ImageTransforms.docImages();
    if (sources === null || sources.length === 0 || sources[0].width < 1 || sources[0].height < 1) {
      return false;
    }
    const outputs: ImageData[] = [];
    for (const src of sources) {
      const r = PixelRotate.rotate(src.data, src.width, src.height, a);
      if (r === null) { return false; }
      const out = ImageTransforms.blank(r.w, r.h, r.out);
      if (out === null) { return false; }
      outputs.push(out);
    }
    const nw = outputs[0].width;
    const nh = outputs[0].height;
    return ImageTransforms.commit(outputs, oldW, oldH, nw, nh, 'rotate-custom');
  }

  /** 翻转：horizontal=true 左右翻转，false 上下翻转 */
  static flip(horizontal: boolean): boolean {
    if (SelectionMask.active()) {
      if (!layers.active.visible) { return false; }
      settleSelection();
      const src = ImageTransforms.docImage();
      if (src === null) {
        return false;
      }
      const sel = SelectionSnapshot.capture();
      const result = SelectionPixelTransform.flip(src, sel, horizontal);
      return ImageTransforms.commitSelection(sel, result, horizontal ? 'flip-selection-h' : 'flip-selection-v');
    }
    const oldW = Math.max(1, Math.round(paint.document.canvasW));
    const oldH = Math.max(1, Math.round(paint.document.canvasH));
    const sources = ImageTransforms.docImages();
    if (sources === null || sources.length === 0 || sources[0].width < 1) {
      return false;
    }
    const outputs: ImageData[] = [];
    for (const src of sources) {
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
    outputs.push(out);
    }
    return ImageTransforms.commit(outputs, oldW, oldH, oldW, oldH, horizontal ? 'flip-h' : 'flip-v');
  }

  /**
   * 重设大小 + 倾斜：目标像素尺寸缩放（最近邻，保持硬像素语义）+ 水平/垂直倾斜（度）。
   * 倾斜为**纯行列平移**（无重采样）：水平 = 逐行平移、垂直 = 逐列平移，画布按需要扩张，
   * 连续倾斜不缩小、不裁切。读写走 getImageData/putImageData 通道（与裁剪/旋转/翻转同源，
   * 文档位图上的 drawImage(PixelMap) 实测空白，故不用），纯平移算法在 PixelShear。
   */
  static resizeSkew(width: number, height: number, skewX: number, skewY: number): boolean {
    const oldW = Math.max(1, Math.round(paint.document.canvasW));
    const oldH = Math.max(1, Math.round(paint.document.canvasH));
    const a = Math.max(-89, Math.min(89, isNaN(skewX) ? 0 : skewX));
    const b = Math.max(-89, Math.min(89, isNaN(skewY) ? 0 : skewY));
    // 非法宽高回退为当前尺寸（对话框已校验，此处防御非有限值导致 NaN 尺寸）
    const tw = (isNaN(width) || width <= 0) ? oldW : Math.max(1, Math.min(10000, Math.round(width)));
    const th = (isNaN(height) || height <= 0) ? oldH : Math.max(1, Math.min(10000, Math.round(height)));
    const sources = ImageTransforms.docImages();
    if (sources === null || sources.length === 0 || sources[0].width < 1 || sources[0].height < 1) {
      return false;
    }
    const sw = sources[0].width;
    const sh = sources[0].height;
    // 无变化：不产生空命令
    if (tw === sw && th === sh && a === 0 && b === 0) {
      return true;
    }
    const outputs: ImageData[] = [];
    let outW = 0;
    let outH = 0;
    for (const src of sources) {
      const r = PixelShear.resizeAndShear(src.data, src.width, src.height, tw, th, a, b);
      if (r === null) { return false; }
      const out = ImageTransforms.blank(r.w, r.h, r.out);
      if (out === null) { return false; }
      outputs.push(out);
      outW = r.w;
      outH = r.h;
    }
    return ImageTransforms.commit(outputs, oldW, oldH, outW, outH, 'resize-skew');
  }
}
