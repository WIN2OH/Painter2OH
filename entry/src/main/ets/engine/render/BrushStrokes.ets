/**
 * 9 种笔刷渲染（纯函数，返回 <渲染键, 渲染函数> 映射，由 RendererRegistry 注册）
 * 随机效果用笔画种子派生伪随机序列，保证撤销重放结果确定。
 */
import { StrokeItem } from '../../model/StrokeItem';
import { BrushKind } from '../../model/PaintModel';
import { StrokeRenderer } from './RendererRegistry';

/** 确定性伪随机（mulberry32）：重放同一笔画得到同一结果 */
function seededRandom(seed: number): () => number {
  let a = seed >>> 0;
  return (): number => {
    a += 0x6D2B79F5;
    let t = a;
    t = Math.imul(t ^ (t >>> 15), t | 1);
    t ^= t + Math.imul(t ^ (t >>> 7), t | 61);
    return ((t ^ (t >>> 14)) >>> 0) / 4294967296;
  };
}

function strokeSeed(s: StrokeItem): number {
  let v = s.pts.length;
  for (let i = 0; i + 1 < s.pts.length && i < 8; i += 2) {
    v = Math.imul(v ^ Math.round(s.pts[i] * 16), 16777619);
    v = Math.imul(v ^ Math.round(s.pts[i + 1] * 16), 16777619);
  }
  return v >>> 0;
}

/** 沿路径撒点（蜡笔颗粒/喷枪/油画拖尾共用） */
function scatterAlong(ctx: CanvasRenderingContext2D, s: StrokeItem,
  count: number, spread: number, radius: number, alphaScale: number, seed: number): void {
  const rnd = seededRandom(seed);
  const n = s.pts.length / 2;
  if (n < 2) {
    return;
  }
  ctx.globalAlpha = s.alpha * alphaScale;
  ctx.fillStyle = s.color;
  for (let k = 0; k < count; k++) {
    const seg = Math.floor(rnd() * (n - 1));
    const t = rnd();
    const x = s.pts[seg * 2] + (s.pts[seg * 2 + 2] - s.pts[seg * 2]) * t;
    const y = s.pts[seg * 2 + 1] + (s.pts[seg * 2 + 3] - s.pts[seg * 2 + 1]) * t;
    const ang = rnd() * Math.PI * 2;
    const dist = rnd() * spread;
    ctx.beginPath();
    ctx.arc(x + Math.cos(ang) * dist, y + Math.sin(ang) * dist, radius, 0, Math.PI * 2);
    ctx.fill();
  }
  ctx.globalAlpha = 1;
}

/**
 * 沿路径变宽/变透明段（水彩/书法骨架）。
 * 模式（避免函数参数在部分管线的闭包问题）：
 *   mode 0 = 圆头描边（水彩：宽随 t 中段变宽、alpha 恒定）
 *   mode 1 = 45° 定角方头四边形（书法画笔/书写笔）
 * widthScale: 线宽系数；alphaScale: 透明度系数
 */
function variableSegments(ctx: CanvasRenderingContext2D, s: StrokeItem,
  mode: number, widthScale: number, alphaScale: number): void {
  const n = s.pts.length / 2;
  if (n < 2) {
    return;
  }
  ctx.strokeStyle = s.color;
  ctx.fillStyle = s.color;
  ctx.lineCap = 'round';
  for (let i = 0; i < n - 1; i++) {
    const t = i / (n - 1);
    const x0 = s.pts[i * 2];
    const y0 = s.pts[i * 2 + 1];
    const x1 = s.pts[i * 2 + 2];
    const y1 = s.pts[i * 2 + 3];
    ctx.globalAlpha = s.alpha * alphaScale;
    let w = s.width * widthScale;
    if (mode === 0) {
      // 水彩：中段最宽（1.8x -> 0.6x 渐变）
      w = s.width * widthScale * (1 - 0.67 * Math.abs(0.5 - t) * 2);
      ctx.lineWidth = w;
      ctx.beginPath();
      ctx.moveTo(x0, y0);
      ctx.lineTo(x1, y1);
      ctx.stroke();
    } else {
      // 书法：45° 定角方头四边形
      ctx.lineWidth = w;
      const hw = w / 2;
      const ca = 0.7071067811865476;
      const sa = 0.7071067811865476;
      const a0x = x0 + ca * -hw - sa * -hw;
      const a0y = y0 + sa * -hw + ca * -hw;
      const a1x = x1 + ca * hw - sa * -hw;
      const a1y = y1 + sa * hw + ca * -hw;
      const a2x = x1 + ca * hw - sa * hw;
      const a2y = y1 + sa * hw + ca * hw;
      const a3x = x0 + ca * -hw - sa * hw;
      const a3y = y0 + sa * -hw + ca * hw;
      ctx.beginPath();
      ctx.moveTo(a0x, a0y);
      ctx.lineTo(a1x, a1y);
      ctx.lineTo(a2x, a2y);
      ctx.lineTo(a3x, a3y);
      ctx.closePath();
      ctx.fill();
    }
  }
  ctx.globalAlpha = 1;
}

