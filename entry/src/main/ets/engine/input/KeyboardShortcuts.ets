/**
 * 全局快捷键分发（从 Index 根节点 onKeyEvent 抽出；视图只转发，逻辑在此）。
 *
 * 键值判断一律用 @kit.InputKit 的 KeyCode 枚举（KeyEvent.keyText 是枚举成员名
 * 如 'KEYCODE_F11'，不是显示字符，不可用于判断——Ctrl+字母旧实现按 keyText 比较，物理键盘从不触发，已废弃）。
 * 2026-12-12 实测（模拟器物理键盘与 uinput 注入一致）：F11=2100、Esc=2070、Z=2042、A=2017；
 * 物理键盘 Ctrl 组合 getModifierKeyState 可用（uinput 无法注入修饰键）。
 */
import { KeyCode } from '@kit.InputKit';
import { common } from '@kit.AbilityKit';
import { UIContext } from '@kit.ArkUI';
import { paint } from '../../model/PaintModel';
import { commitEditingText } from '../tools/TextTool';
import { SelectionFloat } from '../selection/SelectionFloat';
import { deselect, selectAllPixels, stepEditHistory } from '../selection/SelectionCommands';
import { SelectionClipboard } from '../selection/SelectionClipboard';
import { Preview } from '../render/Preview';
import { requestNewDocument, requestOpenDocument } from '../image/ImageDocument';
import { saveImage } from '../export/ImageSaver';
import { KeyMap } from './KeyMap';
import { AppWindow } from '../window/AppWindow';
import { MainCanvas } from '../render/MainCanvas';
import { LayerActions } from '../layers/LayerActions';
import { layers } from '../layers/LayerState';

export class KeyboardShortcuts {
  /** Index.onKeyEvent 入口（context/ui 由视图转发，只处理按下事件） */
  static handle(e: KeyEvent, context: common.UIAbilityContext, ui: UIContext): void {
    if (e.type !== KeyType.Down) {
      return;
    }
    if (paint.settingsOpen) {
      if (e.keyCode === KeyCode.KEYCODE_ESCAPE) {
        if (paint.savePromptOpen) { KeyboardShortcuts.handleEsc(); }
        else { paint.settingsOpen = false; }
      }
      return;
    }
    // KeyEvent 无 ctrlKey 属性：修饰键状态用 getModifierKeyState（API 12+，可选方法需判空）
    const ctrlDown = e.getModifierKeyState ? e.getModifierKeyState(['Ctrl']) : false;
    const shiftDown = e.getModifierKeyState ? e.getModifierKeyState(['Shift']) : false;
    // 快捷键不生效时看这行日志：确认到达的键码与预期（debug 级默认不输出）
    console.debug(`[Shortcut] ${KeyMap.nameOf(e.keyCode)}(${e.keyCode}) ctrl=${ctrlDown} shift=${shiftDown}`);
    if (ctrlDown) {
      KeyboardShortcuts.handleCtrl(e, shiftDown, context, ui);
      return;
    }
    KeyboardShortcuts.handlePlain(e);
  }

  /** Ctrl 组合（与命令栏菜单一致）：Z 撤销 / Shift+Z·Y 重做 / N 新建 / O 打开 / S 保存(Shift=另存为) / E 图像属性 / A 全选 / R 标尺 / G 网格线 */
  private static handleCtrl(e: KeyEvent, shiftDown: boolean, context: common.UIAbilityContext, ui: UIContext): void {
    switch (e.keyCode) {
      case KeyCode.KEYCODE_Z:
        stepEditHistory(shiftDown);
        break;
      case KeyCode.KEYCODE_Y:
        stepEditHistory(true);
        break;
      case KeyCode.KEYCODE_N:
        // Ctrl+Shift+N = 新建图层（原版），Ctrl+N = 新建文档
        if (shiftDown) {
          LayerActions.add();
        } else {
          requestNewDocument(context);
        }
        break;
      case KeyCode.KEYCODE_H:
        // Ctrl+H：隐藏/显示当前图层
        if (shiftDown) {
          layers.open = !layers.open;
        } else {
          LayerActions.toggle(layers.activeId);
        }
        break;
      case KeyCode.KEYCODE_PAGE_UP:
        // Ctrl+Shift+Page Up：当前层上移一位
        LayerActions.move(layers.activeId, layers.activeIndex + 1);
        break;
      case KeyCode.KEYCODE_PAGE_DOWN:
        LayerActions.move(layers.activeId, layers.activeIndex - 1);
        break;
      case KeyCode.KEYCODE_FORWARD_DEL:
        if (shiftDown) {
          LayerActions.remove(layers.activeId);
        }
        break;
      case KeyCode.KEYCODE_O:
        requestOpenDocument(context, ui);
        break;
      case KeyCode.KEYCODE_S:
        saveImage(context, ui, shiftDown).catch(() => {
          // 保存失败已在内部 toast；此处仅消费 Promise 抑制未处理拒绝
        });
        break;
      case KeyCode.KEYCODE_X:
        SelectionClipboard.cut();
        break;
      case KeyCode.KEYCODE_C:
        SelectionClipboard.copy();
        break;
      case KeyCode.KEYCODE_V:
        SelectionClipboard.paste();
        break;
      case KeyCode.KEYCODE_E:
        paint.imagePropsOpen = true;
        break;
      case KeyCode.KEYCODE_A:
        // Ctrl+A：全选（与原版一致）
        selectAllPixels();
        break;
      case KeyCode.KEYCODE_R:
        // Ctrl+R：标尺开关（查看菜单）
        paint.viewport.showRuler = !paint.viewport.showRuler;
        break;
      case KeyCode.KEYCODE_G:
        // Ctrl+G：网格线开关（查看菜单；网格画在投屏层，切换后重投）
        paint.viewport.showGrid = !paint.viewport.showGrid;
        MainCanvas.refresh();
        break;
      default:
        break;
    }
  }

  /** 无修饰键（与 handleCtrl 对称的 keyCode 分发；新快捷键=加一个 case） */
  private static handlePlain(e: KeyEvent): void {
    switch (e.keyCode) {
      case KeyCode.KEYCODE_F11:
        AppWindow.toggleFullscreen();
        break;
      case KeyCode.KEYCODE_ESCAPE:
        KeyboardShortcuts.handleEsc();
        break;
      default:
        break;
    }
  }

  /**
   * Esc 语义：按优先级取首个命中规则，一行一规则（条件 → 动作 → 止），顺序即优先级。
   * 对话框（保存提示 > 编辑颜色 > 图像属性）> 全屏 > 文字编辑（提交，原版行为）> 浮动选区（放弃未提交像素）> 选区（取消）
   */
  private static handleEsc(): void {
    if (paint.savePromptOpen) { paint.savePromptOpen = false; paint.savePromptAction = 'exit'; return; }
    if (paint.editColorsOpen) { paint.editColorsOpen = false; return; }
    if (paint.imagePropsOpen) { paint.imagePropsOpen = false; return; }
    if (paint.resizeOpen) { paint.resizeOpen = false; return; }
    if (paint.rotateCustomOpen) { paint.rotateCustomOpen = false; return; }
    if (paint.ribbonFloating) { paint.ribbonFloating = false; return; }
    if (paint.viewport.fullscreen) { AppWindow.setFullscreen(false); return; }
    if (paint.textDrafting) { paint.textDrafting = false; return; }
    if (paint.textEditing) { commitEditingText(); return; }
    if (SelectionFloat.active) { SelectionFloat.cancelTransform(); Preview.render(); return; }
    if (paint.selection.active) { deselect(); return; }
  }
}
