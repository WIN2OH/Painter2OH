/**
 * 纯像素算法：最近邻缩放 + 纯行列平移倾斜（无重采样，硬像素语义）。
 *
 * 输入/输出都是 ImageData.data 同源的 Uint8ClampedArray（RGBA 直通 alpha，每像素 4 字节）。
 * 本模块只做 4 字节整像素搬运，不关心具体通道排列（RGBA/BGRA 均按 4 字节透传），
 * 与 getImageData / putImageData 通道逐字节一致，避免任何密度/变换坐标换算。
 *
 * 倾斜方向（对齐原版 Paint「重设大小和倾斜」）：
 * - 水平倾斜正角度 = 上边向右（底边锚定不动）：shiftX(y) = round(tanθ · (H-1-y))
 * - 垂直倾斜正角度 = 右边向下（左边锚定不动）：shiftY(x) = round(tanφ · x)
 * 均为整数平移：整行/整列搬移，不重采样、不插值；画布自动扩张到恰好容纳（不裁切）。
 */

/** 一次纯像素变换的结果（新字节流 + 新尺寸） */
export class ShearResult {
  out: Uint8ClampedArray;
  w: number;
  h: number;

  constructor(out: Uint8ClampedArray, w: number, h: number) {
    this.out = out;
    this.w = w;
    this.h = h;
  }
}

export class PixelShear {
  /** 单像素字节数（仅支持 32 位格式） */
  static readonly BPP: number = 4;
  /** 单边尺寸上限（防止倾斜扩张失控） */
  static readonly MAX_DIM: number = 10000;
  /** 像素总量上限（≈160MB 单缓冲；resize+双倾斜峰值 ≤3 份） */
  static readonly MAX_PIXELS: number = 40000000;

  /**
   * 最近邻缩放（角点对齐：0↔0、(tw-1)↔(sw-1)）。
   * 整数倍缩放干净（1 源像素 → 整数个目标像素），非整数倍也不丢边角像素。
   */
  static nearestResize(src: Uint8ClampedArray, sw: number, sh: number, tw: number, th: number): Uint8ClampedArray {
    const out = new Uint8ClampedArray(tw * th * PixelShear.BPP);
    for (let y = 0; y < th; y++) {
      const sy = th <= 1 ? 0 : Math.min(sh - 1, Math.round(y * (sh - 1) / (th - 1)));
      const so = sy * sw * PixelShear.BPP;
      const dRow = y * tw * PixelShear.BPP;
      for (let x = 0; x < tw; x++) {
        const sx = tw <= 1 ? 0 : Math.min(sw - 1, Math.round(x * (sw - 1) / (tw - 1)));
        const si = so + sx * PixelShear.BPP;
        const di = dRow + x * PixelShear.BPP;
        out[di] = src[si];
        out[di + 1] = src[si + 1];
        out[di + 2] = src[si + 2];
        out[di + 3] = src[si + 3];
      }
    }
    return out;
  }

  /** 水平倾斜：逐行平移（正角度上边向右，底边锚定），返回扩张后的结果 */
  static shearX(src: Uint8ClampedArray, w: number, h: number, deg: number): ShearResult {
    const tanA = Math.tan(deg * Math.PI / 180);
    let minS = 0;
    let maxS = 0;
    for (let y = 0; y < h; y++) {
      const s = Math.round(tanA * (h - 1 - y));
      if (s < minS) {
        minS = s;
      }
      if (s > maxS) {
        maxS = s;
      }
    }
    const fw = w + (maxS - minS);
    const out = new Uint8ClampedArray(fw * h * PixelShear.BPP); // 零填充 = 透明
    const span = w * PixelShear.BPP;
    for (let y = 0; y < h; y++) {
      const off = (Math.round(tanA * (h - 1 - y)) - minS) * PixelShear.BPP;
      const so = y * span;
      const dRow = y * fw * PixelShear.BPP + off;
      for (let x = 0; x < span; x++) {
        out[dRow + x] = src[so + x];
      }
    }
    return new ShearResult(out, fw, h);
  }

  /** 垂直倾斜：逐列平移（正角度右边向下，左边锚定），返回扩张后的结果 */
  static shearY(src: Uint8ClampedArray, w: number, h: number, deg: number): ShearResult {
    const tanB = Math.tan(deg * Math.PI / 180);
    let minS = 0;
    let maxS = 0;
    for (let x = 0; x < w; x++) {
      const s = Math.round(tanB * x);
      if (s < minS) {
        minS = s;
      }
      if (s > maxS) {
        maxS = s;
      }
    }
    const fh = h + (maxS - minS);
    const out = new Uint8ClampedArray(w * fh * PixelShear.BPP);
    const rowBytes = w * PixelShear.BPP;
    for (let x = 0; x < w; x++) {
      // 平移量是「行数」，换算成字节要乘 rowBytes（整行搬移）
      const shift = Math.round(tanB * x) - minS;
      const so = x * PixelShear.BPP;
      let dIdx = shift * rowBytes + x * PixelShear.BPP;
      for (let y = 0; y < h; y++) {
        const si = so + y * rowBytes;
        out[dIdx] = src[si];
        out[dIdx + 1] = src[si + 1];
        out[dIdx + 2] = src[si + 2];
        out[dIdx + 3] = src[si + 3];
        dIdx += rowBytes;
      }
    }
    return new ShearResult(out, w, fh);
  }

  /**
   * 重设大小 + 倾斜：resize → 水平倾斜 → 垂直倾斜（逐级纯平移）。
   * 返回最终 {out, w, h}；尺寸超限返回 null（调用方放弃本次操作）。
   */
  static resizeAndShear(src: Uint8ClampedArray, sw: number, sh: number,
    targetW: number, targetH: number, skewX: number, skewY: number): ShearResult | null {
    let cur: Uint8ClampedArray = src;
    let cw = sw;
    let ch = sh;
    const tw = Math.max(1, Math.min(PixelShear.MAX_DIM, Math.round(targetW)));
    const th = Math.max(1, Math.min(PixelShear.MAX_DIM, Math.round(targetH)));
    // 在分配任何中间缓冲之前检查两次平移的最大跨度。
    const fw = tw + Math.abs(Math.round(Math.tan(skewX * Math.PI / 180) * (th - 1)));
    const fh = th + Math.abs(Math.round(Math.tan(skewY * Math.PI / 180) * (fw - 1)));
    if (!Number.isFinite(fw + fh) || fw > PixelShear.MAX_DIM || fh > PixelShear.MAX_DIM ||
      fw * fh > PixelShear.MAX_PIXELS) {
      return null;
    }
    if (tw !== sw || th !== sh) {
      cur = PixelShear.nearestResize(src, sw, sh, tw, th);
      cw = tw;
      ch = th;
    }
    if (skewX !== 0) {
      const r = PixelShear.shearX(cur, cw, ch, skewX);
      cur = r.out;
      cw = r.w;
      ch = r.h;
    }
    if (skewY !== 0) {
      const r = PixelShear.shearY(cur, cw, ch, skewY);
      cur = r.out;
      cw = r.w;
      ch = r.h;
    }
    if (cw < 1 || ch < 1 || cw > PixelShear.MAX_DIM || ch > PixelShear.MAX_DIM
      || cw * ch > PixelShear.MAX_PIXELS) {
      return null;
    }
    return new ShearResult(cur, cw, ch);
  }
}
