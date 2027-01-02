/**
 * 图片文档操作：新建文档 / 打开图片（替换当前文档）/ 导入到画布（叠加为可撤销命令）。
 *
 * 冻结/崩溃防护（模拟器性能极差）：
 * - 选择器与解码全程异步，解码期间 paint.busy 驱动遮罩，既防重复触发又给用户反馈；
 * - 解码长边上限 MAX_IMAGE_DIM，大图先降采样（26MB 级），不允许原图直解；
 * - 打开后缩放「只缩小不放大」：超大图不会生成超大 canvas 纹理（模拟器 GPU 的崩溃源）；
 * - 任何失败都只 toast，不抛到 UI 线程。
 */
import { common } from '@kit.AbilityKit';
import { UIContext } from '@kit.ArkUI';
import { BusinessError } from '@kit.BasicServicesKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { paint } from '../../model/PaintModel';
import { SelectionFloat } from '../selection/SelectionFloat';
import { history, ToolSession } from '../PaintCommand';
import { ImageCommand } from '../commands/ImageCommand';
import { decodeImage, DecodedImage } from './ImageLoader';
import { isPickerCancel, pickImageUri } from './ImagePicker';
import { resetSaveTarget } from '../export/ImageSaver';
import { CanvasSizeStore } from '../persist/CanvasSizeStore';
import { layers } from '../layers/LayerState';
import { ToolRegistry } from '../tools/ToolRegistry';

/** 解码长边上限：2560² RGBA ≈ 26MB，足以覆盖 3120×2080 模拟器截图且不拖垮模拟器 */
export const MAX_IMAGE_DIM: number = 2560;

/** 串行锁：选择器/解码进行中忽略再次触发 */
let picking: boolean = false;

function toast(uiContext: UIContext, message: string): void {
  try {
    uiContext.getPromptAction().showToast({ message: message, duration: 2500 });
  } catch (e) {
  }
}

function errorText(e: Object): string {
  const err = e as BusinessError;
  if (err !== null && err !== undefined && err.message) {
    return err.message;
  }
  return String(e);
}

/** 打开图片后缩放：适配视口但不超过 100%（不放大），5 的倍数吸附 */
function pickOpenZoom(): void {
  const vw = paint.viewportW;
  const vh = paint.viewportH;
  if (vw <= 0 || vh <= 0) {
    paint.setZoom(100);
    return;
  }
  const k = Math.min(vw / paint.canvasW, vh / paint.canvasH) * 100;
  paint.setZoom(Math.max(10, Math.min(100, Math.floor(k / 5) * 5)));
}

/** 打开：画布换成图片像素尺寸，清空历史，图片作为基础命令（可撤销） */
function applyDocument(context: common.Context, img: DecodedImage): void {
  SelectionFloat.cancel();
  paint.textEditing = false;
  paint.selection.clearSelection();
  resetSaveTarget();
  paint.canvasW = img.width;
  paint.canvasH = img.height;
  CanvasSizeStore.save(context, paint.canvasW, paint.canvasH);
  pickOpenZoom();
  // 打开图片 = 新文档：先清掉旧图层，再清历史（clear 触发的重放会为新的空白层分配位图），
  // 图片命令随后写入这个空白层。
  layers.reset();
  // 带透明通道的图片（如 PNG 抠图）：自动隐藏背景色，让棋盘格透出来，
  // 否则白色背景会盖住透明区域，看不出哪里是透明的（也无法直接编辑透明区）。
  // 不透明图片（JPEG 等）保持默认显示背景，与原有打开行为一致。
  layers.backgroundVisible = !img.hasAlpha;
  history.clear();
  history.execute(new ImageCommand(img.pixelMap, 0, 0, img.width, img.height));
  // 打开图片属于「新文档」，不算未保存修改
  paint.modified = false;
  paint.title = `${img.name} - 画图`;
}

/** 导入：按画布尺寸预缩放，叠加到左上角（可撤销；canvas 尺寸不变） */
function applyImport(img: DecodedImage): void {
  SelectionFloat.commitIfActive();
  history.execute(new ImageCommand(img.pixelMap, 0, 0, img.width, img.height));
}

