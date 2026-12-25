/**
 * 笔画渲染分派注册表：渲染键(kind+style/brushKind) -> 渲染函数
 * 新笔画类型 = 新增渲染函数 + register 一行（OCP 扩展点）
 * render() 惰性注册内置渲染器（避免模块顶层交叉求值）。
 */
import { StrokeItem } from '../../model/StrokeItem';
import { BrushKind, PaintShape } from '../../model/PaintModel';
import { BrushStrokes } from './BrushStrokes';
import { ShapeGeometry } from './ShapeGeometry';
import { screenDensity } from './DocumentBitmap';

export type StrokeRenderer = (ctx: CanvasRenderer, s: StrokeItem) => void;

export class StrokeRenderers {
  private static registry: Map<string, StrokeRenderer> = new Map();
  private static builtinsRegistered: boolean = false;

  static register(key: string, fn: StrokeRenderer): void {
    StrokeRenderers.registry.set(key, fn);
  }

  /** 渲染键：kind + style 细分（'pencil'、'pencil:eraser'、'brush:3'） */
  static keyOf(s: StrokeItem): string {
    if (s.kind === 'pencil' && s.style === 'brush') {
      return 'brush:' + s.brushKind.toString();
    }
    if (s.style !== '') {
      return s.kind + ':' + s.style;
    }
    return s.kind;
  }

  static render(ctx: CanvasRenderer, s: StrokeItem): void {
    StrokeRenderers.ensureBuiltins();
    const fn = StrokeRenderers.registry.get(StrokeRenderers.keyOf(s));
    if (fn !== undefined) {
      fn(ctx, s);
    }
  }

  static ensureBuiltins(): void {
    if (StrokeRenderers.builtinsRegistered) {
      return;
    }
    StrokeRenderers.builtinsRegistered = true;
    StrokeRenderers.registerBuiltinRenderers();
    const brushes = BrushStrokes.renderers();
    brushes.forEach((fn: StrokeRenderer, key: string) => {
      StrokeRenderers.register(key, fn);
    });
  }

