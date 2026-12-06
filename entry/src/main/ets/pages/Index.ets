/**
 * 主页面：标题栏 → 命令栏 → 功能区 → 画布区 → 状态栏
 * 菜单/弹窗均为系统 bindPopup（挂在各触发按钮上），本页不承载面板。
 * 全屏（F11 / 查看菜单）：隐藏标题栏/命令栏/功能区/状态栏，画布占满，顶部中央浮动还原按钮。
 */
import { PaintTitleBar } from '../view/PaintTitleBar';
import { PaintCommandBar } from '../view/PaintCommandBar';
import { PaintRibbon } from '../view/PaintRibbon';
import { PaintCanvasArea } from '../view/PaintCanvasArea';
import { PaintStatusBar } from '../view/PaintStatusBar';
import { paint } from '../model/PaintModel';
import { history } from '../engine/PaintCommand';
import { deviceInfo } from '@kit.BasicServicesKit';

@Entry
@Component
struct Index {
  @State MainOnFocused: boolean = true;

  build() {
    Stack() {
      Column() {
        if (!paint.fullscreen) {
          if (deviceInfo.deviceType === '2in1') {
            PaintTitleBar()
          }
          PaintCommandBar()
          PaintRibbon()
        }
        PaintCanvasArea()
          .layoutWeight(1)
        if (!paint.fullscreen && paint.showStatusBar) {
          PaintStatusBar()
        }
      }
      .width('100%')
      .height('100%')

      // 全屏还原按钮（顶部中央浮动，仅全屏时显示）
      if (paint.fullscreen) {
        Row() {
          Image($r('app.media.paint_fullscreen'))
            .width(16)
            .height(16)
            .draggable(false)
            .opacity(0.7)
          Text('退出全屏')
            .fontSize(12)
            .fontColor($r('app.color.paint_close_hover_glyph'))
            .margin({ left: 6 })
        }
        .padding({ left: 12, right: 12, top: 6, bottom: 6 })
        .borderRadius(14)
        .backgroundColor($r('app.color.paint_fullscreen_scrim'))
        .position({ x: '50%', y: 10 })
        .translate({ x: '-50%' })
        .onClick(() => {
          paint.fullscreen = false;
        })
      }
    }
    .width('100%')
    .height('100%')
    .backgroundColor(this.MainOnFocused ? Color.Transparent : $r('app.color.window_background'))
    .backdropBlur(100)
    .onBlur(() => { this.MainOnFocused = false; })
    .onFocus(() => { this.MainOnFocused = true; })
    .expandSafeArea([SafeAreaType.SYSTEM], [SafeAreaEdge.TOP, SafeAreaEdge.BOTTOM])
    // 正式快捷键（与菜单一致）：Ctrl+Z 撤销 / Ctrl+Y·Ctrl+Shift+Z 重做 / Ctrl+N 新建 / F11 全屏切换 / Esc 退全屏
    .focusable(true)
    .defaultFocus(true)
    .onKeyEvent((e: KeyEvent) => {
      if (e.type !== KeyType.Down) {
        return;
      }
      // KeyEvent 无 ctrlKey 属性：修饰键状态用 getModifierKeyState（API 12+，可选方法需判空）
      const ctrlDown = e.getModifierKeyState ? e.getModifierKeyState(['Ctrl']) : false;
      const shiftDown = e.getModifierKeyState ? e.getModifierKeyState(['Shift']) : false;
      if (ctrlDown) {
        const t = e.keyText.toLowerCase();
        if (t === 'z' && shiftDown) {
          history.redo();
        } else if (t === 'z') {
          history.undo();
        } else if (t === 'y') {
          history.redo();
        } else if (t === 'n') {
          history.clear();
        }
        return;
      }
      // 正式快捷键（与菜单一致）：Ctrl+Z 撤销 / Ctrl+Y·Ctrl+Shift+Z 重做 / Ctrl+N 新建 / F11(2094) 全屏切换 / Esc(66) 退全屏
      // keyCode 判断（keyText 形式不稳定）；字母键 keyText 已 toLowerCase
      if (e.keyCode === 2094) {
        paint.fullscreen = !paint.fullscreen;
      } else if (e.keyCode === 66 && paint.fullscreen) {
        paint.fullscreen = false;
      }
    })
  }
}
