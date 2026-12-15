/**
 * 文档导出：当前文档 → 1:1 PixelMap / PNG 字节。
 *
 * 位图显示管线（2026-12-14）：导出直接合成自 DocumentBitmap 快照
 * （与屏幕显示同一位图源，所见即所得），不再重放命令栈：
 * - 快照为透明底（白底来自组件背景），导出必须显式铺白底再叠加；
 * - 合成离屏画布尺寸 w/d vp + transform 1/d（密度反向缩放），输出严格 w×h 像素；
 * - 全程 imageSmoothingEnabled=false，1:1 无重采样；
 * - 浮点 vp 与解码器取整导致 ±1px 时拉伸回文档像素（保证保存尺寸 = 状态栏尺寸）。
 */
import { image } from '@kit.ImageKit';
import { paint } from '../../model/PaintModel';
import { DocumentBitmap, screenDensity } from '../render/DocumentBitmap';

/** 当前文档 → PixelMap（白底 + 文档位图内容，与屏幕显示一致）；失败返回 null（调用方各自兜底） */
export async function renderDocumentPixelMap(): Promise<image.PixelMap | null> {
  const w = Math.max(1, Math.round(paint.canvasW));
  const h = Math.max(1, Math.round(paint.canvasH));
  DocumentBitmap.ensure();
  const src = DocumentBitmap.snapshot();
  const d = screenDensity();
  const off = new OffscreenCanvas(w / d, h / d);
  const ctx = off.getContext('2d', new RenderingContextSettings(true));
  ctx.imageSmoothingEnabled = false;
  ctx.setTransform(1 / d, 0, 0, 1 / d, 0, 0);
  ctx.fillStyle = '#FFFFFF';
  ctx.fillRect(0, 0, w, h);
  if (src !== null) {
    ctx.drawImage(src, 0, 0, w, h);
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
