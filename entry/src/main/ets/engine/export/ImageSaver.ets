/**
 * 保存图片：选择文件及格式 → 合成可见图层 → 编码并写文件。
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
import { renderDocumentBytes } from './CanvasExporter';
import { documentBaseName, nameFromUri } from './DocName';
import { errorText, toast } from './Feedback';
import { ImageExportFormat, ImageExportFormats, SaveAsFormat } from './ImageExportFormat';

/** 当前文档的保存目标（仅本进程内有效；文档切换时清空） */
let savedUri: string = '';
let savedName: string = '';
let savedFormat: ImageExportFormat = 'png';
let saving: boolean = false;

/** 新建/打开文档时调用：忘记旧的保存目标 */
export function resetSaveTarget(): void {
  savedUri = '';
  savedName = '';
  savedFormat = 'png';
}

/** 写文件（fs.open/fs.write 可抛；包 try 转成 Error 上抛，由 saveImage 统一 toast） */
async function writeFile(uri: string, buffer: ArrayBuffer): Promise<void> {
  let fd = -1;
  try {
    const file = await fs.open(uri, fs.OpenMode.READ_WRITE | fs.OpenMode.CREATE | fs.OpenMode.TRUNC);
    fd = file.fd;
    const written = await fs.write(fd, buffer);
    if (written !== buffer.byteLength) { throw new Error('图片未完整写入，请检查存储空间'); }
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



class SaveTarget {
  uri: string = '';
  name: string = '';
  format: ImageExportFormat = 'png';
}

/** Open the system picker with only encoders available on this device. */
async function pickSaveTarget(context: common.Context, formats: ImageExportFormat[],
  defaultFormat: ImageExportFormat): Promise<SaveTarget | null> {
  const result: SaveTarget = new SaveTarget();
  const options: picker.DocumentSaveOptions = new picker.DocumentSaveOptions();
  options.newFileNames = [`${documentBaseName()}${ImageExportFormats.extension(defaultFormat)}`];
  const suffixes: string[] = [];
  for (const format of formats) {
    suffixes.push(`${ImageExportFormats.label(format)}|${ImageExportFormats.extension(format)}`);
  }
  options.fileSuffixChoices = suffixes;
  const viewPicker: picker.DocumentViewPicker = new picker.DocumentViewPicker(context);
  try {
    const uris: string[] = await viewPicker.save(options);
    if (uris === null || uris === undefined || uris.length === 0) {
      return null;
    }
    const uri = uris[0];
    const format = ImageExportFormats.fromPath(nameFromUri(uri));
    if (format === null || formats.indexOf(format) < 0) {
      throw new Error('不支持该文件扩展名，请从格式列表中选择一种图片格式');
    }
    result.uri = uri;
    result.name = nameFromUri(uri);
    result.format = format;
    return result;
  } catch (e) {
    if (isPickerCancel(e)) {
      return null;
    }
    throw new Error(errorText(e));
  }
}

async function saveTo(uri: string, fileName: string, format: ImageExportFormat, buffer: ArrayBuffer,
  ui: UIContext): Promise<void> {
  await writeFile(uri, buffer);
  savedUri = uri;
  savedName = fileName;
  savedFormat = format;
  paint.document.title = `${fileName} - 画图`;
  paint.document.modified = false;
  toast(ui, `已保存 ${fileName}`);
}

/**
 * 保存当前文档。
 * @param saveAs true = 另存为（强制弹框）；false = 保存（有目标则覆盖）
 * @param requestedFormat 另存为子菜单指定格式；'other' 选择本机可编码的其他格式。
 * @returns true = 已写入文件；false = 用户取消或保存失败
 */
export async function saveImage(context: common.UIAbilityContext, ui: UIContext, saveAs: boolean,
  requestedFormat?: SaveAsFormat): Promise<boolean> {
  if (saving) {
    return false;
  }
  saving = true;
  paint.busyText = '正在保存图片…';
  paint.busy = true;
  try {
    const available = await ImageExportFormats.supported();
    let formats: ImageExportFormat[] = available;
    if (saveAs && requestedFormat !== undefined) {
      if (requestedFormat === 'other') {
        formats = [];
        if (available.indexOf('webp') >= 0) { formats.push('webp'); }
        if (available.indexOf('heic') >= 0) { formats.push('heic'); }
        if (available.indexOf('tiff') >= 0) { formats.push('tiff'); }
        if (formats.length === 0) { throw new Error('此设备没有可用的其他图片编码格式'); }
      } else {
        if (available.indexOf(requestedFormat) < 0) {
          throw new Error(`${ImageExportFormats.label(requestedFormat)}在此设备上不可用`);
        }
        formats = [requestedFormat];
      }
    }
    let target: SaveTarget | null = null;
    // 直接覆盖已有目标；失败（如临时授权失效）则退回弹框
    if (!saveAs && savedUri.length > 0) {
      commitEditingText();
      const buffer = await renderDocumentBytes(savedFormat);
      if (buffer === null) { throw new Error('导出图片失败'); }
      try {
        await saveTo(savedUri, savedName, savedFormat, buffer, ui);
        return true;
      } catch (e) {
        hilog.warn(0x0000, 'testTag', 'overwrite failed, fallback to save dialog');
      }
    }
    const preferredFormat: ImageExportFormat = requestedFormat === undefined ? savedFormat : formats[0];
    const defaultFormat: ImageExportFormat = formats.indexOf(preferredFormat) >= 0
      ? preferredFormat : (formats.indexOf('png') >= 0 ? 'png' : formats[0]);
    if (formats[0] !== defaultFormat) {
      formats.splice(formats.indexOf(defaultFormat), 1);
      formats.unshift(defaultFormat);
    }
    target = await pickSaveTarget(context, formats, defaultFormat);
    if (target === null) {
      return false;
    }
    // Text commit and rendering happen only after the user has confirmed a destination.
    commitEditingText();
    const buffer = await renderDocumentBytes(target.format);
    if (buffer === null) { throw new Error('导出图片失败'); }
    await saveTo(target.uri, target.name, target.format, buffer, ui);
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
