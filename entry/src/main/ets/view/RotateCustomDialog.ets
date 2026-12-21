/**
 * 「旋转自定义」对话框（图像组 → 旋转 → 旋转自定义）：
 * 几何对齐 UI_Dump\旋转自定义对话框.txt/.png —— 卡片 320、标题「旋转自定义」20 号、
 * 内容 = 270×33 数字框（显示 `N°`，聚焦编辑裸数字，右侧 ✕ 清空按钮；空值红框且「确定」禁用）、
 * 底栏 确定（强调色主按钮）/ 取消 等宽。
 * 角度语义：**顺时针为正**（与「向右旋转 90°」= +90 一致）；像素变换在
 * engine/image/ImageTransforms.rotateCustom（90 的整数倍走精确路径，其余走 PixelRotate 最近邻反解）。
 */
import { paint } from '../model/PaintModel';
import { ImageTransforms } from '../engine/image/ImageTransforms';
import { DialogFrame } from './widgets/DialogFrame';
import { PaintButton } from './widgets/PaintButton';
import { PaintTextBox } from './widgets/TextBox';

/** 输入框高（dump：NumberBox 270×33） */
const BOX_H: number = 33;

/**
 * 角度输入框（对齐原版 NumberBox 行为）：
 * - 父级持有**数值**（degree），本组件只负责显示与输入；
 * - 未编辑：显示 `N°`；聚焦编辑：显示裸数字，便于直接改；失焦：合法则提交并回到 `N°`；
 * - 空 → 红框 + 通知父级禁用「确定」；其他非法内容 → 静默回退到上一个有效值。
 * 不用 @Monitor 同步父级字符串：父子双向回写会互相覆盖（同 ResizeDialog.AngleBox 实测结论）。
 */
@ComponentV2
struct RotateAngleBox {
  /** 当前有效角度（父级持有；顺时针为正） */
  @Param degree: number = 0;
  /** 提交有效角度 */
  @Param onCommit: (v: number) => void = (_v: number) => {};
  /** 有效性变化（false = 用户清空/非法，父级据此禁用「确定」） */
  @Param onValidChange: (valid: boolean) => void = (_ok: boolean) => {};
  @Local private editing: boolean = false;
  /** 编辑中的草稿文本 */
  @Local private draft: string = '0';
  /** 草稿是否非法（驱动红框） */
  @Local private bad: boolean = false;
  /** 用户手动清空并失焦：保持空显示 + 红框（原版：空值不可确定） */
  @Local private cleared: boolean = false;

  /** 展示文本：清空态显示空；编辑中显示草稿；其余显示 `N°` */
  private shown(): string {
    if (this.cleared) {
      return '';
    }
    return this.editing ? this.draft : `${this.degree}°`;
  }

  /** 解析角度：纯数字（可带负号、小数）才算有效；返回 null 表示无效 */
  private parse(raw: string): number | null {
    const t = raw.replace(/°/g, '').trim();
    if (t.length === 0) {
      return null;
    }
    if (!/^-?\d+(\.\d+)?$/.test(t)) {
      return null;
    }
    const v = Number(t);
    if (!Number.isFinite(v)) {
      return null;
    }
    return v;
  }

  /** 失焦：有效则提交；空保留红框；其他非法回退到当前有效值 */
  private commitOnBlur(): void {
    const v = this.parse(this.draft);
    this.editing = false;
    if (v !== null) {
      this.cleared = false;
      this.bad = false;
      this.onValidChange(true);
      this.onCommit(v);
      return;
    }
    if (this.draft.trim().length === 0) {
      this.cleared = true;
      this.bad = true;
      this.onValidChange(false);
      return;
    }
    // 其他无效内容：静默回退到上一个有效值（draft 丢弃，显示态自动回到 N°）
    this.cleared = false;
    this.bad = false;
    this.onValidChange(true);
  }

  build() {
    PaintTextBox({
      text: this.shown(),
      boxWidth: '100%',
      boxHeight: BOX_H,
      invalid: this.bad,
      clearable: true,
      onClear: (): void => {
        // 原版 DeleteButton：清空输入 → 空值红框，「确定」不可用
        this.draft = '';
        this.cleared = true;
        this.editing = true;
        this.bad = true;
        this.onValidChange(false);
      },
      onTextChange: (v: string): void => {
        this.draft = v;
        this.cleared = v.trim().length === 0;
        const val = this.parse(v);
        // 有效值即时回传父级：编辑中直接点「确定」时按钮先于失焦触发，不能等失焦才提交（实测踩坑）
        if (val !== null) {
          this.onCommit(val);
        }
        this.bad = val === null;
        this.onValidChange(!this.bad);
      },
      onFocusChange: (focused: boolean): void => {
        if (focused) {
          this.draft = this.cleared ? '' : `${this.degree}`;
          this.bad = false;
          this.editing = true;
        } else {
          this.commitOnBlur();
        }
      }
    })
  }
}

@Component
export struct RotateCustomDialog {
  /** 当前有效角度（顺时针为正） */
  @State private angle: number = 0;
  /** 输入是否有效（空值 → 禁用「确定」） */
  @State private ok: boolean = true;

  private toast(message: string): void {
    try {
      this.getUIContext().getPromptAction().showToast({ message: message, duration: 2000 });
    } catch (e) {
    }
  }

  private apply(): void {
    if (!this.ok) {
      return;
    }
    if (!ImageTransforms.rotateCustom(this.angle)) {
      this.toast('无法按该角度旋转，请调整角度后重试');
      return;
    }
    paint.rotateCustomOpen = false;
  }

  @Builder
  private dialogContent() {
    RotateAngleBox({
      degree: this.angle,
      onCommit: (v: number): void => {
        this.angle = v;
      },
      onValidChange: (valid: boolean): void => {
        this.ok = valid;
      }
    })
  }

  @Builder
  private dialogFooter() {
    PaintButton({
      label: '确定',
      primary: true,
      weight: 1,
      disabled: !this.ok,
      onTap: (): void => this.apply()
    })
    PaintButton({
      label: '取消',
      weight: 1,
      onTap: (): void => {
        paint.rotateCustomOpen = false;
      }
    })
  }

  build() {
    DialogFrame({
      title: '旋转自定义',
      // 原版卡片：内容区 270 + 左右各 25 内边距
      cardWidth: 320,
      contentBuilder: (): void => {
        this.dialogContent()
      },
      footerBuilder: (): void => {
        this.dialogFooter()
      }
    })
  }
}
