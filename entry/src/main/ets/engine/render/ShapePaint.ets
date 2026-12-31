import { StrokeItem } from '../../model/StrokeItem';
import { screenDensity } from './DocumentBitmap';

/** 固定种子的透明纹理瓦片。直接给原始路径着色，避免扫描线破坏后续描边。 */
export class ShapePaint {
  private static tiles: Map<string, ImageBitmap> = new Map<string, ImageBitmap>();

  private static tile(mode: string, color: string): ImageBitmap {
    const key = mode + ':' + color;
    const cached = ShapePaint.tiles.get(key);
    if (cached !== undefined) { return cached; }
    const side = mode === 'watercolor' ? 128 : 64;
    const d = screenDensity();
    const canvas = new OffscreenCanvas(side / d, side / d);
    const tile = canvas.getContext('2d', new RenderingContextSettings(false));
    tile.setTransform(1 / d, 0, 0, 1 / d, 0, 0);
    tile.fillStyle = color;
    let seed = 137;
    // 水彩在不同尺度上插值，首尾采样同一组值，避免接缝和规则波纹。
    const noise: number[] = [];
    if (mode === 'watercolor') {
      for (let i = 0; i < 32 * 32; i++) {
        seed = (1664525 * seed + 1013904223) >>> 0;
        noise.push(seed / 4294967296);
      }
    }
    for (let y = 0; y < side; y++) {
      const v = y * 2 * Math.PI / side;
      for (let x = 0; x < side; x++) {
        seed = (1664525 * seed + 1013904223) >>> 0;
        const grain = seed / 4294967296;
        const u = x * 2 * Math.PI / side;
        if (mode === 'crayon') {
          tile.globalAlpha = grain < 0.18 ? 0.08 : Math.min(1, grain + 0.32);
        } else if (mode === 'pencil') {
          tile.globalAlpha = 0.16 + 0.54 * grain + 0.09 * Math.sin(21 * v + 6 * u);
        } else if (mode === 'oilbrush') {
          tile.globalAlpha = 0.81 + 0.12 * Math.sin(19 * v + 2 * Math.sin(u)) + 0.07 * grain;
        } else {
          tile.globalAlpha = 0.36 + 0.15 * ShapePaint.wash(noise, x, y, 8) +
            0.1 * ShapePaint.wash(noise, x, y, 32) + 0.08 * grain;
        }
        tile.fillRect(x, y, 1, 1);
      }
    }
    const bitmap = tile.transferToImageBitmap();
    if (ShapePaint.tiles.size >= 16) { ShapePaint.tiles.clear(); }
    ShapePaint.tiles.set(key, bitmap);
    return bitmap;
  }

  private static wash(noise: number[], x: number, y: number, count: number): number {
    const u = x * count / 128;
    const v = y * count / 128;
    const i = Math.floor(u);
    const j = Math.floor(v);
    const next = (i + 1) % count;
    const top = j * count;
    const bottom = ((j + 1) % count) * count;
    const a = noise[top + i] + (noise[top + next] - noise[top + i]) * (u - i);
    const b = noise[bottom + i] + (noise[bottom + next] - noise[bottom + i]) * (u - i);
    return a + (b - a) * (v - j);
  }

  private static style(ctx: CanvasRenderer, mode: string, color: string, alpha: number): string | CanvasPattern {
    ctx.globalAlpha = mode === 'marker' ? alpha * 0.6 : alpha;
    if (mode !== 'crayon' && mode !== 'oilbrush' && mode !== 'pencil' && mode !== 'watercolor') { return color; }
    return ctx.createPattern(ShapePaint.tile(mode, color), 'repeat') ?? color;
  }

  static draw(ctx: CanvasRenderer, s: StrokeItem, closed: boolean): void {
    ctx.save();
    if (closed && s.fillMode !== 'none') {
      ctx.fillStyle = ShapePaint.style(ctx, s.fillMode, s.fillColor, s.alpha);
      ctx.fill();
    }
    if (s.outlineMode !== 'none') {
      ctx.lineWidth = s.width;
      ctx.lineCap = 'round';
      ctx.lineJoin = 'round';
      ctx.strokeStyle = ShapePaint.style(ctx, s.outlineMode, s.color, s.alpha);
      ctx.stroke();
    }
    ctx.restore();
  }
}
