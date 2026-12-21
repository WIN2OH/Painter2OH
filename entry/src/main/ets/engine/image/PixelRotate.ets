/**
 * 纯像素算法：**任意角度旋转**（「旋转自定义」用；最近邻反向映射，画布按外接矩形自动扩张）。
 *
 * 与 PixelShear 同源：输入/输出都是 `ImageData.data` 的 RGBA 字节流，按 4 字节整像素搬运，
 * 不插值、不重采样（硬像素语义，与画布其它变换一致）；目标图空白区域保持透明（0），
 * 由视图层白底铺出（同裁剪/倾斜）。
 *
 * 角度语义：**顺时针为正**（与「向右旋转 90°」= +90 一致）。反解时对目标像素取逆变换，
 * 落在源图外的目标像素留空。90 的整数倍由 ImageTransforms 走精确路径（本模块只处理任意角）。
 */

/** 一次旋转的结果（新字节流 + 新尺寸） */
export class RotateResult {
  out: Uint8ClampedArray;
  w: number;
  h: number;

  constructor(out: Uint8ClampedArray, w: number, h: number) {
    this.out = out;
    this.w = w;
    this.h = h;
  }
}

export class PixelRotate {
  /** 单像素字节数（仅支持 32 位格式） */
  static readonly BPP: number = 4;
  /** 单边尺寸上限（与 PixelShear 一致，防扩张失控） */
  static readonly MAX_DIM: number = 10000;
  /** 像素总量上限（≈160MB 单缓冲） */
  static readonly MAX_PIXELS: number = 40000000;

  /**
   * 旋转整幅图像（deg 顺时针为正；任意有限值，内部对 360 取模）。
   * 返回扩张后的结果；尺寸超限/参数非法返回 null（调用方放弃本次操作）。
   */
  static rotate(src: Uint8ClampedArray, sw: number, sh: number, deg: number): RotateResult | null {
    if (!Number.isFinite(deg) || sw < 1 || sh < 1 || src.length < sw * sh * PixelRotate.BPP) {
      return null;
    }
    // 归一化到 (-180, 180]：cos/sin 只与角度对 360 取模有关
    let a = deg % 360;
    if (a <= -180) {
      a += 360;
    } else if (a > 180) {
      a -= 360;
    }
    const rad = a * Math.PI / 180;
    const cos = Math.cos(rad);
    const sin = Math.sin(rad);
    // 外接矩形（-1e-9 抵消 90° 整数倍时 cos/sin 的浮点残差，避免多出 1 像素）
    const nw = Math.max(1, Math.ceil(Math.abs(sw * cos) + Math.abs(sh * sin) - 1e-9));
    const nh = Math.max(1, Math.ceil(Math.abs(sw * sin) + Math.abs(sh * cos) - 1e-9));
    if (nw > PixelRotate.MAX_DIM || nh > PixelRotate.MAX_DIM || nw * nh > PixelRotate.MAX_PIXELS) {
      return null;
    }
    const out = new Uint8ClampedArray(nw * nh * PixelRotate.BPP); // 零填充 = 透明
    const srcHalfW = sw / 2;
    const srcHalfH = sh / 2;
    const dstHalfW = nw / 2;
    const dstHalfH = nh / 2;
    const rowBytes = nw * PixelRotate.BPP;
    for (let y = 0; y < nh; y++) {
      // 目标像素中心相对图心（顺时针旋转的逆变换：sx = u·cos + v·sin，sy = -u·sin + v·cos）
      const v = y + 0.5 - dstHalfH;
      const dRow = y * rowBytes;
      for (let x = 0; x < nw; x++) {
        const u = x + 0.5 - dstHalfW;
        const sx = Math.round(u * cos + v * sin + srcHalfW - 0.5);
        const sy = Math.round(-u * sin + v * cos + srcHalfH - 0.5);
        if (sx < 0 || sy < 0 || sx >= sw || sy >= sh) {
          continue;
        }
        const si = (sy * sw + sx) * PixelRotate.BPP;
        const di = dRow + x * PixelRotate.BPP;
        out[di] = src[si];
        out[di + 1] = src[si + 1];
        out[di + 2] = src[si + 2];
        out[di + 3] = src[si + 3];
      }
    }
    return new RotateResult(out, nw, nh);
  }
}
