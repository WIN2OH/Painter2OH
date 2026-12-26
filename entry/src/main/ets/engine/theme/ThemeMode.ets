/**
 * 主题态镜像（只读观察用）：跟随系统深浅色。
 * ArkUI 的 $r 颜色资源由系统按 colorMode 自动切换，但 Canvas 2D 只认字符串色值
 * （棋盘格、缩略预览等），这些地方需要知道当前是深色还是浅色。
 * 由 EntryAbility 在启动和 onConfigurationUpdate 时写入。
 */
@ObservedV2
export class ThemeMode {
  @Trace dark: boolean = false;
}

export const themeMode: ThemeMode = new ThemeMode();
