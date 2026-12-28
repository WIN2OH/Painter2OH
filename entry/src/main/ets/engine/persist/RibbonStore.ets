import { Context } from '@kit.AbilityKit';
import { preferences } from '@kit.ArkData';
import { hilog } from '@kit.PerformanceAnalysisKit';

const AUTO_HIDE_KEY: string = 'ribbonAutoHide';

/** 仅保存显示模式，临时展开状态不跨会话。 */
export class RibbonStore {
  static load(context: Context): boolean {
    try {
      const store = preferences.getPreferencesSync(context, { name: 'paint_settings' });
      return store.getSync(AUTO_HIDE_KEY, false) === true;
    } catch (e) {
      hilog.warn(0, 'PaintRibbon', '无法读取工具栏偏好，默认常驻');
      return false;
    }
  }

  static async save(context: Context, autoHide: boolean): Promise<void> {
    try {
      const store = preferences.getPreferencesSync(context, { name: 'paint_settings' });
      store.putSync(AUTO_HIDE_KEY, autoHide);
      await store.flush();
    } catch (e) {
      hilog.warn(0, 'PaintRibbon', '无法保存工具栏偏好');
    }
  }
}
