/** HMS-only adapter. OpenHarmony branch should import BackgroundRemovalOhos instead. */
import { subjectSegmentation } from '@kit.CoreVisionKit';
import { image } from '@kit.ImageKit';
import { UIContext } from '@kit.ArkUI';
import { paint } from '../../model/PaintModel';
import { DocumentBitmap } from '../render/DocumentBitmap';
import { layers } from '../layers/LayerState';
import { SelectionSnapshot } from '../selection/SelectionMask';
import { settleSelection } from '../selection/SelectionCommands';
import { finishLayerEditing } from '../tools/LayerEditing';
import { BackgroundRemovalCommand } from './BackgroundRemovalCommand';
import { history } from '../PaintCommand';

function notify(ui: UIContext, message: string): void {
  try { ui.getPromptAction().showToast({ message: message, duration: 2500 }); } catch (e) { }
}

/** HMS Core Vision subject segmentation; output is limited to the active selection if present. */
export async function removeImageBackground(ui: UIContext): Promise<boolean> {
  if (paint.busy) { return false; }
  finishLayerEditing();
  settleSelection();
  if (!layers.active.visible) {
    notify(ui, '隐藏的图层无法编辑。');
    return false;
  }
  const ctx = DocumentBitmap.contextFor(layers.activeId);
  if (ctx === null) {
    notify(ui, '当前图层暂不可用。');
    return false;
  }

  const selection: SelectionSnapshot | null = paint.selection.active ? SelectionSnapshot.capture() : null;
  const docW = Math.max(1, Math.round(paint.document.canvasW));
  const docH = Math.max(1, Math.round(paint.document.canvasH));
  const x = selection === null ? 0 : Math.max(0, Math.round(selection.x));
  const y = selection === null ? 0 : Math.max(0, Math.round(selection.y));
  const w = selection === null ? docW : Math.max(1, Math.min(docW - x, Math.round(selection.w)));
  const h = selection === null ? docH : Math.max(1, Math.min(docH - y, Math.round(selection.h)));
  const density = DocumentBitmap.density > 0 ? DocumentBitmap.density : 1;

  let input: image.PixelMap | null = null;
  let foreground: image.PixelMap | null = null;
  let keepForeground: boolean = false;
  let initialized: boolean = false;
  paint.busy = true;
  paint.busyText = '正在移除背景…';
  try {
    input = ctx.getPixelMap(x / density, y / density, w / density, h / density);
    const initOk = await subjectSegmentation.init();
    if (!initOk) {
      notify(ui, '主体分割服务初始化失败，请稍后重试。');
      return false;
    }
    initialized = true;
    const result = await subjectSegmentation.doSegmentation({ pixelMap: input }, {
      maxCount: 20,
      enableSubjectForegroundImage: true
    });
    if (result.subjectCount <= 0 || result.fullSubject.foregroundImage === undefined) {
      notify(ui, '未检测到明显主体，请尝试更清晰的图片或调整选区。');
      return false;
    }
    foreground = result.fullSubject.foregroundImage;

    const info = foreground.getImageInfoSync();
    if (info.size.width <= 0 || info.size.height <= 0) {
      notify(ui, '主体分割结果格式异常。');
      return false;
    }
    history.execute(new BackgroundRemovalCommand(foreground, x, y, w, h, selection));
    keepForeground = true;
    notify(ui, selection === null ? '背景已移除。' : '选区背景已移除。');
    return true;
  } catch (e) {
    notify(ui, '背景移除失败，请稍后重试。');
    return false;
  } finally {
    paint.busy = false;
    if (foreground !== null && !keepForeground) { foreground.release().catch(() => {}); }
    if (input !== null) { input.release().catch(() => {}); }
    if (initialized) { subjectSegmentation.release().catch(() => {}); }
  }
}
