/**
 * 应用内图像剪贴板（Phase 6：剪切 / 复制 / 粘贴）。
 *
 * 说明：先用**应用内剪贴板**（静态 PixelMap）实现，行为与 Windows 画图一致：
 * - 复制：把选区像素（无选区时整幅）抬成一张 PixelMap 保存；
 * - 剪切：复制 + 删除选区内容（复用 DeleteSelectionCommand，可撤销）；
 * - 粘贴：把剪贴板内容贴到文档左上角，超出画布时等比缩小到画布内，作为
 *   ImageCommand 入历史（可撤销）。
 * 像素捕获与落图都走已被验证的路径：`ctx.getPixelMap(...)` 取图、`drawImage` 贴图
 * （浮动选区的移动/裁剪都用这两条）。
 * 后续如需与其它应用互通，可再加系统剪贴板（@ohos.pasteboard 的 MIMETYPE_PIXELMAP）。
 */
import { image } from '@kit.ImageKit';
import { history } from '../PaintCommand';
import { paint } from '../../model/PaintModel';
import { DocumentBitmap } from '../render/DocumentBitmap';
import { ImageCommand } from '../commands/ImageCommand';
import { DeleteSelectionCommand, settleSelection } from './SelectionCommands';
import { SelectionSnapshot } from './SelectionMask';

export class SelectionClipboard {
  private static pm: image.PixelMap | null = null;
  private static w: number = 0;
  private static h: number = 0;

  static hasContent(): boolean {
    return SelectionClipboard.pm !== null;
  }

  /** 复制（选区为空则整幅）：返回是否成功 */
  static copy(): boolean {
    settleSelection();
    const ctx = DocumentBitmap.ctx;
    if (ctx === null) {
      return false;
    }
    const d = DocumentBitmap.density > 0 ? DocumentBitmap.density : 1;
    const docW = Math.max(1, Math.round(paint.canvasW));
    const docH = Math.max(1, Math.round(paint.canvasH));
    let x = 0;
    let y = 0;
    let w = docW;
    let h = docH;
    if (paint.selectionActive && paint.selW > 0 && paint.selH > 0) {
      x = Math.max(0, Math.round(paint.selX));
      y = Math.max(0, Math.round(paint.selY));
      w = Math.max(1, Math.min(docW - x, Math.round(paint.selW)));
      h = Math.max(1, Math.min(docH - y, Math.round(paint.selH)));
    }
    try {
      SelectionClipboard.pm = ctx.getPixelMap(x / d, y / d, w / d, h / d);
      SelectionClipboard.w = w;
      SelectionClipboard.h = h;
      paint.clipboardHas = true;
      return true;
    } catch (e) {
      return false;
    }
  }

  /** 剪切：复制后删除选区内容（无选区时不清空画布，与画图一致只复制） */
  static cut(): boolean {
    const ok = SelectionClipboard.copy();
    if (!ok) {
      return false;
    }
    if (paint.selectionActive && paint.selW > 0 && paint.selH > 0) {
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
    const docW = Math.max(1, Math.round(paint.canvasW));
    const docH = Math.max(1, Math.round(paint.canvasH));
    let w = Math.max(1, SelectionClipboard.w);
    let h = Math.max(1, SelectionClipboard.h);
    // 等比缩小到画布内（不放大，保持像素原尺寸）
    const scale = Math.min(1, Math.min(docW / w, docH / h));
    w = Math.max(1, Math.round(w * scale));
    h = Math.max(1, Math.round(h * scale));
    // 粘贴后进入选择工具并框住粘贴结果，方便立即拖动/裁剪（对齐画图体验）
    settleSelection();
    history.execute(new ImageCommand(pm, 0, 0, w, h, SelectionSnapshot.capture()));
    return true;
  }
}
