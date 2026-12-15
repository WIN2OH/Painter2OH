/**
 * 保存图片：文档 → PNG → 系统「保存」选择器（DocumentViewPicker.save，零权限）→ 写文件。
 *
 * 语义对齐桌面画图：
 * - 保存（Ctrl+S）：已保存过则直接覆盖原 URI（不弹窗）；否则弹系统保存框；
 * - 另存为：总是弹系统保存框，成功后记住新目标；
 * - 打开的图片 / 新建文档会清掉旧目标（resetSaveTarget）。
 *
 * 稳定性：导出与写盘全程异步，期间 paint.busy 遮罩 + 模块级串行锁；取消选择静默返回。
 */
import { common } from '@kit.AbilityKit';
import { UIContext } from '@kit.ArkUI';
import { fileIo as fs, picker } from '@kit.CoreFileKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { paint } from '../../model/PaintModel';
import { isPickerCancel } from '../image/ImagePicker';
import { commitEditingText } from '../tools/TextTool';
import { renderDocumentPng } from './CanvasExporter';
import { documentBaseName, nameFromUri } from './DocName';
import { errorText, toast } from './Feedback';

/** 当前文档的保存目标（仅本进程内有效；文档切换时清空） */
let savedUri: string = '';
let savedName: string = '';
let saving: boolean = false;

/** 新建/打开文档时调用：忘记旧的保存目标 */
export function resetSaveTarget(): void {
  savedUri = '';
  savedName = '';
}

/** 写文件（fs.open/fs.write 可抛；包 try 转成 Error 上抛，由 saveImage 统一 toast） */
async function writeFile(uri: string, buffer: ArrayBuffer): Promise<void> {
  let fd = -1;
  try {
    const file = await fs.open(uri, fs.OpenMode.READ_WRITE | fs.OpenMode.CREATE | fs.OpenMode.TRUNC);
    fd = file.fd;
    await fs.write(fd, buffer);
  } catch (e) {
    throw new Error(errorText(e));
  } finally {
    if (fd >= 0) {
      try {
        await fs.close(fd);
      } catch (e) {
      }
    }
  }
}



/** 弹系统保存选择器；用户取消返回空串 */
async function pickSaveUri(context: common.Context, fileName: string): Promise<string> {
  const options: picker.DocumentSaveOptions = new picker.DocumentSaveOptions();
  options.newFileNames = [fileName];
  options.fileSuffixChoices = ['.png'];
  const viewPicker: picker.DocumentViewPicker = new picker.DocumentViewPicker(context);
  try {
    const uris: string[] = await viewPicker.save(options);
    if (uris === null || uris === undefined || uris.length === 0) {
      return '';
    }
    return uris[0];
  } catch (e) {
    if (isPickerCancel(e)) {
      return '';
    }
    throw new Error(errorText(e));
  }
}

async function saveTo(uri: string, fileName: string, buffer: ArrayBuffer, ui: UIContext): Promise<void> {
  await writeFile(uri, buffer);
  savedUri = uri;
  savedName = fileName;
  paint.title = `${fileName} - 画图`;
  paint.modified = false;
  toast(ui, `已保存 ${fileName}`);
}

/**
 * 保存当前文档。
 * @param saveAs true = 另存为（强制弹框）；false = 保存（有目标则覆盖）
 * @returns true = 已写入文件；false = 用户取消或保存失败
 */
export async function saveImage(context: common.UIAbilityContext, ui: UIContext, saveAs: boolean): Promise<boolean> {
  if (saving) {
    return false;
  }
  saving = true;
  paint.busyText = '正在保存图片…';
  paint.busy = true;
  try {
    // 编辑中的文字先提交，保证保存内容与屏幕一致
    commitEditingText();
    const buffer = await renderDocumentPng();
    if (buffer === null) {
      throw new Error('导出图片失败');
    }
    // 直接覆盖已有目标；失败（如临时授权失效）则退回弹框
    if (!saveAs && savedUri.length > 0) {
      try {
        await saveTo(savedUri, savedName, buffer, ui);
        return true;
      } catch (e) {
        hilog.warn(0x0000, 'testTag', 'overwrite failed, fallback to save dialog');
        resetSaveTarget();
      }
    }
    const fileName = savedName.length > 0 && saveAs ? savedName : `${documentBaseName()}.png`;
    const uri = await pickSaveUri(context, fileName);
    if (uri.length === 0) {
      return false;
    }
    await saveTo(uri, nameFromUri(uri), buffer, ui);
    return true;
  } catch (e) {
    hilog.error(0x0000, 'testTag', 'save failed %{public}s', errorText(e));
    toast(ui, `保存失败：${errorText(e)}`);
    return false;
  } finally {
    paint.busy = false;
    saving = false;
  }
}
