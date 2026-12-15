/**
 * 像素操作库：扫描线洪水填充 / 取色（纯函数，无组件依赖）
 * 从 view/PaintCanvasArea.ets 抽出。
 *
 * 位图管线坐标语义（2026-12-15 修正）：
 * getImageData/putImageData 与 getPixelMap 同为 **vp 原生坐标**（忽略 setTransform）。
 * 渲染目标 = 文档位图（物理像素 = 文档像素×density，vp 尺寸 = w/density）——
 * 文档坐标必须除以 density 换算成位图 vp 坐标再取/放像素，否则区域偏移 density 倍
 * （旧代码直传文档坐标：getImageData 被位图边界 clamp 后恰好退化正常，
 * 但 putImageData(0,0) 在大文档上会错位/丢像素，getPixelMap 选区捕获则明确偏移）。
 * seed 坐标同样按返回 ImageData 实际尺寸归一换算，与请求区域无关（自洽）。
 */
import { DocumentBitmap } from '../render/DocumentBitmap';

export class PixelOps {
  /** 扫描线洪水填充：直接改写 ctx 像素（入档/通知由调用方负责）
   *  tolerance 0-100：越大忽略越多颜色差异（像素差之和阈值 = tolerance*10.2，满量程 1020） */
  static floodFill(ctx: CanvasRenderer, canvasW: number, canvasH: number,
    x: number, y: number, hex: string, tolerance: number): void {
    try {
      // 文档像素 → 位图 vp 坐标（getImageData/putImageData 均按 vp 原生坐标）
      const d = DocumentBitmap.density > 0 ? DocumentBitmap.density : 1;
      const img = ctx.getImageData(0, 0, canvasW / d, canvasH / d);
      const w = img.width;
      const h = img.height;
      // seed：文档坐标 → ImageData 实际像素网格（返回尺寸可能被解码器对齐，按比例归一）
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
      const TOL = tolerance * 10.2;
      // 防死循环：填后像素 (nr,ng,nb,255) 仍匹配种子时扫描线无限循环，直接放弃。
      // 注意画布未画区域 alpha=0（组件背景白不在 ctx 像素内），alpha 差异必须计入。
      if (Math.abs(tr - nr) + Math.abs(tg - ng) + Math.abs(tb - nb) + Math.abs(ta - 255) <= TOL) {
        return;
      }
      const stack: number[] = [sy * w + sx];
      while (stack.length > 0) {
        const cur = stack.pop();
        if (cur === undefined) {
          break;
        }
        const col = cur % w;
        const row = (cur - col) / w;
        const rowBase = row * w;
        // 向左扩散（match 内联：像素差之和 <= TOL）
        let left = col;
        while (left > 0) {
          const i = (rowBase + left - 1) * 4;
          if (Math.abs(data[i] - tr) + Math.abs(data[i + 1] - tg)
            + Math.abs(data[i + 2] - tb) + Math.abs(data[i + 3] - ta) > TOL) {
            break;
          }
          left--;
        }
        // 向右扩散
        let right = col;
        while (right < w - 1) {
          const i = (rowBase + right + 1) * 4;
          if (Math.abs(data[i] - tr) + Math.abs(data[i + 1] - tg)
            + Math.abs(data[i + 2] - tb) + Math.abs(data[i + 3] - ta) > TOL) {
            break;
          }
          right++;
        }
        let upOpen = false;
        let downOpen = false;
        for (let i = left; i <= right; i++) {
          const pi = (rowBase + i) * 4;
          if (Math.abs(data[pi] - tr) + Math.abs(data[pi + 1] - tg)
            + Math.abs(data[pi + 2] - tb) + Math.abs(data[pi + 3] - ta) > TOL) {
            continue;
          }
          data[pi] = nr;
          data[pi + 1] = ng;
          data[pi + 2] = nb;
          data[pi + 3] = 255;
          if (row > 0) {
            const ui = pi - w * 4;
            const upMatch = Math.abs(data[ui] - tr) + Math.abs(data[ui + 1] - tg)
              + Math.abs(data[ui + 2] - tb) + Math.abs(data[ui + 3] - ta) <= TOL;
            if (upMatch && !upOpen) {
              stack.push(rowBase - w + i);
              upOpen = true;
            } else if (!upMatch) {
              upOpen = false;
            }
          }
          if (row < h - 1) {
            const di = pi + w * 4;
            const downMatch = Math.abs(data[di] - tr) + Math.abs(data[di + 1] - tg)
              + Math.abs(data[di + 2] - tb) + Math.abs(data[di + 3] - ta) <= TOL;
            if (downMatch && !downOpen) {
              stack.push(rowBase + w + i);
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
  static pickColor(ctx: CanvasRenderer, canvasW: number, canvasH: number,
    x: number, y: number): string {
    try {
      // 同 floodFill：位图 vp 坐标 = 文档坐标 / density
      const d = DocumentBitmap.density > 0 ? DocumentBitmap.density : 1;
      const img = ctx.getImageData(0, 0, canvasW / d, canvasH / d);
      const sx = Math.floor(x * img.width / canvasW);
      const sy = Math.floor(y * img.height / canvasH);
      if (sx < 0 || sy < 0 || sx >= img.width || sy >= img.height) {
        return '';
      }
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
}
