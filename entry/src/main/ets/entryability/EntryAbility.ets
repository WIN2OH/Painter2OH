import { AbilityConstant, common, Configuration, ConfigurationConstant, UIAbility, Want } from '@kit.AbilityKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { window } from '@kit.ArkUI';
import { deviceInfo, SuppressWarnings, SuppressWarningsType } from '@kit.BasicServicesKit';
import { paint } from '../model/PaintModel';
import { CanvasSizeStore, StoreContext } from '../engine/persist/CanvasSizeStore';
import { RibbonStore } from '../engine/persist/RibbonStore';
import { themeMode } from '../engine/theme/ThemeMode';
import { syncWindowTheme } from '../engine/theme/WindowTheme';

const DOMAIN = 0x0000;

/** 系统当前是否深色（取不到配置时按浅色处理） */
function isDarkConfig(context: common.UIAbilityContext): boolean {
  try {
    const cfg = context.config.colorMode;
    return cfg === ConfigurationConstant.ColorMode.COLOR_MODE_DARK;
  } catch (e) {
    return false;
  }
}

export default class EntryAbility extends UIAbility {
  /** 主窗口引用（深浅色切换时刷新窗口底色用；onWindowStageCreate 里赋值） */
  private static mainWindow: window.Window | null = null;

  onCreate(want: Want, launchParam: AbilityConstant.LaunchParam): void {
    hilog.info(DOMAIN, 'testTag', '%{public}s', 'Ability onCreate');
    // 主窗口引用由 onWindowStageCreate 的 AppStorage 注入，这里无需保存实例
    // 画布尺寸持久化（用户要求：保持上次正常退出时的图片尺寸）：
    // UI 创建前恢复——PaintState 单例此刻尚未被视图消费，直接改字段即可生效；
    // 同时注入应用级 Context（模型/命令层 save 时取不到组件 Context 用）
    StoreContext.appContext = this.context.getApplicationContext();
    paint.ribbonFloating = false;
    paint.ribbonAutoHide = RibbonStore.load(StoreContext.appContext);
    // 主题态镜像（Canvas 2D 字符串色需要它：棋盘格等）
    themeMode.initialize(this.context, isDarkConfig(this.context));
    const saved = CanvasSizeStore.load(this.context);
    if (saved !== null) {
      paint.canvasW = saved[0];
      paint.canvasH = saved[1];
    }
  }

  onDestroy(): void {
    hilog.info(DOMAIN, 'testTag', '%{public}s', 'Ability onDestroy');
  }

  @SuppressWarnings({ rules: [SuppressWarningsType.SYSCAP] })
  onWindowStageCreate(windowStage: window.WindowStage): void {
    // Main window is created, set main page for this ability
    hilog.info(DOMAIN, 'testTag', '%{public}s', 'Ability onWindowStageCreate');

    windowStage.on('windowStageEvent', (event: window.WindowStageEventType) => {
      if (event === window.WindowStageEventType.INACTIVE) {
        paint.ribbonFloating = false;
      }
    });
    windowStage.loadContent('pages/Index', (err) => {
      if (err.code) {
        hilog.error(DOMAIN, 'testTag', 'Failed to load the content. Cause: %{public}s', JSON.stringify(err));
        return;
      }
      hilog.info(DOMAIN, 'testTag', 'Succeeded in loading the content.');
      // SDK 要求窗口和页面加载完成后再调用 setColorMode。
      themeMode.apply(this.context, themeMode.choice);
    });

    windowStage.getMainWindow((err, mainWindow) => {
      if (err && err.code) {
        hilog.error(DOMAIN, 'testTag', 'Failed to get main window: %{public}s', JSON.stringify(err));
        return;
      }
      try {
        let windowClass = windowStage.getMainWindowSync();

        if (deviceInfo.deviceType == '2in1') {
          /*          windowClass.resizeAsync(900,1395).catch((error: number) => {
                      hilog.error(error, 'testTag', 'Failed to resizeAsync. Cause: %{public}s'); // 窗口尺寸失败
                    })*/
          windowClass.setWindowLimits({
            maxWidth: Infinity,
            minWidth: 800,
            maxHeight: Infinity,
            minHeight: 600
          }).catch((err: number) => {
            hilog.error(err, 'testTag', 'Failed to setWindowLimits. Cause: %{public}s'); // 窗口尺寸失败
          })
          try {
            windowClass.setWindowDecorVisible(false); //设置系统标题栏在窗口中隐藏。
            windowClass.setWindowTitleButtonVisible(false, false, false); //设置窗口标题栏按钮可见性
          } catch (error) {
            hilog.info(error, 'testTag', 'Failed to setWindowDecorVisible. Cause: %{public}s'); //  设置系统标题栏在窗口中隐藏失败
          }
        } else {
          windowClass.setSpecificSystemBarEnabled('navigationIndicator', false)
            .then(() => {
              hilog.info(DOMAIN, 'testTag', 'Succeeded in setSpecificSystemBarEnabled.');
            })
            .catch((err: BusinessError) => {
              console.error(`隐藏导航条失败，错误码：${err.code}，错误信息：${err.message}`);
            });
        }
      } catch (error) {
        // Handle the error.
      }
      AppStorage.setOrCreate<window.Window>('paintMainWindow', mainWindow);
      EntryAbility.mainWindow = mainWindow;
      // 维护最大化状态：AppStorage + paint.maximized（V2 组件读后者）
      try {
        const syncMax = (st: window.WindowStatusType): void => {
          const max = st === window.WindowStatusType.MAXIMIZE || st === window.WindowStatusType.FULL_SCREEN;
          AppStorage.setOrCreate<boolean>('paintWindowMaximized', max);
          paint.maximized = max;
        };
        syncMax(mainWindow.getWindowStatus());
        mainWindow.on('windowStatusChange', (st: window.WindowStatusType) => {
          syncMax(st);
        });
      } catch (e) {
      }
      // 窗口底色 + 状态栏配色（与主题同源；主题变更时设置页也会调同一函数）
      syncWindowTheme(mainWindow);
      if (deviceInfo.deviceType === '2in1' || deviceInfo.deviceType === 'tablet') {
        // setWindowContainerColor 仅 2in1/平板可用（phone 无此 API）
        try {
          // 深浅色用同一容器描边（该接口在部分设备不可用，颜色不随主题变化）
          mainWindow.setWindowContainerColor('#00FFFFFF', '#808080');
        } catch (e) {
        }
      }
    });

  }

  onWindowStageDestroy(): void {
    // Main window is destroyed, release UI related resources
    hilog.info(DOMAIN, 'testTag', '%{public}s', 'Ability onWindowStageDestroy');
  }

  onForeground(): void {
    themeMode.updateSystem(isDarkConfig(this.context));
    // Ability has brought to foreground
    hilog.info(DOMAIN, 'testTag', '%{public}s', 'Ability onForeground');
  }

  onBackground(): void {
    // Ability has back to background
    hilog.info(DOMAIN, 'testTag', '%{public}s', 'Ability onBackground');
  }

  /** 系统深浅色切换：同步主题镜像并刷新窗口底色 */
  @SuppressWarnings({ rules: [SuppressWarningsType.SYSCAP] })
  onConfigurationUpdate(config: Configuration): void {
    try {
      const isDark = config.colorMode === ConfigurationConstant.ColorMode.COLOR_MODE_DARK;
      themeMode.updateSystem(isDark);
    } catch (e) {
    }
    syncWindowTheme();
  }
}