  private static registerBuiltinRenderers(): void {
    // 自由绘制：铅笔 = **硬像素（无 AA，对齐原版 mspaint）**——路径吸附文档像素网格 +
    // Bresenham 像素线 + 硬圆图章；最细 1px 时单击恰好编辑单个文档像素（精确像素编辑）。
    // 画笔（brush:N）仍走平滑 AA 路径——与原版差异一致（笔刷保持柔和）。
    StrokeRenderers.register('pencil', (ctx, s) => {
      StrokeRenderers.pixelStroke(ctx, s);
    });

    // 橡皮（方头硬像素，无 AA/无插值：像素网格吸附 + 方形图章；对齐原版橡皮方块语义）
    StrokeRenderers.register('pencil:eraser', (ctx, s) => {
      StrokeRenderers.pixelStrokeSquare(ctx, s);
    });

    // 形状（原版语义：轮廓=描边宽 outlineWidth，填充=fillMode 用 fillColor，大小=纹理笔触 fillSize）
    StrokeRenderers.register('shape', (ctx, s) => {
      let bx0 = Math.min(s.x0, s.x1);
      let by0 = Math.min(s.y0, s.y1);
      let bx1 = Math.max(s.x0, s.x1);
      let by1 = Math.max(s.y0, s.y1);
      if (s.pts.length >= 4) {
        bx0 = s.pts[0];
        bx1 = s.pts[0];
        by0 = s.pts[1];
        by1 = s.pts[1];
        for (let i = 2; i + 1 < s.pts.length; i += 2) {
          bx0 = Math.min(bx0, s.pts[i]);
          bx1 = Math.max(bx1, s.pts[i]);
          by0 = Math.min(by0, s.pts[i + 1]);
          by1 = Math.max(by1, s.pts[i + 1]);
        }
      }
      const rotated = s.rotation !== 0;
      if (rotated) {
        ctx.save();
        const cx = (bx0 + bx1) / 2;
        const cy = (by0 + by1) / 2;
        ctx.translate(cx, cy);
        ctx.rotate(s.rotation * Math.PI / 180);
        ctx.translate(-cx, -cy);
      }
      let closed: boolean;
      if (s.shape === PaintShape.Polygon && s.pts.length >= 4) {
        ShapeGeometry.pointsPath(ctx, s.pts, s.polygonClosed);
        closed = s.polygonClosed;
      } else {
        closed = ShapeGeometry.buildPath(ctx, s.shape, s.x0, s.y0, s.x1, s.y1);
      }
      // 填充（closed 形状才有；纹理填充 = clip 后沿水平扫描线用对应笔刷铺满）
      if (closed && s.fillMode !== 'none') {
        if (s.fillMode === 'solid' || s.fillMode === 'oilbrush') {
          ctx.globalAlpha = s.alpha;
          ctx.fillStyle = s.fillColor;
          ctx.fill();
        } else {
          ctx.save();
          ctx.clip();
          StrokeRenderers.textureFill(ctx, s);
          ctx.restore();
        }
      }
      // 描边（outlineWidth=0 无轮廓）
      if (s.outlineWidth > 0) {
        ctx.globalAlpha = s.alpha;
        ctx.lineWidth = s.outlineWidth;
        ctx.lineCap = 'round';
        ctx.lineJoin = 'round';
        ctx.strokeStyle = s.color;
        ctx.stroke();
      }
      ctx.globalAlpha = 1;
      if (rotated) {
        ctx.restore();
      }
    });

    // 文字（多行 fillText；对齐以 boxW 为基准宽；背景填充逐行色块；下划线/删除线手绘）
    StrokeRenderers.register('text', (ctx, s) => {
      const style = (s.bold ? 'bold ' : '') + (s.italic ? 'italic ' : '');
      // 文档位图 ctx 用 1/density 变换；字体 px 也受该变换缩放，需先乘 density 才能得到
      // 与 lineHeight/选区框一致的字符高度（否则字形只有行高的一半）。
      ctx.font = `${style}${s.fontSize * screenDensity()}px ${s.fontFamily}`;
      ctx.textBaseline = 'top';
      ctx.globalAlpha = s.alpha;
      const lines = s.text.split('\n');
      const lineH = s.fontSize * 1.25;
      const boxH = s.boxH > 0 ? s.boxH : lines.length * lineH;
      const widths: number[] = [];
      for (let i = 0; i < lines.length; i++) {
        widths.push(ctx.measureText(lines[i]).width);
      }
      // 行左缘（对齐）
      const lineX = (i: number): number => {
        if (s.align === 'center') {
          return s.x0 + (s.boxW - widths[i]) / 2;
        }
        if (s.align === 'right') {
          return s.x0 + s.boxW - widths[i];
        }
        return s.x0;
      };
      // 文字框旋转：与编辑态覆盖层同一个中心（框宽 × 框高中心）。
      if (s.rotation !== 0) {
        ctx.save();
        const cx = s.x0 + s.boxW / 2;
        const cy = s.y0 + boxH / 2;
        ctx.translate(cx, cy);
        ctx.rotate(s.rotation * Math.PI / 180);
        ctx.translate(-cx, -cy);
      }
      // 背景填充（颜色2，逐行铺满框宽）
      if (s.bgFill) {
        ctx.fillStyle = s.bgColor;
        for (let i = 0; i < lines.length; i++) {
          ctx.fillRect(s.x0, s.y0 + i * lineH, s.boxW, lineH);
        }
      }
      // 文字
      ctx.fillStyle = s.color;
      for (let i = 0; i < lines.length; i++) {
        ctx.fillText(lines[i], lineX(i), s.y0 + i * lineH);
      }
      // 下划线 / 删除线
      if (s.underline || s.strikethrough) {
        ctx.strokeStyle = s.color;
        ctx.lineWidth = Math.max(1, s.fontSize / 14);
        ctx.beginPath();
        for (let i = 0; i < lines.length; i++) {
          const y = s.y0 + i * lineH + (s.underline ? s.fontSize * 1.02 : s.fontSize * 0.38);
          ctx.moveTo(lineX(i), y);
          ctx.lineTo(lineX(i) + widths[i], y);
        }
        ctx.stroke();
      }
      if (s.rotation !== 0) {
        ctx.restore();
      }
      ctx.globalAlpha = 1;
    });
  }

  /** 纹理填充：clip 已生效，在包围盒内沿水平扫描线用笔刷渲染器铺满（复用笔刷引擎） */
  static textureFill(ctx: CanvasRenderer, s: StrokeItem): void {
    let kind = BrushKind.Crayon;
    if (s.fillMode === 'marker') {
      kind = BrushKind.Marker;
    } else if (s.fillMode === 'brush') {
      kind = BrushKind.Round;
    } else if (s.fillMode === 'watercolor') {
      kind = BrushKind.Watercolor;
    }
    const left = Math.min(s.x0, s.x1);
    const right = Math.max(s.x0, s.x1);
    const top = Math.min(s.y0, s.y1);
    const bottom = Math.max(s.y0, s.y1);
    const step = Math.max(1.5, s.fillSize * 0.7);
    for (let y = top; y <= bottom + step; y += step) {
      const line = new StrokeItem();
      line.kind = 'pencil';
      line.style = 'brush';
      line.brushKind = kind;
      line.color = s.fillColor;
      line.alpha = s.alpha;
      line.width = s.fillSize;
      line.pts.push(left, y, right, y);
      StrokeRenderers.render(ctx, line);
    }
  }