export class BrushStrokes {
  /** 返回内置 9 种笔刷的 <key, renderer>（key 形如 'brush:0'） */
  static renderers(): Map<string, StrokeRenderer> {
    const m: Map<string, StrokeRenderer> = new Map();
    const put = (k: number, fn: StrokeRenderer): void => {
      m.set('brush:' + k.toString(), fn);
    };

    // 编号 = BrushKind 枚举值（渲染键 'brush:<枚举值>'）—— 用枚举常量防错位
    // Round 圆头画笔（基线）
    put(BrushKind.Round, (ctx, s) => {
      StrokeRenderers0.base(ctx, s);
    });

    // NaturalPencil 普通铅笔：细线 + 微颗粒
    put(BrushKind.NaturalPencil, (ctx, s) => {
      StrokeRenderers0.base(ctx, s);
      scatterAlong(ctx, s, Math.round(s.pts.length / 2 * 0.6), s.width * 0.4, 0.5, 0.35, strokeSeed(s));
    });

    // Oil 油画笔：宽描边 + 双侧颗粒拖尾
    put(BrushKind.Oil, (ctx, s) => {
      StrokeRenderers0.base(ctx, s);
      scatterAlong(ctx, s, Math.round(s.pts.length * 1.5), s.width * 0.55, s.width * 0.16, 0.5, strokeSeed(s));
    });

    // Crayon 蜡笔：粗颗粒覆盖
    put(BrushKind.Crayon, (ctx, s) => {
      scatterAlong(ctx, s, Math.round(s.pts.length * 2.2), s.width * 0.7, s.width * 0.14, 0.8, strokeSeed(s));
      scatterAlong(ctx, s, Math.round(s.pts.length * 1.2), s.width * 0.35, s.width * 0.10, 0.9, strokeSeed(s) + 7);
    });

    // Marker 记号笔：平头方帽（butt 端点、粗、恒定 alpha）
    put(BrushKind.Marker, (ctx, s) => {
      ctx.globalAlpha = s.alpha;
      ctx.lineWidth = s.width * 1.4;
      ctx.lineCap = 'butt';
      ctx.lineJoin = 'miter';
      ctx.strokeStyle = s.color;
      ctx.beginPath();
      const n = s.pts.length;
      if (n >= 2) {
        ctx.moveTo(s.pts[0], s.pts[1]);
        for (let i = 2; i + 1 < n; i += 2) {
          ctx.lineTo(s.pts[i], s.pts[i + 1]);
        }
        ctx.stroke();
      }
      ctx.globalAlpha = 1;
    });

    // CalligraphyBrush 毛笔（书法画笔）：45° 定角宽笔头
    put(BrushKind.CalligraphyBrush, (ctx, s) => {
      variableSegments(ctx, s, 1, 1.5, 1);
    });

    // CalligraphyPen 书写笔：45° 定角细笔头
    put(BrushKind.CalligraphyPen, (ctx, s) => {
      variableSegments(ctx, s, 1, 0.9, 1);
    });

    // Airbrush 喷枪：大量小点、低 alpha
    put(BrushKind.Airbrush, (ctx, s) => {
      scatterAlong(ctx, s, Math.round(s.pts.length * 6), s.width * 1.2, 0.6, 0.25, strokeSeed(s));
    });

    // Watercolor 水彩：宽晕渐变 + 淡颗粒
    put(BrushKind.Watercolor, (ctx, s) => {
      variableSegments(ctx, s, 0, 1.8, 0.45);
      scatterAlong(ctx, s, Math.round(s.pts.length * 0.8), s.width * 0.9, s.width * 0.12, 0.15, strokeSeed(s));
    });

    return m;
  }
}

/** 局部基线（避免与 RendererRegistry 循环依赖） */
class StrokeRenderers0 {
  static base(ctx: CanvasRenderingContext2D, s: StrokeItem): void {
    ctx.globalAlpha = s.alpha;
    ctx.lineWidth = s.width;
    ctx.lineCap = 'round';
    ctx.lineJoin = 'round';
    ctx.strokeStyle = s.color;
    ctx.beginPath();
    const n = s.pts.length;
    if (n >= 2) {
      ctx.moveTo(s.pts[0], s.pts[1]);
      if (n === 2) {
        ctx.lineTo(s.pts[0] + 0.01, s.pts[1]);
      }
      for (let i = 2; i + 1 < n; i += 2) {
        ctx.lineTo(s.pts[i], s.pts[i + 1]);
      }
      ctx.stroke();
    }
    ctx.globalAlpha = 1;
  }
}
