/** OpenHarmony stub: keep the shared UI buildable without HMS Core Vision Kit. */
import { UIContext } from '@kit.ArkUI';

export async function removeImageBackground(ui: UIContext): Promise<boolean> {
  try {
    ui.getPromptAction().showToast({ message: '当前系统暂不提供背景移除功能。', duration: 2500 });
  } catch (e) {
  }
  return false;
}
