/**
 * 文档导出：当前文档 → 1:1 PixelMap / PNG 字节。
 *
 * 分层位图管线：导出直接使用 DocumentBitmap 的可见层合成，且不绘制棋盘格：
 * - 合成按底到顶顺序跳过隐藏层，并遵循 backgroundVisible；
 * - 合成离屏画布尺寸 w/d vp + transform 1/d（密度反向缩放），输出严格 w×h 像素；
 * - 全程 imageSmoothingEnabled=false，1:1 无重采样；
 * - 浮点 vp 与解码器取整导致 ±1px 时拉伸回文档像素（保证保存尺寸 = 状态栏尺寸）。
 */
import { image } from '@kit.ImageKit';
import { paint } from '../../model/PaintModel';
import { DocumentBitmap, screenDensity } from '../render/DocumentBitmap';
import { layers } from '../layers/LayerState';
import { deselect } from '../selection/SelectionCommands';

/** 当前文档 → PixelMap（白底 + 文档位图内容，与屏幕显示一致）；失败返回 null（调用方各自兜底） */
export async function renderDocumentPixelMap(): Promise<image.PixelMap | null> {
  const w = Math.max(1, Math.round(paint.canvasW));
  const h = Math.max(1, Math.round(paint.canvasH));
  DocumentBitmap.ensure();
  const src = DocumentBitmap.composite();
  const d = screenDensity();
  const off = new OffscreenCanvas(w / d, h / d);
  const ctx = off.getContext('2d', new RenderingContextSettings(true));
  ctx.imageSmoothingEnabled = false;
  ctx.setTransform(1 / d, 0, 0, 1 / d, 0, 0);
  if (src !== null) {
    try {
      ctx.drawImage(src, 0, 0, w, h);
    } finally {
      src.release().catch(() => {});
    }
  } else {
    // composite() 捕获内部异常；兜底路径也捕获 drawLayers 的异常，避免导出流程抛出。
    try {
      if (DocumentBitmap.docW > 0 && DocumentBitmap.docH > 0) {
        DocumentBitmap.drawLayers(ctx, 0, layers.items.length);
      }
    } catch (e) {
      return null;
    }
  }
  try {
    const pm = ctx.getPixelMap(0, 0, w / d, h / d);
    // 浮点 vp 与解码器取整导致 ±1px 时，拉伸回文档像素（保证保存尺寸 = 状态栏尺寸）
    const got = pm.getImageInfoSync();
    if (got.size.width !== w || got.size.height !== h) {
      await pm.scale(w / got.size.width, h / got.size.height);
    }
    return pm;
  } catch (e) {
    return null;
  }
}

/** 当前文档 → PNG 字节（供保存/分享写入文件）；失败返回 null */
export async function renderDocumentPng(): Promise<ArrayBuffer | null> {
  // 保存/分享应用粘贴；缩略图只读取位图，不应触发提交。
  if (paint.selection.pastePending) { deselect(); }
  const pm = await renderDocumentPixelMap();
  if (pm === null) {
    return null;
  }
  const packer = image.createImagePacker();
  try {
    return await packer.packToData(pm, { format: 'image/png', quality: 100 });
  } catch (e) {
    return null;
  } finally {
    try {
      await packer.release();
    } catch (e) {
    }
  }
}
