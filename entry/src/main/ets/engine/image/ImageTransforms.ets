/**
 * 图像变换入口（图像组：裁剪 / 翻转 / 旋转 / 重设大小与倾斜）。
 *
 * 统一做法：取当前文档位图快照 → 在离屏画布上按「模式 + 数值参数」烘焙出变换结果
 * （不用闭包：渲染参数一律数值，见 AGENTS 坑 8/22）→ 交给 DocumentTransformCommand 入历史。
 * 裁剪以选区包围盒为目标；无选区时裁剪为整幅（无操作）。
 * 旋转/翻转/重设大小作用于整幅图像，并自动清除选区（与原版一致）。
 */
import { image } from '@kit.ImageKit';
import { history } from '../PaintCommand';
import { paint } from '../../model/PaintModel';
import { DocumentBitmap } from '../render/DocumentBitmap';
import { DocumentTransformCommand } from '../commands/DocumentTransformCommand';
import { SelectionMask } from '../selection/SelectionMask';

export class ImageTransforms {
  /**
   * 烘焙变换结果。
   * mode: 'translate' | 'rot90' | 'rot180' | 'rot270' | 'flipH' | 'flipV' | 'matrix'
   * p0..p5：translate → (dx,dy)；matrix → (a,b,c,d,e,f)
   */
  private static bake(mode: string, oldW: number, oldH: number, newW: number, newH: number,
    p0: number, p1: number, p2: number, p3: number, p4: number, p5: number): image.PixelMap | null {
    const src = DocumentBitmap.snapshot();
    if (src === null) {
      return null;
    }
    const d = DocumentBitmap.density > 0 ? DocumentBitmap.density : 1;
    try {
      const off = new OffscreenCanvas(newW / d, newH / d);
      const c = off.getContext('2d', new RenderingContextSettings(true));
      c.imageSmoothingEnabled = false;
      c.setTransform(1 / d, 0, 0, 1 / d, 0, 0);
      c.clearRect(0, 0, newW, newH);
      if (mode === 'translate') {
        c.translate(p0, p1);
      } else if (mode === 'rot90') {
        c.translate(newW, 0);
        c.rotate(Math.PI / 2);
      } else if (mode === 'rot180') {
        c.translate(newW, 0);
        c.rotate(Math.PI);
      } else if (mode === 'rot270') {
        c.translate(0, newH);
        c.rotate(-Math.PI / 2);
      } else if (mode === 'flipH') {
        c.translate(newW, 0);
        c.scale(-1, 1);
      } else if (mode === 'flipV') {
        c.translate(0, newH);
        c.scale(1, -1);
      } else if (mode === 'matrix') {
        c.transform(p0, p1, p2, p3, p4, p5);
      }
      c.drawImage(src, 0, 0, oldW, oldH);
      return c.getPixelMap(0, 0, newW / d, newH / d);

    } catch (e) {
      return null;
    }
  }

  /** 入历史并刷新（apply 内部重建位图/持久化尺寸） */
  private static commit(pm: image.PixelMap | null, oldW: number, oldH: number,
    newW: number, newH: number, label: string): boolean {
    if (pm === null) {
      return false;
    }
    history.execute(new DocumentTransformCommand(pm, oldW, oldH, newW, newH, label));
    return true;
  }

  /** 裁剪到选区包围盒（无选区 = 无操作） */
  static crop(): boolean {
    if (!SelectionMask.active()) {
      return false;
    }
    const oldW = Math.max(1, Math.round(paint.canvasW));
    const oldH = Math.max(1, Math.round(paint.canvasH));
    const x = Math.max(0, Math.round(paint.selX));
    const y = Math.max(0, Math.round(paint.selY));
    const w = Math.max(1, Math.min(oldW - x, Math.round(paint.selW)));
    const h = Math.max(1, Math.min(oldH - y, Math.round(paint.selH)));
    if (w === oldW && h === oldH && x === 0 && y === 0) {
      return false;
    }
    // 直接按选区取图：getPixelMap 是 vp 原生坐标（忽略变换），文档像素需 /d 换算。
    // 比「离屏 translate 后重绘」可靠——不涉及 drawImage 的坐标单位歧义。
    const d = DocumentBitmap.density > 0 ? DocumentBitmap.density : 1;
    let pm: image.PixelMap | null = null;
    const ctx = DocumentBitmap.ctx;
    if (ctx !== null) {
      try {
        pm = ctx.getPixelMap(x / d, y / d, w / d, h / d);
      } catch (e) {
        pm = null;
      }
    }
    return ImageTransforms.commit(pm, oldW, oldH, w, h, 'crop');
  }

