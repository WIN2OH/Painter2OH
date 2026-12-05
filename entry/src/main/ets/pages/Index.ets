/**
 * 主页面：标题栏 → 命令栏 → 功能区 → 画布区 → 状态栏
 * Ribbon 弹窗已改用系统 bindPopup（挂在各组按钮容器上），本页不再承载 flyout 面板。
 */
import { PaintTitleBar } from '../view/PaintTitleBar';
import { PaintCommandBar } from '../view/PaintCommandBar';
import { PaintRibbon } from '../view/PaintRibbon';
import { PaintCanvasArea } from '../view/PaintCanvasArea';
import { PaintStatusBar } from '../view/PaintStatusBar';
import { deviceInfo } from '@kit.BasicServicesKit';

@Entry
@Component
struct Index {
  @State MainOnFocused: boolean = true;

  build() {
    Stack() {
      Column() {
        if (deviceInfo.deviceType === '2in1'){
          PaintTitleBar()
        }
        PaintCommandBar()
        PaintRibbon()
        PaintCanvasArea()
          .layoutWeight(1)
        PaintStatusBar()
      }
      .width('100%')
      .height('100%')
    }
    .width('100%')
    .height('100%')
    .backgroundColor(this.MainOnFocused ? Color.Transparent : $r('app.color.window_background'))
    .backdropBlur(100)
    .onBlur(() => { this.MainOnFocused = false; })
    .onFocus(() => { this.MainOnFocused = true; })
    .expandSafeArea([SafeAreaType.SYSTEM], [SafeAreaEdge.TOP, SafeAreaEdge.BOTTOM])
  }
}
