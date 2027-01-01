/**
 * 画布尺寸持久化（用户要求：保持上次正常退出时的图片尺寸）。
 *
 * 方案：`@ohos.data.preferences` 轻量键值存储（沙箱内 XML，无需权限）：
 * - **保存**：canvasW/canvasH 任一变化（图像属性/画布柄/新建重置/打开图片）即 putSync+flush
 *   ——变化即写，任何退出路径（正常退出/进程被杀/崩溃）都不丢；
 * - **恢复**：EntryAbility.onCreate 读取，把 DEFAULT_CANVAS_W/H 替换为上次的值
 *   （在 UI 创建前完成，PaintState 单例初始化即用恢复值，视图零改动）；
 * - 值域防护：读取值钳制 1..10000（与 applyImageSize 一致），非法/缺省回落默认值。
 * 调用方：ImageDocument（保存）、EntryAbility（恢复）。架构上归 engine/persist/。
 */
import { Context } from '@kit.AbilityKit';
import { preferences } from '@kit.ArkData';
import { DEFAULT_CANVAS_W, DEFAULT_CANVAS_H } from '../../model/CanvasDefaults';

/** preferences 实例名 */
const STORE_NAME: string = 'paint_settings';
const KEY_W: string = 'canvasW';
const KEY_H: string = 'canvasH';

/** 合法尺寸钳制（与 applyImageSize 一致：1..10000） */
function clampSize(v: number): number {
  if (isNaN(v) || v < 1 || v > 10000) {
    return 0;
  }
  return Math.round(v);
}

/** 应用级 Context 注入口（模型/命令层取不到组件 Context 时用；EntryAbility.onCreate 注入） */
export class StoreContext {
  static appContext: Context | null = null;
}

export class CanvasSizeStore {
  private static store: preferences.Preferences | null = null;

  /** 惰性取 preferences 实例（失败返回 null，持久化不可用时静默降级） */
  private static ensure(context: Context): preferences.Preferences | null {
    if (CanvasSizeStore.store !== null) {
      return CanvasSizeStore.store;
    }
    try {
      CanvasSizeStore.store = preferences.getPreferencesSync(context, { name: STORE_NAME });
      return CanvasSizeStore.store;
    } catch (e) {
      return null;
    }
  }

  /** 解析 Context：显式传入优先，否则用注入的应用级 Context */
  private static ctx(context?: Context): Context | null {
    if (context !== undefined && context !== null) {
      return context;
    }
    return StoreContext.appContext;
  }

  /** 保存当前画布尺寸（变化即调用；写失败静默——不影响主流程） */
  static save(context: Context | undefined, w: number, h: number): void {
    const c = CanvasSizeStore.ctx(context);
    if (c === null) {
      return;
    }
    const p = CanvasSizeStore.ensure(c);
    if (p === null) {
      return;
    }
    try {
      p.putSync(KEY_W, clampSize(w));
      p.putSync(KEY_H, clampSize(h));
      p.flush();
    } catch (e) {
    }
  }

  /** 读取上次尺寸；无记录/非法时返回 null（调用方用默认值） */
  static load(context: Context): number[] | null {
    const p = CanvasSizeStore.ensure(context);
    if (p === null) {
      return null;
    }
    try {
      const w = clampSize(p.getSync(KEY_W, 0) as number);
      const h = clampSize(p.getSync(KEY_H, 0) as number);
      if (w <= 0 || h <= 0) {
        return null;
      }
      return [w, h];
    } catch (e) {
      return null;
    }
  }
}

/** 供 EntryAbility 恢复默认尺寸用（避免直接 import 模型常量的重复定义） */
export function defaultCanvasSize(): number[] {
  return [DEFAULT_CANVAS_W, DEFAULT_CANVAS_H];
}
