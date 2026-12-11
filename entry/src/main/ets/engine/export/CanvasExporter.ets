/**
 * 文档导出：把当前文档（按命令栈重放）渲染成 1:1 的 PixelMap / PNG 字节。
 *
 * 设计要点：
 * - 用 OffscreenCanvas + 密度反向缩放（尺寸 w/d vp、transform 1/d），
 *   使导出的像素尺寸严格等于文档像素（实测含奇数边 201×101 也精确），不依赖视图缩放；
 * - 先铺白底（主画布白底来自组件背景，导出必须显式填充）；
 * - 重放期间临时替换 RenderContext.ctx（CanvasRenderer 抽象），结束后恢复，屏幕画布不受影响；
 * - 不改 zoom / 画布尺寸，导出不依赖当前视口。
 */
import { image } from '@kit.ImageKit';
import { display } from '@kit.ArkUI';
import { paint } from '../../model/PaintModel';
import { history, PaintCommand, RenderContext } from '../PaintCommand';

/** 屏幕密度（vp → px 系数）；导出尺寸 = 文档像素 / 密度 vp */
function screenDensity(): number {
  const d = display.getDefaultDisplaySync().densityPixels;
  return d > 0 ? d : 1;
}

/** 当前文档 → PixelMap（白底 + 全部已提交命令） */
export async function renderDocumentPixelMap(): Promise<image.PixelMap> {
  const w = Math.max(1, Math.round(paint.canvasW));
  const h = Math.max(1, Math.round(paint.canvasH));
  const d = screenDensity();
  const off = new OffscreenCanvas(w / d, h / d);
  const ctx = off.getContext('2d', new RenderingContextSettings(true));
  // 与屏幕画布一致：最近邻插值（1:1 重放时保持像素原样，不做平滑）
  ctx.imageSmoothingEnabled = false;
  // 文档逻辑坐标 → 离屏物理像素：1 逻辑像素 = 1 输出像素
  ctx.setTransform(1 / d, 0, 0, 1 / d, 0, 0);
  ctx.fillStyle = '#FFFFFF';
  ctx.fillRect(0, 0, w, h);
  const saved = RenderContext.instance.ctx;
  RenderContext.instance.ctx = ctx;
  try {
    for (const cmd of history.undoStack) {
      (cmd as PaintCommand).apply();
    }
  } finally {
    RenderContext.instance.ctx = saved;
  }
  const pm = ctx.getPixelMap(0, 0, w / d, h / d);
  // 浮点 vp 与解码器取整导致 ±1px 时，拉伸回文档像素（保证保存尺寸 = 状态栏尺寸）
  const got = pm.getImageInfoSync();
  if (got.size.width !== w || got.size.height !== h) {
    await pm.scale(w / got.size.width, h / got.size.height);
  }
  return pm;
}

/** 当前文档 → PNG 字节（供保存/分享写入文件） */
export async function renderDocumentPng(): Promise<ArrayBuffer> {
  const pm = await renderDocumentPixelMap();
  const packer = image.createImagePacker();
  try {
    return await packer.packToData(pm, { format: 'image/png', quality: 100 });
  } finally {
    try {
      await packer.release();
    } catch (e) {
    }
  }
}
