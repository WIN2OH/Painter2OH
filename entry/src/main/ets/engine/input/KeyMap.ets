/**
 * 键码 ↔ 按键名映射表（依据 SDK 文档 @ohos.multimodalInput.keyCode，API 26；
 * KeyCode 枚举由 @kit.InputKit 导出，键码值全部引用枚举成员，零手写数字）。
 *
 * 关键事实（2026-12-12 模拟器实测，物理键盘与 uinput 注入一致）：
 * - ArkUI KeyEvent.keyCode 即 KeyCode 枚举值：Esc=2070、F11=2100、F5=2094、A=2017、Z=2042、左Ctrl=2072；
 * - KeyEvent.keyText 是枚举成员名（'KEYCODE_ESCAPE'/'KEYCODE_F11'），不是显示字符，不能用来判断按键；
 * - 历史教训：曾把 66/2094 当作 Esc/F11 写进判断（uinput 注入任意数字都会原样到达 keyCode，
 *   注入 66"能触发"只是伪验证），物理键盘永远不触发——判断按键一律用 keyCode + 枚举。
 *
 * 用法：
 * - 判断按键：e.keyCode === KeyCode.KEYCODE_ESCAPE（直接用枚举）
 * - 键码 → 名（日志/显示）：KeyMap.nameOf(e.keyCode) → 'Esc'
 * - 名 → 键码（如拼 uinput 测试命令）：KeyMap.codeOf('Esc') → 2070
 */
import { KeyCode } from '@kit.InputKit';

/** 表项：键码 + 按键名 */
class KeyEntry {
  code: number;
  name: string;

  constructor(code: number, name: string) {
    this.code = code;
    this.name = name;
  }
}

