/**
 * 笔画渲染分派注册表：渲染键(kind+style/brushKind) -> 渲染函数
 * 新笔画类型 = 新增渲染函数 + register 一行（OCP 扩展点）
 * render() 惰性注册内置渲染器（避免模块顶层交叉求值）。
 */
import { StrokeItem } from '../../model/StrokeItem';
import { BrushKind } from '../../model/PaintModel';
import { BrushStrokes } from './BrushStrokes';
import { ShapeGeometry } from './ShapeGeometry';

export type StrokeRenderer = (ctx: CanvasRenderingContext2D, s: StrokeItem) => void;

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

  static render(ctx: CanvasRenderingContext2D, s: StrokeItem): void {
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
    // 自由绘制（铅笔基线 / 画笔圆头）：单路径重绘，半透明叠加均匀无接缝
    StrokeRenderers.register('pencil', (ctx, s) => {
      StrokeRenderers.baseStroke(ctx, s, s.alpha);
    });

    // 橡皮（白色不透明圆头笔画）
    StrokeRenderers.register('pencil:eraser', (ctx, s) => {
      StrokeRenderers.baseStroke(ctx, s, 1);
    });

    // 形状（原版语义：轮廓=描边宽 outlineWidth，填充=fillMode 用 fillColor，大小=纹理笔触 fillSize）
    StrokeRenderers.register('shape', (ctx, s) => {
      const closed = ShapeGeometry.buildPath(ctx, s.shape, s.x0, s.y0, s.x1, s.y1);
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
    });

    // 文字（多行 fillText；对齐以 boxW 为基准宽；背景填充逐行色块；下划线/删除线手绘）
    StrokeRenderers.register('text', (ctx, s) => {
      const style = (s.bold ? 'bold ' : '') + (s.italic ? 'italic ' : '');
      ctx.font = `${style}${s.fontSize}px ${s.fontFamily}`;
      ctx.textBaseline = 'top';
      ctx.globalAlpha = s.alpha;
      const lines = s.text.split('\n');
      const lineH = s.fontSize * 1.25;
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
      ctx.globalAlpha = 1;
    });
  }

  /** 纹理填充：clip 已生效，在包围盒内沿水平扫描线用笔刷渲染器铺满（复用笔刷引擎） */
  static textureFill(ctx: CanvasRenderingContext2D, s: StrokeItem): void {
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

  /** 单路径描边（铅笔/橡皮及笔刷骨架共用） */
  static baseStroke(ctx: CanvasRenderingContext2D, s: StrokeItem, alpha: number): void {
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
}
