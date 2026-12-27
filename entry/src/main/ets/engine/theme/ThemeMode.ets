import { common, ConfigurationConstant } from '@kit.AbilityKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { preferences } from '@kit.ArkData';

const THEME_STORE: string = 'paint_settings';
const THEME_KEY: string = 'themeMode';

/**
 * 应用主题设置：'system' 跟随系统，'light'/'dark' 强制应用模式。
 * `dark` 是"应用最终显示成深色"的镜像，供 Canvas 2D 直传字符串色（棋盘格、缩略图）读取；
 * ArkUI 的 `$r` 颜色由系统按应用 colorMode 解析，窗口系统栏由 EntryAbility.syncWindowTheme 同步。
 * 三者必须同源（都以 themeMode.dark 为准），否则会出现半深半浅。
 */
@ObservedV2
export class ThemeMode {
  @Trace dark: boolean = false;
  @Trace choice: string = 'system';
  private systemDark: boolean = false;
  private store: preferences.Preferences | null = null;

  initialize(context: common.UIAbilityContext, isSystemDark: boolean): void {
    this.systemDark = isSystemDark;
    try {
      this.store = preferences.getPreferencesSync(context, { name: THEME_STORE });
      const saved = this.store.getSync(THEME_KEY, 'system') as string;
      this.choice = saved === 'light' || saved === 'dark' ? saved : 'system';
    } catch (e) {
      this.choice = 'system';
    }
    this.refreshDark();
  }

  updateSystem(isSystemDark: boolean): void {
    this.systemDark = isSystemDark;
    this.refreshDark();
  }

  /**
   * 写入选择、调用 setColorMode 并立即更新镜像。
   * setColorMode 只改应用内资源解析，**不同步窗口系统栏**——系统栏必须由调用方
   * （EntryAbility.syncWindowTheme）一并刷新，否则会出现"内容深、状态栏浅"的割裂。
   */
  apply(context: common.Context, choice: string): boolean {
    const mode = choice === 'light' || choice === 'dark' ? choice : 'system';
    this.choice = mode;
    this.refreshDark();
    try {
      context.getApplicationContext().setColorMode(mode === 'dark'
        ? ConfigurationConstant.ColorMode.COLOR_MODE_DARK
        : (mode === 'light'
          ? ConfigurationConstant.ColorMode.COLOR_MODE_LIGHT
          : ConfigurationConstant.ColorMode.COLOR_MODE_NOT_SET));
    } catch (e) {
      hilog.error(0, 'PaintTheme', 'setColorMode 失败：%{public}s', mode);
    }
    try {
      if (this.store === null) {
        this.store = preferences.getPreferencesSync(context, { name: THEME_STORE });
      }
      this.store.putSync(THEME_KEY, this.choice);
      this.store.flush().catch(() => { hilog.warn(0, 'PaintTheme', '主题偏好写入失败'); });
      return true;
    } catch (e) {
      hilog.warn(0, 'PaintTheme', '无法保存主题偏好');
      return false;
    }
  }

  private refreshDark(): void {
    this.dark = this.choice === 'dark' || (this.choice === 'system' && this.systemDark);
  }
}

export const themeMode: ThemeMode = new ThemeMode();