/**
 * 结束当前工具上未落地的绘制：形状编辑会话、未闭合多边形都在 onDeactivate 里收口，
 * 再清掉残留预览笔画。换文档（新建/打开）前必须调用，否则这些内容会跨文档存活。
 */
function endPendingToolWork(): void {
  try {
    ToolRegistry.current().onDeactivate();
  } catch (e) {
    hilog.warn(0x0000, 'testTag', 'onDeactivate failed before document swap');
  }
  ToolSession.preview = null;
}

async function loadAndApply(context: common.Context, uri: string, asDocument: boolean): Promise<void> {
  paint.busyText = asDocument ? '正在打开图片…' : '正在导入图片…';
  paint.busy = true;
  try {
    if (asDocument) {
      // 打开图片同样换文档：先把旧文档上未落地的形状会话收口，
      // 否则它会跟着存活到新打开的图片上（与「新建」同类问题）。
      endPendingToolWork();
      const img = await decodeImage(uri, MAX_IMAGE_DIM, 0, 0);
      applyDocument(context, img);
    } else {
      const img = await decodeImage(uri, MAX_IMAGE_DIM, paint.canvasW, paint.canvasH);
      applyImport(img);
    }
  } finally {
    paint.busy = false;
  }
}

/** 文件菜单「打开」：选择图片并作为新文档打开 */
export async function openImageDocument(context: common.Context, uiContext: UIContext): Promise<void> {
  if (picking) {
    return;
  }
  picking = true;
  try {
    const uri = await pickImageUri(context);
    if (uri.length === 0) {
      return;
    }
    await loadAndApply(context, uri, true);
  } catch (e) {
    const be = e as BusinessError;
    hilog.error(0x0000, 'testTag', 'open failed code=%{public}d msg=%{public}s',
      be !== null && be !== undefined ? be.code : -999,
      be !== null && be !== undefined ? be.message : String(e));
    if (!isPickerCancel(e)) {
      toast(uiContext, `打开图片失败：${errorText(e)}`);
    }
  } finally {
    picking = false;
  }
}

/** 文件菜单「导入到画布」：选择图片并叠加到当前画布 */
export async function importImageToCanvas(context: common.Context, uiContext: UIContext): Promise<void> {
  if (picking) {
    return;
  }
  picking = true;
  try {
    const uri = await pickImageUri(context);
    if (uri.length === 0) {
      return;
    }
    await loadAndApply(context, uri, false);
  } catch (e) {
    if (!isPickerCancel(e)) {
      toast(uiContext, `导入图片失败：${errorText(e)}`);
    }
  } finally {
    picking = false;
  }
}

/** 新建空白文档，沿用当前宽高并清空历史与保存目标。 */
export function newImageDocument(context: common.Context): void {
  // 未落地的形状编辑会话、多边形草稿属于旧文档：必须**先收口**再新建。
  // 否则会话会活到新文档上，下一次点击才提交，表现为"新建的空白图上凭空出现形状"。
  // onDeactivate 会在旧文档的位图上提交（随后 history.clear 一并清掉），不会留到新图。
  endPendingToolWork();
  // 浮动选区属于旧文档：新建时直接丢弃（否则浮动内容会被画到空白新图上）
  SelectionFloat.cancel();
  paint.resetDocument();
  CanvasSizeStore.save(context, paint.canvasW, paint.canvasH);
  layers.reset();
  history.clear();
  resetSaveTarget();
  paint.title = '无标题 - 画图';
}

/** 请求新建文档：有未保存修改先弹保存提示（保存/不保存通过后自动新建，取消则不动），否则直接新建 */
export function requestNewDocument(context: common.Context): void {
  if (paint.modified || paint.selection.pastePending) {
    paint.savePromptAction = 'new';
    paint.savePromptOpen = true;
    return;
  }
  newImageDocument(context);
}

/** 请求打开图片：有未保存修改先弹保存提示（保存/不保存通过后自动拉起选择器，取消则不动），否则直接打开 */
export function requestOpenDocument(context: common.Context, uiContext: UIContext): void {
  if (paint.modified || paint.selection.pastePending) {
    paint.savePromptAction = 'open';
    paint.savePromptOpen = true;
    return;
  }
  openImageDocument(context, uiContext).catch(() => {
    // 打开失败已在内部 toast；此处仅消费 Promise 抑制未处理拒绝
  });
}
