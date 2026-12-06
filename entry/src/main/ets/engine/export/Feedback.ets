/**
 * 通用反馈：toast 与错误文案（UIContext 版 showToast，避免废弃 API）。
 */
import { UIContext } from '@kit.ArkUI';
import { BusinessError } from '@kit.BasicServicesKit';

export function toast(uiContext: UIContext, message: string): void {
  try {
    uiContext.getPromptAction().showToast({ message: message, duration: 2500 });
  } catch (e) {
  }
}

export function errorText(e: Object): string {
  const err = e as BusinessError;
  if (err !== null && err !== undefined && err.message) {
    return err.message;
  }
  return String(e);
}
