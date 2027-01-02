/**
 * 应用内图像剪贴板（Phase 6：剪切 / 复制 / 粘贴）。
 *
 * 说明：先用**应用内剪贴板**（静态 PixelMap）实现，行为与 Windows 画图一致：
 * - 复制：把选区像素（无选区时整幅）抬成一张 PixelMap 保存；
 * - 剪切：复制 + 删除选区内容（复用 DeleteSelectionCommand，可撤销）；
 * - 粘贴：把剪贴板内容贴到文档左上角，超出画布时等比缩小到画布内，作为
 *   独立浮块预览，确认时才写入历史。
 * 像素捕获与落图都走已被验证的路径：`ctx.getPixelMap(...)` 取图、`drawImage` 贴图
 * （浮动选区的移动/裁剪都用这两条）。
 * 后续如需与其它应用互通，可再加系统剪贴板（@ohos.pasteboard 的 MIMETYPE_PIXELMAP）。
 */
import { image } from '@kit.ImageKit';
import { history } from '../PaintCommand';
import { paint } from '../../model/PaintModel';
import { DocumentBitmap } from '../render/DocumentBitmap';
import { SelectionFloat } from './SelectionFloat';
import { Preview } from '../render/Preview';
import { PaintTool } from '../../model/PaintTypes';
import { DeleteSelectionCommand, settleSelection, switchPaintTool } from './SelectionCommands';
import { SelectionMask, SelectionSnapshot } from './SelectionMask';

export class SelectionClipboard {
  private static pm: image.PixelMap | null = null;
  private static w: number = 0;
  private static h: number = 0;

  static hasContent(): boolean {
    return SelectionClipboard.pm !== null;
  }

  /** 复制只替换引用，不释放旧 PixelMap（历史命令可能仍持有它）。 */
  private static replace(pm: image.PixelMap, w: number, h: number): void {
    SelectionClipboard.pm = pm;
    SelectionClipboard.w = w;
    SelectionClipboard.h = h;
    paint.clipboardHas = true;
  }

  /** 复制（选区为空则整幅）：返回是否成功 */
  static copy(): boolean {
    // 剪贴板仍持有原始浮块，不从画布读取被覆盖的底图。
    if (paint.selection.pastePending) { return true; }
    const hadSelection = paint.selection.active;
    settleSelection();
    if (hadSelection && !paint.selection.active) {
      // 整块移出画布后没有可复制的交集，不应退回到复制整幅。
      return false;
    }
    const ctx = DocumentBitmap.ctx;
    if (ctx === null) {
      return false;
    }
    const d = DocumentBitmap.density > 0 ? DocumentBitmap.density : 1;
    const docW = Math.max(1, Math.round(paint.document.canvasW));
    const docH = Math.max(1, Math.round(paint.document.canvasH));
    let x = 0;
    let y = 0;
    let w = docW;
    let h = docH;
    if (paint.selection.active && paint.selection.w > 0 && paint.selection.h > 0) {
      x = Math.max(0, Math.round(paint.selection.x));
      y = Math.max(0, Math.round(paint.selection.y));
      w = Math.max(1, Math.min(docW - x, Math.round(paint.selection.w)));
      h = Math.max(1, Math.min(docH - y, Math.round(paint.selection.h)));
    }
    try {
      const pm = ctx.getPixelMap(x / d, y / d, w / d, h / d);
      if (paint.selection.raster) {
        SelectionClipboard.maskToSelection(pm, SelectionSnapshot.capture());
      }
      SelectionClipboard.replace(pm, w, h);
      return true;
    } catch (e) {
      return false;
    }
  }

  /** 剪切：复制后删除选区内容（无选区时不清空画布，与画图一致只复制） */
  static cut(): boolean {
    if (paint.selection.pastePending) {
      SelectionFloat.cancelTransform();
      Preview.render();
      return true;
    }
    const ok = SelectionClipboard.copy();
    if (!ok) {
      return false;
    }
    if (paint.selection.active && paint.selection.w > 0 && paint.selection.h > 0) {
      history.execute(new DeleteSelectionCommand(SelectionSnapshot.capture()));
    }
    return true;
  }

  /** 粘贴：贴到文档左上角（超出画布等比缩小），可撤销 */
  static paste(): boolean {
    const pm = SelectionClipboard.pm;
    if (pm === null) {
      return false;
    }
    const docW = Math.max(1, Math.round(paint.document.canvasW));
    const docH = Math.max(1, Math.round(paint.document.canvasH));
    let w = Math.max(1, SelectionClipboard.w);
    let h = Math.max(1, SelectionClipboard.h);
    // 等比缩小到画布内（不放大，保持像素原尺寸）
    const scale = Math.min(1, Math.min(docW / w, docH / h));
    w = Math.max(1, Math.round(w * scale));
    h = Math.max(1, Math.round(h * scale));
    // 粘贴后进入选择工具并框住粘贴结果，方便立即拖动/裁剪（对齐画图体验）
    settleSelection();
    if (paint.tool !== PaintTool.Select) { switchPaintTool(PaintTool.Select); }
    SelectionFloat.beginPaste(pm, w, h);
    Preview.render();
    return true;
  }

  /** 反向选择复制时只保留补集范围内的像素，其余置透明。 */
  private static maskToSelection(pm: image.PixelMap, sel: SelectionSnapshot): void {
    try {
      const info = pm.getImageInfoSync();
      const pw = info.size.width;
      const ph = info.size.height;
      const rowBytes = pm.getBytesNumberPerRow();
      const total = pm.getPixelBytesNumber();
      if (pw <= 0 || ph <= 0 || rowBytes < pw * 4 || total < rowBytes * ph) {
        return;
      }
      const buf = new ArrayBuffer(total);
      pm.readPixelsToBufferSync(buf);
      const bytes = new Uint8Array(buf);
      for (let y = 0; y < ph; y++) {
        const docY = sel.y + Math.floor(y * sel.h / ph);
        const row = y * rowBytes;
        for (let x = 0; x < pw; x++) {
          const docX = sel.x + Math.floor(x * sel.w / pw);
          if (!SelectionMask.hit(sel, docX, docY)) {
            const i = row + x * 4;
            bytes[i] = 0;
            bytes[i + 1] = 0;
            bytes[i + 2] = 0;
            bytes[i + 3] = 0;
          }
        }
      }
      pm.writeBufferToPixelsSync(buf);
    } catch (_e) {
    }
  }
}
