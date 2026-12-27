/**
 * 窗口系统层的主题同步（窗口底色 + 状态栏配色）。
 *
 * 为什么需要单独一层：`ApplicationContext.setColorMode` 只切换**应用内资源解析**，
 * 不会改窗口底下的系统栏。验收时实测：强制深色后内容已是深色，而顶部状态栏仍是浅色
 * `#CDDAE6`，形成一条反色横条——这就是"颜色混乱"。
 * 所以主题每次变化都必须同时刷新窗口系统栏，且配色与 themeMode.dark 同源。
 *
 * 放这里而不是 EntryAbility：EntryAbility 依赖 paint 与持久化，视图反向依赖它会形成
 * 循环导入；窗口对象本来就在 AppStorage('paintMainWindow')。
 */
import { window } from '@kit.ArkUI';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { themeMode } from './ThemeMode';

const DOMAIN: number = 0x0000;

/** 浅色主题的窗口底色 / 状态栏配色 */
const LIGHT_WINDOW_BG: string = '#D0F3F3F3';
const LIGHT_STATUS_BAR: string = '#00F3F3F3';
const LIGHT_STATUS_TEXT: string = '#000000';
/** 深色主题的窗口底色 / 状态栏配色 */
const DARK_WINDOW_BG: string = '#D0202020';
const DARK_STATUS_BAR: string = '#00202020';
const DARK_STATUS_TEXT: string = '#FFFFFF';

/** 取当前主窗口（窗口未创建时返回 null，调用方静默跳过） */
export function mainWindowOrNull(): window.Window | null {
  const w = AppStorage.get<window.Window>('paintMainWindow');
  return w !== null && w !== undefined ? w : null;
}

/**
 * 按当前主题刷新窗口底色与状态栏；
 * 传入 win 可避免重复取窗口（EntryAbility 里已有引用）。
 */
export function syncWindowTheme(win?: window.Window): void {
  const target = win !== undefined && win !== null ? win : mainWindowOrNull();
  if (target === null) {
    return;
  }
  const dark = themeMode.dark;
  try {
    target.setWindowBackgroundColor(dark ? DARK_WINDOW_BG : LIGHT_WINDOW_BG);
  } catch (e) {
    hilog.warn(DOMAIN, 'PaintTheme', 'setWindowBackgroundColor 失败');
  }
  try {
    // 只设状态栏：导航条在 HarmonyOS 设备上不支持该能力，传了会被忽略
    target.setWindowSystemBarProperties({
      statusBarColor: dark ? DARK_STATUS_BAR : LIGHT_STATUS_BAR,
      statusBarContentColor: dark ? DARK_STATUS_TEXT : LIGHT_STATUS_TEXT
    }).catch(() => {
      hilog.warn(DOMAIN, 'PaintTheme', 'setWindowSystemBarProperties 失败');
    });
  } catch (e) {
    hilog.warn(DOMAIN, 'PaintTheme', 'setWindowSystemBarProperties 不可用');
  }
}