  /** 单路径描边（平滑笔刷骨架；铅笔已改硬像素路径 pixelStroke） */
  static baseStroke(ctx: CanvasRenderer, s: StrokeItem, alpha: number): void {
    ctx.globalAlpha = alpha;
    ctx.lineWidth = s.width;
    ctx.lineCap = 'round';
    ctx.lineJoin = 'round';
    ctx.strokeStyle = s.style === 'eraser' ? '#FFFFFF' : s.color;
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

  /**
   * 硬像素笔画（铅笔专用，对齐原版 mspaint 的 1px 铅笔语义）：
   * - 路径点吸附到文档像素网格（floor）——光标落在哪个像素就画哪个像素；
   * - 相邻像素间 Bresenham 连线（经典像素阶梯，无抗锯齿）；
   * - 每个线点盖「硬圆图章」（w=1 时恰好单个像素）；
   * - 全部像素去重后逐个 fillRect：轴对齐整数矩形在位图变换(1/密度)下恰好覆盖
   *   整数物理像素，光栅天然无 AA；且每个像素只画一次（半透明笔画均匀、无叠加加深）。
   * 橡皮使用方形图章。
   */
  static pixelStroke(ctx: CanvasRenderer, s: StrokeItem): void {
    const n = s.pts.length;
    if (n < 2) {
      return;
    }
    const w = Math.max(1, Math.round(s.width));
    const pixels: Set<string> = new Set<string>();
    let px = Math.floor(s.pts[0]);
    let py = Math.floor(s.pts[1]);
    StrokeRenderers.pixelStamp(pixels, px, py, w);
    for (let i = 2; i + 1 < n; i += 2) {
      const nx = Math.floor(s.pts[i]);
      const ny = Math.floor(s.pts[i + 1]);
      if (nx !== px || ny !== py) {
        StrokeRenderers.pixelLine(pixels, px, py, nx, ny, w);
        px = nx;
        py = ny;
      }
    }
    ctx.globalAlpha = s.alpha;
    ctx.fillStyle = s.color;
    pixels.forEach((k: string) => {
      const c = k.indexOf(',');
      ctx.fillRect(parseInt(k.substring(0, c)), parseInt(k.substring(c + 1)), 1, 1);
    });
    ctx.globalAlpha = 1;
  }

  /** 橡皮只在采样点盖整数方块，不插入过渡笔尖。合并为一次非零环绕填充，重叠处透明度不叠加。
   *  分层文档里橡皮擦的是「本层像素」（destination-out），露出下面的层与背景，
   *  而不是涂白——否则擦除会在层上留下不透明白块，盖住下层内容。 */
  static pixelStrokeSquare(ctx: CanvasRenderer, s: StrokeItem): void {
    if (s.pts.length < 2 || s.alpha <= 0) {
      return;
    }
    const w = Math.max(1, Math.round(s.width));
    const half = Math.floor(w / 2);
    ctx.save();
    if (s.style === 'eraser') {
      ctx.globalCompositeOperation = 'destination-out';
      ctx.fillStyle = '#000000';
    } else {
      ctx.fillStyle = s.color;
    }
    ctx.globalAlpha = s.alpha;
    ctx.beginPath();
    for (let i = 0; i + 1 < s.pts.length; i += 2) {
      ctx.rect(Math.floor(s.pts[i]) - half, Math.floor(s.pts[i + 1]) - half, w, w);
    }
    ctx.fill();
    ctx.restore();
  }

  /** 硬圆图章：以像素 (cx,cy) 为中心、距离² ≤ (w/2)² 的像素加入集合（w=1 仅中心像素） */
  static pixelStamp(pixels: Set<string>, cx: number, cy: number, w: number): void {
    const r = Math.floor(w / 2);
    const r2 = (w / 2) * (w / 2);
    for (let dy = -r; dy <= r; dy++) {
      for (let dx = -r; dx <= r; dx++) {
        if (dx * dx + dy * dy <= r2) {
          pixels.add((cx + dx).toString() + ',' + (cy + dy).toString());
        }
      }
    }
  }

  /** Bresenham 像素线：从 (x0,y0) 到 (x1,y1) 逐像素盖图章（经典像素阶梯） */
  static pixelLine(pixels: Set<string>, x0: number, y0: number, x1: number, y1: number, w: number): void {
    const ax = Math.abs(x1 - x0);
    const ay = Math.abs(y1 - y0);
    const sx = x0 < x1 ? 1 : -1;
    const sy = y0 < y1 ? 1 : -1;
    let err = ax - ay;
    let x = x0;
    let y = y0;
    while (true) {
      StrokeRenderers.pixelStamp(pixels, x, y, w);
      if (x === x1 && y === y1) {
        break;
      }
      const e2 = 2 * err;
      if (e2 > -ay) {
        err -= ay;
        x += sx;
      }
      if (e2 < ax) {
        err += ax;
        y += sy;
      }
    }
  }
}
