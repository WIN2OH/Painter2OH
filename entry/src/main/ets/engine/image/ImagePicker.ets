/**
 * 系统文件选择器（图片）：DocumentViewPicker（文件管理选择页，零权限、单张、只筛图片后缀）。
 * 用户取消返回空串（空数组或错误码 13900042），其它异常抛 Error 由调用方提示。
 */
import { picker } from '@kit.CoreFileKit';
import { common } from '@kit.AbilityKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { hilog } from '@kit.PerformanceAnalysisKit';

const DOMAIN = 0x0000;

/** 后缀过滤器（描述|后缀列表，逗号分隔） */
const IMAGE_FILTER: string = '图片 (.png, .jpg, .jpeg, .bmp, .gif, .webp)|.png,.jpg,.jpeg,.bmp,.gif,.webp';

/** 用户取消选择：picker 常见取消错误码（不同版本可能以空数组返回，调用方两者都按取消处理） */
export function isPickerCancel(e: Object): boolean {
  const err = e as BusinessError;
  return err !== null && err !== undefined && err.code === 13900042;
}

/** 打开系统图片选择器，返回选中 URI；用户取消返回空串 */
export async function pickImageUri(context: common.Context): Promise<string> {
  const options: picker.DocumentSelectOptions = new picker.DocumentSelectOptions();
  options.maxSelectNumber = 1;
  options.fileSuffixFilters = [IMAGE_FILTER];
  const viewPicker: picker.DocumentViewPicker = new picker.DocumentViewPicker(context);
  try {
    const uris: string[] = await viewPicker.select(options);
    hilog.info(DOMAIN, 'testTag', 'picker result count=%{public}d', uris === null || uris === undefined ? -1 : uris.length);
    if (uris === null || uris === undefined || uris.length === 0) {
      return '';
    }
    return uris[0];
  } catch (e) {
    const err = e as BusinessError;
    const code = err !== null && err !== undefined ? err.code : -999;
    const msg = err !== null && err !== undefined ? err.message : String(e);
    hilog.error(DOMAIN, 'testTag', 'picker failed code=%{public}d msg=%{public}s', code, msg);
    if (code === 13900042) {
      return '';
    }
    throw new Error(msg);
  }
}
