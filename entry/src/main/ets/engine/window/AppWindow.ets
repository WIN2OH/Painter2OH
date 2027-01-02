/**
 * 主窗口控制（窗口对象由 EntryAbility 存入 AppStorage('paintMainWindow')）。
 *
 * 真全屏 = 不带参数的 maximize()：SDK 默认 MaximizePresentation.ENTER_IMMERSIVE（API 20 起），
 * 窗口进入沉浸全屏铺满整屏，系统标题栏/任务栏仅光标悬停热区时显示；
 * 退出 = recover()：从全屏/最大化恢复为进入前的浮动窗口（尺寸位置还原，已是浮动则无动作）。
 * 标题栏最大化按钮是另一套语义（EXIT_IMMERSIVE 普通最大化），互不干扰。
 */
import { window } from '@kit.ArkUI';
import { paint } from '../../model/PaintModel';

export class AppWindow {
  /** 真全屏开关：置位 paint.viewport.fullscreen（隐藏应用 UI）同时窗口 maximize/recover */
  static setFullscreen(on: boolean): void {
    paint.ribbonFloating = false;
    paint.viewport.fullscreen = on;
    const win = AppStorage.get<window.Window>('paintMainWindow');
    if (!win) {
      return;
    }
    try {
      if (on) {
        win.setWindowBrightness(1).catch((): void => {
          // 亮度设置失败
        })
          // 亮度设置为最大
        win.maximize().catch(() : void=> {
          // 设备不支持最大化（如手机）：仅隐藏应用 UI
        });
      } else if (paint.maximized) {
        win.setWindowBrightness(-1).catch(() : void=> {
          // 亮度恢复失败
        })
          // 亮度恢复为默认
        win.recover().catch(() : void=> {
          // 恢复失败
        });
      }
    } catch (e) {
      console.error('AppWindow.setFullscreen error: ' + e);
    }
  }

  static toggleFullscreen(): void {
    AppWindow.setFullscreen(!paint.viewport.fullscreen);
  }
}
