/**
 * 像素操作库：扫描线洪水填充 / 取色（纯函数，无组件依赖）
 * 从 view/PaintCanvasArea.ets 抽出。
 */
import { StrokeItem } from '../../model/StrokeItem';

export class PixelOps {
  /** 扫描线洪水填充：直接改写 ctx 像素（入档/通知由调用方负责） */
  static floodFill(ctx: CanvasRenderingContext2D, canvasW: number, canvasH: number,
    x: number, y: number, hex: string): void {
    try {
      const img = ctx.getImageData(0, 0, canvasW, canvasH);
      const w = img.width;
      const h = img.height;
      const sx = Math.floor(x * w / canvasW);
      const sy = Math.floor(y * h / canvasH);
      if (sx < 0 || sy < 0 || sx >= w || sy >= h) {
        return;
      }
      const data = img.data;
      const idx0 = (sy * w + sx) * 4;
      const tr = data[idx0];
      const tg = data[idx0 + 1];
      const tb = data[idx0 + 2];
      const ta = data[idx0 + 3];
      const nr = parseInt(hex.substring(1, 3), 16);
      const ng = parseInt(hex.substring(3, 5), 16);
      const nb = parseInt(hex.substring(5, 7), 16);
      if (Math.abs(tr - nr) + Math.abs(tg - ng) + Math.abs(tb - nb) < 8 && ta === 255) {
        return;
      }
      const TOL = 96;
      const match = (i: number): boolean => {
        const dr = Math.abs(data[i] - tr);
        const dg = Math.abs(data[i + 1] - tg);
        const db = Math.abs(data[i + 2] - tb);
        const da = Math.abs(data[i + 3] - ta);
        return dr + dg + db + da <= TOL;
      };
      const stack: number[] = [sy * w + sx];
      while (stack.length > 0) {
        const cur = stack.pop();
        if (cur === undefined) {
          break;
        }
        let left = cur % w;
        let row = (cur - left) / w;
        while (left > 0 && match((row * w + left - 1) * 4)) {
          left--;
        }
        let right = cur % w;
        while (right < w - 1 && match((row * w + right + 1) * 4)) {
          right++;
        }
        let upOpen = false;
        let downOpen = false;
        for (let i = left; i <= right; i++) {
          const p = row * w + i;
          const pi = p * 4;
          if (!match(pi)) {
            continue;
          }
          data[pi] = nr;
          data[pi + 1] = ng;
          data[pi + 2] = nb;
          data[pi + 3] = 255;
          if (row > 0) {
            const upMatch = match((row - 1) * w * 4 + i * 4);
            if (upMatch && !upOpen) {
              stack.push((row - 1) * w + i);
              upOpen = true;
            } else if (!upMatch) {
              upOpen = false;
            }
          }
          if (row < h - 1) {
            const downMatch = match((row + 1) * w * 4 + i * 4);
            if (downMatch && !downOpen) {
              stack.push((row + 1) * w + i);
              downOpen = true;
            } else if (!downMatch) {
              downOpen = false;
            }
          }
        }
      }
      ctx.putImageData(img, 0, 0);
    } catch (e) {
      // 像素访问不可用时忽略填充
    }
  }

  /** 取画布 (x,y) 逻辑坐标处像素色；失败返回 '' */
  static pickColor(ctx: CanvasRenderingContext2D, canvasW: number, canvasH: number,
    x: number, y: number): string {
    try {
      const img = ctx.getImageData(0, 0, canvasW, canvasH);
      const sx = Math.floor(x * img.width / canvasW);
      const sy = Math.floor(y * img.height / canvasH);
      const idx = (sy * img.width + sx) * 4;
      const r = img.data[idx];
      const g = img.data[idx + 1];
      const b = img.data[idx + 2];
      const hex = (v: number): string => {
        const s = v.toString(16);
        return s.length === 1 ? '0' + s : s;
      };
      return '#' + hex(r) + hex(g) + hex(b);
    } catch (e) {
      return '';
    }
  }

  /** 生成纯色（填充笔画重绘用）：直接在 ctx 上执行洪水填充语义 */
  static renderFill(ctx: CanvasRenderingContext2D, canvasW: number, canvasH: number, s: StrokeItem): void {
    PixelOps.floodFill(ctx, canvasW, canvasH, s.x0, s.y0, s.color);
  }
}
