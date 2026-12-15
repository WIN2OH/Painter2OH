/**
 * 分享图片：文档 → 临时 PNG（cacheDir）→ 系统分享面板（ShareKit systemShare）。
 *
 * 说明：
 * - 分享的是应用沙箱文件 URI（fileUri.getUriFromPath），分享服务可读；
 * - ShareController 需保持引用直到面板 dismiss，否则可能被回收导致面板关闭；
 * - 导出/写盘期间 paint.busy 遮罩 + 串行锁；无分享服务时提示失败。
 */
import { common } from '@kit.AbilityKit';
import { UIContext } from '@kit.ArkUI';
import { systemShare } from '@kit.ShareKit';
import { uniformTypeDescriptor } from '@kit.ArkData';
import { fileIo as fs, fileUri } from '@kit.CoreFileKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { paint } from '../../model/PaintModel';
import { commitEditingText } from '../tools/TextTool';
import { renderDocumentPng } from './CanvasExporter';
import { documentBaseName } from './DocName';
import { errorText, toast } from './Feedback';

let sharing: boolean = false;
let lastSharePath: string = '';
/** 面板存活期间持有控制器引用 */
let activeController: systemShare.ShareController | null = null;

async function writeShareFile(context: common.UIAbilityContext, buffer: ArrayBuffer | null): Promise<string> {
  if (buffer === null) {
    throw new Error('导出图片失败');
  }
  if (lastSharePath.length > 0) {
    try {
      await fs.unlink(lastSharePath);
    } catch (e) {
    }
  }
  const path = `${context.cacheDir}/paint_share_${Date.now()}.png`;
  try {
    const file = await fs.open(path, fs.OpenMode.CREATE | fs.OpenMode.READ_WRITE | fs.OpenMode.TRUNC);
    try {
      await fs.write(file.fd, buffer);
    } finally {
      try {
        await fs.close(file);
      } catch (e) {
      }
    }
  } catch (e) {
    throw new Error(errorText(e));
  }
  lastSharePath = path;
  return path;
}

/** 拉起系统分享面板 */
export async function shareImage(context: common.UIAbilityContext, ui: UIContext): Promise<void> {
  if (sharing) {
    return;
  }
  sharing = true;
  paint.busyText = '正在准备分享…';
  paint.busy = true;
  try {
    commitEditingText();
    const buffer = await renderDocumentPng();
    if (buffer === null) {
      throw new Error('导出图片失败');
    }
    const path = await writeShareFile(context, buffer);
    const fileName = `${documentBaseName()}.png`;
    const record: systemShare.SharedRecord = {
      utd: uniformTypeDescriptor.UniformDataType.PNG,
      uri: fileUri.getUriFromPath(path),
      title: fileName
    };
    const data = new systemShare.SharedData(record);
    const controller = new systemShare.ShareController(data);
    activeController = controller;
    controller.on('dismiss', () => {
      activeController = null;
    });
    const options: systemShare.ShareControllerOptions = {
      selectionMode: systemShare.SelectionMode.SINGLE
    };
    try {
      await controller.show(context, options);
    } catch (e) {
      activeController = null;
      throw new Error(errorText(e));
    }
  } catch (e) {
    hilog.error(0x0000, 'testTag', 'share failed %{public}s', errorText(e));
    toast(ui, `分享失败：${errorText(e)}`);
  } finally {
    paint.busy = false;
    sharing = false;
  }
}