/** 标准键盘常用键（分组排列；未收录的媒体/游戏柄/日韩键见 SDK 枚举原文） */
const ENTRIES: KeyEntry[] = [
  // —— 修饰键 ——
  new KeyEntry(KeyCode.KEYCODE_FN, 'Fn'),
  new KeyEntry(KeyCode.KEYCODE_FUNCTION, 'Function'),
  new KeyEntry(KeyCode.KEYCODE_CTRL_LEFT, 'Ctrl'),
  new KeyEntry(KeyCode.KEYCODE_CTRL_RIGHT, 'Ctrl'),
  new KeyEntry(KeyCode.KEYCODE_SHIFT_LEFT, 'Shift'),
  new KeyEntry(KeyCode.KEYCODE_SHIFT_RIGHT, 'Shift'),
  new KeyEntry(KeyCode.KEYCODE_ALT_LEFT, 'Alt'),
  new KeyEntry(KeyCode.KEYCODE_ALT_RIGHT, 'Alt'),
  new KeyEntry(KeyCode.KEYCODE_META_LEFT, 'Meta'),
  new KeyEntry(KeyCode.KEYCODE_META_RIGHT, 'Meta'),
  new KeyEntry(KeyCode.KEYCODE_CAPS_LOCK, 'CapsLock'),
  new KeyEntry(KeyCode.KEYCODE_NUM_LOCK, 'NumLock'),
  new KeyEntry(KeyCode.KEYCODE_SCROLL_LOCK, 'ScrollLock'),
  // —— 字母 A-Z ——
  new KeyEntry(KeyCode.KEYCODE_A, 'A'),
  new KeyEntry(KeyCode.KEYCODE_B, 'B'),
  new KeyEntry(KeyCode.KEYCODE_C, 'C'),
  new KeyEntry(KeyCode.KEYCODE_D, 'D'),
  new KeyEntry(KeyCode.KEYCODE_E, 'E'),
  new KeyEntry(KeyCode.KEYCODE_F, 'F'),
  new KeyEntry(KeyCode.KEYCODE_G, 'G'),
  new KeyEntry(KeyCode.KEYCODE_H, 'H'),
  new KeyEntry(KeyCode.KEYCODE_I, 'I'),
  new KeyEntry(KeyCode.KEYCODE_J, 'J'),
  new KeyEntry(KeyCode.KEYCODE_K, 'K'),
  new KeyEntry(KeyCode.KEYCODE_L, 'L'),
  new KeyEntry(KeyCode.KEYCODE_M, 'M'),
  new KeyEntry(KeyCode.KEYCODE_N, 'N'),
  new KeyEntry(KeyCode.KEYCODE_O, 'O'),
  new KeyEntry(KeyCode.KEYCODE_P, 'P'),
  new KeyEntry(KeyCode.KEYCODE_Q, 'Q'),
  new KeyEntry(KeyCode.KEYCODE_R, 'R'),
  new KeyEntry(KeyCode.KEYCODE_S, 'S'),
  new KeyEntry(KeyCode.KEYCODE_T, 'T'),
  new KeyEntry(KeyCode.KEYCODE_U, 'U'),
  new KeyEntry(KeyCode.KEYCODE_V, 'V'),
  new KeyEntry(KeyCode.KEYCODE_W, 'W'),
  new KeyEntry(KeyCode.KEYCODE_X, 'X'),
  new KeyEntry(KeyCode.KEYCODE_Y, 'Y'),
  new KeyEntry(KeyCode.KEYCODE_Z, 'Z'),
  // —— 数字 0-9 ——
  new KeyEntry(KeyCode.KEYCODE_0, '0'),
  new KeyEntry(KeyCode.KEYCODE_1, '1'),
  new KeyEntry(KeyCode.KEYCODE_2, '2'),
  new KeyEntry(KeyCode.KEYCODE_3, '3'),
  new KeyEntry(KeyCode.KEYCODE_4, '4'),
  new KeyEntry(KeyCode.KEYCODE_5, '5'),
  new KeyEntry(KeyCode.KEYCODE_6, '6'),
  new KeyEntry(KeyCode.KEYCODE_7, '7'),
  new KeyEntry(KeyCode.KEYCODE_8, '8'),
  new KeyEntry(KeyCode.KEYCODE_9, '9'),
  // —— 功能键 F1-F12 ——
  new KeyEntry(KeyCode.KEYCODE_F1, 'F1'),
  new KeyEntry(KeyCode.KEYCODE_F2, 'F2'),
  new KeyEntry(KeyCode.KEYCODE_F3, 'F3'),
  new KeyEntry(KeyCode.KEYCODE_F4, 'F4'),
  new KeyEntry(KeyCode.KEYCODE_F5, 'F5'),
  new KeyEntry(KeyCode.KEYCODE_F6, 'F6'),
  new KeyEntry(KeyCode.KEYCODE_F7, 'F7'),
  new KeyEntry(KeyCode.KEYCODE_F8, 'F8'),
  new KeyEntry(KeyCode.KEYCODE_F9, 'F9'),
  new KeyEntry(KeyCode.KEYCODE_F10, 'F10'),
  new KeyEntry(KeyCode.KEYCODE_F11, 'F11'),
  new KeyEntry(KeyCode.KEYCODE_F12, 'F12'),
  // —— 编辑与导航 ——
  new KeyEntry(KeyCode.KEYCODE_ESCAPE, 'Esc'),
  new KeyEntry(KeyCode.KEYCODE_TAB, 'Tab'),
  new KeyEntry(KeyCode.KEYCODE_SPACE, 'Space'),
  new KeyEntry(KeyCode.KEYCODE_ENTER, 'Enter'),
  new KeyEntry(KeyCode.KEYCODE_DEL, 'Backspace'),
  new KeyEntry(KeyCode.KEYCODE_FORWARD_DEL, 'Delete'),
  new KeyEntry(KeyCode.KEYCODE_INSERT, 'Insert'),
  new KeyEntry(KeyCode.KEYCODE_MOVE_HOME, 'Home'),
  new KeyEntry(KeyCode.KEYCODE_MOVE_END, 'End'),
  new KeyEntry(KeyCode.KEYCODE_PAGE_UP, 'PageUp'),
  new KeyEntry(KeyCode.KEYCODE_PAGE_DOWN, 'PageDown'),
  new KeyEntry(KeyCode.KEYCODE_DPAD_UP, 'Up'),
  new KeyEntry(KeyCode.KEYCODE_DPAD_DOWN, 'Down'),
  new KeyEntry(KeyCode.KEYCODE_DPAD_LEFT, 'Left'),
  new KeyEntry(KeyCode.KEYCODE_DPAD_RIGHT, 'Right'),
  new KeyEntry(KeyCode.KEYCODE_DPAD_CENTER, 'OK'),
  // —— 标点符号 ——
  new KeyEntry(KeyCode.KEYCODE_GRAVE, '`'),
  new KeyEntry(KeyCode.KEYCODE_MINUS, '-'),
  new KeyEntry(KeyCode.KEYCODE_EQUALS, '='),
  new KeyEntry(KeyCode.KEYCODE_LEFT_BRACKET, '['),
  new KeyEntry(KeyCode.KEYCODE_RIGHT_BRACKET, ']'),
  new KeyEntry(KeyCode.KEYCODE_BACKSLASH, '\\'),
  new KeyEntry(KeyCode.KEYCODE_SEMICOLON, ';'),
  new KeyEntry(KeyCode.KEYCODE_APOSTROPHE, "'"),
  new KeyEntry(KeyCode.KEYCODE_COMMA, ','),
  new KeyEntry(KeyCode.KEYCODE_PERIOD, '.'),
  new KeyEntry(KeyCode.KEYCODE_SLASH, '/'),
  new KeyEntry(KeyCode.KEYCODE_AT, '@'),
  new KeyEntry(KeyCode.KEYCODE_PLUS, '+'),
  new KeyEntry(KeyCode.KEYCODE_STAR, '*'),
  new KeyEntry(KeyCode.KEYCODE_POUND, '#'),
  // —— 小键盘 ——
  new KeyEntry(KeyCode.KEYCODE_NUMPAD_0, 'Num0'),
  new KeyEntry(KeyCode.KEYCODE_NUMPAD_1, 'Num1'),
  new KeyEntry(KeyCode.KEYCODE_NUMPAD_2, 'Num2'),
  new KeyEntry(KeyCode.KEYCODE_NUMPAD_3, 'Num3'),
  new KeyEntry(KeyCode.KEYCODE_NUMPAD_4, 'Num4'),
  new KeyEntry(KeyCode.KEYCODE_NUMPAD_5, 'Num5'),
  new KeyEntry(KeyCode.KEYCODE_NUMPAD_6, 'Num6'),
  new KeyEntry(KeyCode.KEYCODE_NUMPAD_7, 'Num7'),
  new KeyEntry(KeyCode.KEYCODE_NUMPAD_8, 'Num8'),
  new KeyEntry(KeyCode.KEYCODE_NUMPAD_9, 'Num9'),
  new KeyEntry(KeyCode.KEYCODE_NUMPAD_DIVIDE, 'Num/'),
  new KeyEntry(KeyCode.KEYCODE_NUMPAD_MULTIPLY, 'Num*'),
  new KeyEntry(KeyCode.KEYCODE_NUMPAD_SUBTRACT, 'Num-'),
  new KeyEntry(KeyCode.KEYCODE_NUMPAD_ADD, 'Num+'),
  new KeyEntry(KeyCode.KEYCODE_NUMPAD_DOT, 'Num.'),
  new KeyEntry(KeyCode.KEYCODE_NUMPAD_COMMA, 'Num,'),
  new KeyEntry(KeyCode.KEYCODE_NUMPAD_ENTER, 'NumEnter'),
  new KeyEntry(KeyCode.KEYCODE_NUMPAD_EQUALS, 'Num='),
  new KeyEntry(KeyCode.KEYCODE_NUMPAD_LEFT_PAREN, 'Num('),
  new KeyEntry(KeyCode.KEYCODE_NUMPAD_RIGHT_PAREN, 'Num)'),
  // —— 其他 ——
  new KeyEntry(KeyCode.KEYCODE_SYSRQ, 'PrtSc'),
  new KeyEntry(KeyCode.KEYCODE_BREAK, 'Pause'),
  new KeyEntry(KeyCode.KEYCODE_MENU, 'Menu')
];

function buildCodeToName(): Map<number, string> {
  const m: Map<number, string> = new Map<number, string>();
  for (const entry of ENTRIES) {
    m.set(entry.code, entry.name);
  }
  return m;
}

function buildNameToCode(): Map<string, number> {
  const m: Map<string, number> = new Map<string, number>();
  for (const entry of ENTRIES) {
    const key = entry.name.toLowerCase();
    if (!m.has(key)) {
      // 左右修饰键同名（Ctrl/Shift/Alt/Meta）：保留先定义的左侧键
      m.set(key, entry.code);
    }
  }
  return m;
}

const CODE_TO_NAME: Map<number, string> = buildCodeToName();
const NAME_TO_CODE: Map<string, number> = buildNameToCode();

/** 键码 ↔ 按键名双向查询 */
export class KeyMap {
  /** 键码 → 按键名；未收录返回 'Key<键码>' */
  static nameOf(code: number): string {
    const n = CODE_TO_NAME.get(code);
    return n !== undefined ? n : `Key${code}`;
  }

  /** 按键名 → 键码（不区分大小写；未收录返回 -1） */
  static codeOf(name: string): number {
    const c = NAME_TO_CODE.get(name.toLowerCase());
    return c !== undefined ? c : -1;
  }
}
