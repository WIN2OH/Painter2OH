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
import { TextToolbar } from '../view/TextToolbar';
import { ImagePropsDialog } from '../view/ImagePropsDialog';
import { EditColorsDialog } from '../view/EditColorsDialog';
import { SaveChangesDialog } from '../view/SaveChangesDialog';
import { paint, PaintTool } from '../model/PaintModel';
import { history } from '../engine/PaintCommand';
import { commitEditingText } from '../engine/tools/TextTool';
import { SelectionFloat } from '../engine/selection/SelectionFloat';
import { selectAllPixels } from '../engine/selection/SelectionCommands';
import { Preview } from '../engine/render/Preview';
import { openImageDocument } from '../engine/image/ImageDocument';
import { saveImage } from '../engine/export/ImageSaver';
import { ACCENT } from '../view/Common';
import { deviceInfo } from '@kit.BasicServicesKit';
import { common } from '@kit.AbilityKit';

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

      // 文本格式条浮层（文字工具激活时，Ribbon 底缘下方；原版为 Popup 浮层不占布局）
      // 仅用 position(y)，x 由根 Stack 居中（不用 translate；否则 bindPopup 锚点会偏移）
      if (!paint.fullscreen && paint.tool === PaintTool.Text) {
        Row() {
          Blank()
            .hitTestBehavior(HitTestMode.Transparent)
          Scroll(){
            TextToolbar()
          }
          .scrollable(ScrollDirection.Horizontal)
          Blank()
            .hitTestBehavior(HitTestMode.Transparent)
        }
        .width('100%')
        .align(Alignment.Center)
        .position({ y: paint.ribbonBottom + 8 })
        .hitTestBehavior(HitTestMode.Transparent)
      }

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

      // 图像属性对话框（文件 → 图像属性 / Ctrl+E）
      if (paint.imagePropsOpen) {
        ImagePropsDialog()
      }

      // 编辑颜色对话框（颜色组 → 编辑颜色）
      if (paint.editColorsOpen) {
        EditColorsDialog()
      }

      // 退出保存提示（文件 → 退出 / 标题栏关闭，有未保存修改时）
      if (paint.exitPromptOpen) {
        SaveChangesDialog()
      }

      // 图片解码遮罩：打开/导入/保存/分享期间拦截全部交互
      if (paint.busy) {
        Column({ space: 12 }) {
          LoadingProgress()
            .width(36)
            .height(36)
            .color(ACCENT)
          Text(paint.busyText)
            .fontSize(13)
            .fontColor($r('app.color.paint_text_main'))
        }
        .width('100%')
        .height('100%')
        .justifyContent(FlexAlign.Center)
        .backgroundColor($r('app.color.paint_busy_scrim'))
        .hitTestBehavior(HitTestMode.Block)
      }
    }
    .width('100%')
    .height('100%')
    .backgroundColor(this.MainOnFocused ? $r('app.color.Transparent') : $r('app.color.window_background'))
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
        } else if (t === 'o') {
          openImageDocument(getContext(this) as common.UIAbilityContext, this.getUIContext());
        } else if (t === 's') {
          saveImage(getContext(this) as common.UIAbilityContext, this.getUIContext(), shiftDown);
        } else if (t === 'e') {
          paint.imagePropsOpen = true;
        } else if (t === 'a') {
          // Ctrl+A：全选（与原版一致）
          selectAllPixels();
        }
        return;
      }
      // 正式快捷键（与菜单一致）：Ctrl+Z 撤销 / Ctrl+Y·Ctrl+Shift+Z 重做 / Ctrl+N 新建 / F11(2094) 全屏切换 / Esc(66) 退全屏
      // keyCode 判断（keyText 形式不稳定）；字母键 keyText 已 toLowerCase
      if (e.keyCode === 66 && paint.exitPromptOpen) {
        paint.exitPromptOpen = false;
      } else if (e.keyCode === 66 && paint.editColorsOpen) {
        paint.editColorsOpen = false;
      } else if (e.keyCode === 66 && paint.imagePropsOpen) {
        // Esc：先关图像属性对话框
        paint.imagePropsOpen = false;
      } else if (e.keyCode === 2094) {
        paint.fullscreen = !paint.fullscreen;
      } else if (e.keyCode === 66 && paint.fullscreen) {
        paint.fullscreen = false;
      } else if (e.keyCode === 66 && paint.textEditing) {
        // Esc：提交编辑中的文字（原版行为）
        commitEditingText();
      } else if (e.keyCode === 66 && SelectionFloat.active) {
        // Esc：放弃正在拖动的浮动选区（像素未提交）
        SelectionFloat.cancel();
        Preview.clear();
      } else if (e.keyCode === 66 && paint.selectionActive) {
        // Esc：取消选区
        paint.clearSelection();
      }
    })
  }
}
