/**
 * 颜色转换工具（纯函数，无 UI 依赖）：HEX / RGB / HSV 互转。
 * 供「编辑颜色」对话框以及其它需要取色/换算的地方复用。
 * 约定：h ∈ [0,359]，s/v ∈ [0,100]；hex 统一输出 #RRGGBB。
 */

export class ColorRGB {
  r: number;
  g: number;
  b: number;

  constructor(r: number, g: number, b: number) {
    this.r = r;
    this.g = g;
    this.b = b;
  }
}

export class ColorHSV {
  h: number;
  s: number;
  v: number;

  constructor(h: number, s: number, v: number) {
    this.h = h;
    this.s = s;
    this.v = v;
  }
}

export function clampNum(v: number, min: number, max: number): number {
  if (isNaN(v)) {
    return min;
  }
  return Math.max(min, Math.min(max, v));
}

function toHex2(v: number): string {
  const n = Math.round(clampNum(v, 0, 255));
  const s = n.toString(16).toUpperCase();
  return s.length < 2 ? '0' + s : s;
}

/** #RGB / #RRGGBB / #AARRGGBB → ColorRGB；解析失败返回 null */
export function parseHex(hex: string): ColorRGB | null {
  if (hex === null || hex === undefined) {
    return null;
  }
  let s = hex.trim();
  if (s.startsWith('#')) {
    s = s.substring(1);
  }
  if (s.length === 3) {
    s = s.substring(0, 1) + s.substring(0, 1) +
      s.substring(1, 2) + s.substring(1, 2) +
      s.substring(2, 3) + s.substring(2, 3);
  } else if (s.length === 8) {
    // 去掉 alpha，取后 6 位
    s = s.substring(2);
  }
  if (s.length !== 6) {
    return null;
  }
  for (let i = 0; i < 6; i++) {
    const ch = s.substring(i, i + 1).toLowerCase();
    const ok = (ch >= '0' && ch <= '9') || (ch >= 'a' && ch <= 'f');
    if (!ok) {
      return null;
    }
  }
  const r = parseInt(s.substring(0, 2), 16);
  const g = parseInt(s.substring(2, 4), 16);
  const b = parseInt(s.substring(4, 6), 16);
  return new ColorRGB(r, g, b);
}

export function rgbToHex(r: number, g: number, b: number): string {
  return '#' + toHex2(r) + toHex2(g) + toHex2(b);
}

/** RGB(0..255) → HSV(h 0..359, s/v 0..100) */
export function rgbToHsv(r: number, g: number, b: number): ColorHSV {
  const rr = clampNum(r, 0, 255) / 255;
  const gg = clampNum(g, 0, 255) / 255;
  const bb = clampNum(b, 0, 255) / 255;
  const max = Math.max(rr, Math.max(gg, bb));
  const min = Math.min(rr, Math.min(gg, bb));
  const d = max - min;
  let h = 0;
  if (d > 0.00001) {
    if (max === rr) {
      h = ((gg - bb) / d) % 6;
    } else if (max === gg) {
      h = (bb - rr) / d + 2;
    } else {
      h = (rr - gg) / d + 4;
    }
    h = h * 60;
    if (h < 0) {
      h += 360;
    }
  }
  const s = max <= 0.00001 ? 0 : (d / max) * 100;
  return new ColorHSV(Math.round(h) % 360, Math.round(s), Math.round(max * 100));
}

/** HSV(h 0..359, s/v 0..100) → RGB(0..255) */
export function hsvToRgb(h: number, s: number, v: number): ColorRGB {
  const hh = ((h % 360) + 360) % 360;
  const ss = clampNum(s, 0, 100) / 100;
  const vv = clampNum(v, 0, 100) / 100;
  const c = vv * ss;
  const x = c * (1 - Math.abs(((hh / 60) % 2) - 1));
  const m = vv - c;
  let r = 0;
  let g = 0;
  let b = 0;
  if (hh < 60) {
    r = c; g = x; b = 0;
  } else if (hh < 120) {
    r = x; g = c; b = 0;
  } else if (hh < 180) {
    r = 0; g = c; b = x;
  } else if (hh < 240) {
    r = 0; g = x; b = c;
  } else if (hh < 300) {
    r = x; g = 0; b = c;
  } else {
    r = c; g = 0; b = x;
  }
  return new ColorRGB(Math.round((r + m) * 255), Math.round((g + m) * 255), Math.round((b + m) * 255));
}

export function hsvToHex(h: number, s: number, v: number): string {
  const rgb = hsvToRgb(h, s, v);
  return rgbToHex(rgb.r, rgb.g, rgb.b);
}