  /** 旋转（顺时针 90 / 180 / 270 度） */
  static rotate(degrees: number): boolean {
    const oldW = Math.max(1, Math.round(paint.canvasW));
    const oldH = Math.max(1, Math.round(paint.canvasH));
    if (degrees === 180) {
      const pm = ImageTransforms.bake('rot180', oldW, oldH, oldW, oldH, 0, 0, 0, 0, 0, 0);
      return ImageTransforms.commit(pm, oldW, oldH, oldW, oldH, 'rotate-180');
    }
    // 90 / 270：宽高互换
    const mode = degrees === 270 ? 'rot270' : 'rot90';
    const pm = ImageTransforms.bake(mode, oldW, oldH, oldH, oldW, 0, 0, 0, 0, 0, 0);
    return ImageTransforms.commit(pm, oldW, oldH, oldH, oldW, mode === 'rot90' ? 'rotate-90' : 'rotate-270');
  }

  /** 翻转：horizontal=true 左右翻转，false 上下翻转 */
  static flip(horizontal: boolean): boolean {
    const oldW = Math.max(1, Math.round(paint.canvasW));
    const oldH = Math.max(1, Math.round(paint.canvasH));
    const mode = horizontal ? 'flipH' : 'flipV';
    const pm = ImageTransforms.bake(mode, oldW, oldH, oldW, oldH, 0, 0, 0, 0, 0, 0);
    return ImageTransforms.commit(pm, oldW, oldH, oldW, oldH, mode === 'flipH' ? 'flip-h' : 'flip-v');
  }

  /**
   * 重设大小 + 倾斜（原版「重设大小和倾斜」对话框）：
   * - width/height：目标像素尺寸（按比例缩放原图）；
   * - skewX/skewY：水平/垂直倾斜角度（度，>0 向右/向下倾斜）；
   * 倾斜会把内容推出原范围，画布自动扩大到恰好容纳倾斜后的结果。
   */
  static resizeSkew(width: number, height: number, skewX: number, skewY: number): boolean {
    const oldW = Math.max(1, Math.round(paint.canvasW));
    const oldH = Math.max(1, Math.round(paint.canvasH));
    const sx = Math.max(1, Math.round(width)) / oldW;
    const sy = Math.max(1, Math.round(height)) / oldH;
    const tx = Math.tan(skewX * Math.PI / 180);
    const ty = Math.tan(skewY * Math.PI / 180);
    // 四个角在「缩放+剪切」后的位置（未平移），取包围盒作为新画布
    const xs: number[] = [0, sx * oldW, sx * tx * oldH, sx * oldW + sx * tx * oldH];
    const ys: number[] = [0, sy * ty * oldW, sy * oldH, sy * ty * oldW + sy * oldH];
    let minX = xs[0];
    let maxX = xs[0];
    let minY = ys[0];
    let maxY = ys[0];
    for (let i = 1; i < 4; i++) {
      if (xs[i] < minX) {
        minX = xs[i];
      }
      if (xs[i] > maxX) {
        maxX = xs[i];
      }
      if (ys[i] < minY) {
        minY = ys[i];
      }
      if (ys[i] > maxY) {
        maxY = ys[i];
      }
    }
    const newW = Math.max(1, Math.round(maxX - minX));
    const newH = Math.max(1, Math.round(maxY - minY));
    // x' = sx*x + sx*tx*y - minX；y' = sy*ty*x + sy*y - minY
    const pm = ImageTransforms.bake('matrix', oldW, oldH, newW, newH,
      sx, sy * ty, sx * tx, sy, -minX, -minY);
    return ImageTransforms.commit(pm, oldW, oldH, newW, newH, 'resize-skew');
  }
}
