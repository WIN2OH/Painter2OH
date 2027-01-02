/**
 * 「重设大小和倾斜」对话框（图像组 → 重设大小；对齐原版 Paint）：
 * 几何严格对齐 UI_Dump\重设大小和倾斜.txt/.png（内容区 270 宽）：
 * - 分组标题「重设大小」/「倾斜」各 19 高；
 * - 单选「百分比」「像素」**并排**（各 120×32，圆点 20×20，文字距圆点 8）；
 * - 尺寸两列各 115 宽：标签 19 高 + 文本框 33 高（列间距 40）；
 * - 两列之间 28×28 锁定按钮（选中=强调色填充 + 白色链环），对应原版 MaintainAspectRatioButton；
 * - 倾斜两列各 131 宽（列间距 8），输入框内容带 ° 后缀；
 * - 底栏 确定 / 取消。
 * 计算与像素变换在 engine/image/ImageTransforms（视图只做输入与转发）。
 */
import { paint } from '../model/PaintModel';
import { ImageTransforms } from '../engine/image/ImageTransforms';
import { TEXT_MAIN } from './Common';
import { DialogFrame } from './widgets/DialogFrame';
import { PaintButton } from './widgets/PaintButton';
import { PaintTextBox } from './widgets/TextBox';
import { RadioDot } from './widgets/RadioDot';

/** 原版 dump 几何（vp，内容区宽 270） */
const COL_W_SIZE: number = 115;   // 尺寸两列宽
const COL_W_SKEW: number = 131;   // 倾斜两列宽
const LABEL_H: number = 19;       // 标签行高
const BOX_H: number = 33;         // 文本框高
const RADIO_W: number = 120;      // 单选宽
const RADIO_H: number = 32;       // 单选高
const LOCK_SIZE: number = 28;     // 锁定按钮边长

/**
 * 单选项（V2 子组件，@Param 驱动刷新）。
 * 不用带参 @Builder：V2 里带参 Builder 的参数在状态变化时不会重新求值，
 * 会出现「后缀变了、圆点和输入框没变」的错位（本次实测）。
 */
@ComponentV2
struct ResizeRadio {
  @Param label: string = '';
  @Param checked: boolean = false;
  @Param onTap: () => void = () => {};

  build() {
    Row({ space: 8 }) {
      RadioDot({ checked: this.checked })
      Text(this.label)
        .fontSize($r('app.float.paint_font_body'))
        .fontColor(TEXT_MAIN)
    }
    .width(RADIO_W)
    .height(RADIO_H)
    .onClick(() => this.onTap())
  }
}

/** 普通输入框（尺寸两列；原版只有倾斜列在框内显示 °，尺寸列不带后缀） */
@ComponentV2
struct SizeTextBox {
  @Param value: string = '';
  @Param boxW: number = 115;
  @Param onChange: (v: string) => void = () => {};

  build() {
    PaintTextBox({
      text: this.value,
      boxWidth: this.boxW,
      boxHeight: BOX_H,
      onTextChange: (v: string) => this.onChange(v)
    })
  }
}

/**
 * 倾斜角度输入（对齐原版 NumberBox 行为）：
 * - 父级持有**数值**（degree），本组件只负责显示与输入；
 * - 未编辑：显示 `N°`（唯一带单位的地方）；
 * - 聚焦编辑：显示裸数字，便于直接改；
 * - 失焦：纯数字且在 -89..89 → 提交并显示 `N°`；空 → 红框 + 通知父级禁用「确定」；
 *   其他无效内容 → **静默回退到上一个有效值**。
 * 不用 @Monitor 同步父级字符串：父子双向回写会互相覆盖（实测会把刚输入的内容冲掉）。
 */
@ComponentV2
struct AngleBox {
  /** 当前有效角度（父级持有） */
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

  /** 解析角度：纯数字（可带负号、小数）且在 -89..89 内才算有效；返回 null 表示无效 */
  private parse(raw: string): number | null {
    const t = raw.replace(/°/g, '').trim();
    if (t.length === 0) {
      return null;
    }
    if (!/^-?\d+(\.\d+)?$/.test(t)) {
      return null;
    }
    const v = Number(t);
    if (!Number.isFinite(v) || v < -89 || v > 89) {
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
      // 手动清空：保持空显示 + 红框并禁用「确定」（原版行为）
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
      boxWidth: COL_W_SKEW,
      boxHeight: BOX_H,
      invalid: this.bad,
      onTextChange: (v: string): void => {
        this.draft = v;
        this.cleared = v.trim().length === 0;
        this.bad = this.parse(v) === null;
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
export struct ResizeDialog {
  /** 'percent' | 'px' */
  @State private unit: string = 'percent';
  @State private widthStr: string = '100';
  @State private heightStr: string = '100';
  /** 倾斜角度（数值；显示态由 AngleBox 负责补 °） */
  @State private skewX: number = 0;
  @State private skewY: number = 0;
  @State private keepRatio: boolean = true;
  /** 倾斜输入是否无效（空值红框）：无效时禁用「确定」 */
  @State private skewXBad: boolean = false;
  @State private skewYBad: boolean = false;

  /** 倾斜角度是否可提交（原版：空值/非法内容不允许确定） */
  private angleOk(): boolean {
    return !this.skewXBad && !this.skewYBad;
  }

  aboutToAppear(): void {
    this.fillFromDocument();
  }

  private fillFromDocument(): void {
    if (this.unit === 'percent') {
      this.widthStr = '100';
      this.heightStr = '100';
    } else {
      this.widthStr = `${Math.max(1, Math.round(paint.document.canvasW))}`;
      this.heightStr = `${Math.max(1, Math.round(paint.document.canvasH))}`;
    }
  }

  private switchUnit(unit: string): void {
    if (this.unit === unit) {
      return;
    }
    const w = Number(this.widthStr);
    const h = Number(this.heightStr);
    const canvasW = Math.max(1, paint.document.canvasW);
    const canvasH = Math.max(1, paint.document.canvasH);
    if (unit === 'px') {
      // 百分比 → 像素
      this.widthStr = `${Math.max(1, Math.round(isNaN(w) ? canvasW : canvasW * w / 100))}`;
      this.heightStr = `${Math.max(1, Math.round(isNaN(h) ? canvasH : canvasH * h / 100))}`;
    } else {
      // 像素 → 百分比
      this.widthStr = `${isNaN(w) ? 100 : Math.round(w / canvasW * 100)}`;
      this.heightStr = `${isNaN(h) ? 100 : Math.round(h / canvasH * 100)}`;
    }
    this.unit = unit;
  }

  /** 宽度输入变化：勾选保持纵横比时按原比例联动高度 */
  private onWidthChange(v: string): void {
    this.widthStr = v;
    if (!this.keepRatio) {
      return;
    }
    const w = Number(v);
    if (isNaN(w) || w <= 0) {
      return;
    }
    const ratio = paint.document.canvasH / Math.max(1, paint.document.canvasW);
    if (this.unit === 'percent') {
      this.heightStr = v;
    } else {
      this.heightStr = `${Math.max(1, Math.round(w * ratio))}`;
    }
  }

  /** 高度输入变化：勾选保持纵横比时按原比例联动宽度 */
  private onHeightChange(v: string): void {
    this.heightStr = v;
    if (!this.keepRatio) {
      return;
    }
    const h = Number(v);
    if (isNaN(h) || h <= 0) {
      return;
    }
    const ratio = paint.document.canvasW / Math.max(1, paint.document.canvasH);
    if (this.unit === 'percent') {
      this.widthStr = v;
    } else {
      this.widthStr = `${Math.max(1, Math.round(h * ratio))}`;
    }
  }

  private toast(message: string): void {
    try {
      this.getUIContext().getPromptAction().showToast({ message: message, duration: 2000 });
    } catch (e) {
    }
  }

  private apply(): void {
    const canvasW = Math.max(1, paint.document.canvasW);
    const canvasH = Math.max(1, paint.document.canvasH);
    const w = Number(this.widthStr);
    const h = Number(this.heightStr);
    if (isNaN(w) || isNaN(h) || w <= 0 || h <= 0) {
      this.toast('请输入有效的宽度和高度');
      return;
    }
    const targetW = this.unit === 'percent' ? canvasW * w / 100 : w;
    const targetH = this.unit === 'percent' ? canvasH * h / 100 : h;
    const sx = this.skewX;
    const sy = this.skewY;
    if (targetW > 10000 || targetH > 10000) {
      this.toast('宽度和高度不能超过 10000 像素');
      return;
    }
    if (!ImageTransforms.resizeSkew(targetW, targetH, sx, sy)) {
      this.toast('无法处理图像，请减小尺寸或倾斜角度后重试');
      return;
    }
    paint.resizeOpen = false;
  }

  @Builder
  private dialogContent() {
    // 「重设大小」分组标题（dump：19 高，Normal 字重）
    Text('重设大小')
      .fontSize($r('app.float.paint_font_body'))
      .fontColor(TEXT_MAIN)
      .height(LABEL_H)
      .width('100%')

    // 单选并排（dump：两个 120×32，间距 10，圆点 20、文字 8 间距）
    Row() {
      ResizeRadio({
        label: '百分比',
        checked: this.unit === 'percent',
        onTap: (): void => this.switchUnit('percent')
      })
      ResizeRadio({
        label: '像素',
        checked: this.unit === 'px',
        onTap: (): void => this.switchUnit('px')
      })
    }
    .width('100%')
    .margin({ top: 16 })

    // 尺寸两列 + 中间锁定按钮（dump：标签 19 + 框 33，列宽 115，按钮 28×28）
    Row() {
      Column() {
        Text('水平').fontSize($r('app.float.paint_font_body')).fontColor(TEXT_MAIN)
          .height(LABEL_H).width('100%')
        SizeTextBox({
          value: this.widthStr,
          boxW: COL_W_SIZE,
          onChange: (v: string): void => this.onWidthChange(v)
        })
      }
      .width(COL_W_SIZE)
      .alignItems(HorizontalAlign.Start)

      // 保持纵横比锁定按钮：置于两列之间（dump：605-599=6 间距，顶部对齐输入框行）
      Column() {
        Column().height(LABEL_H)
        this.lockButton()
      }
      .margin({ left: 6, right: 6 })

      Column() {
        Text('垂直').fontSize($r('app.float.paint_font_body')).fontColor(TEXT_MAIN)
          .height(LABEL_H).width('100%')
        SizeTextBox({
          value: this.heightStr,
          boxW: COL_W_SIZE,
          onChange: (v: string): void => this.onHeightChange(v)
        })
      }
      .width(COL_W_SIZE)
      .alignItems(HorizontalAlign.Start)
    }
    .width('100%')
    .margin({ top: 9 })
    .alignItems(VerticalAlign.Top)

    // 「倾斜」分组标题（dump：与上方文本框底距 16）
    Text('倾斜')
      .fontSize($r('app.float.paint_font_body'))
      .fontColor(TEXT_MAIN)
      .height(LABEL_H)
      .width('100%')
      .margin({ top: 16 })

    // 倾斜两列（dump：131 宽，间距 8，框内带 ° 后缀）
    Row() {
      Column() {
        Text('水平').fontSize($r('app.float.paint_font_body')).fontColor(TEXT_MAIN)
          .height(LABEL_H).width('100%')
        AngleBox({
          degree: this.skewX,
          onCommit: (v: number): void => {
            this.skewX = v;
          },
          onValidChange: (ok: boolean): void => {
            this.skewXBad = !ok;
          }
        })
      }
      .width(COL_W_SKEW)
      .alignItems(HorizontalAlign.Start)

      Column() {
        Text('垂直').fontSize($r('app.float.paint_font_body')).fontColor(TEXT_MAIN)
          .height(LABEL_H).width('100%')
        AngleBox({
          degree: this.skewY,
          onCommit: (v: number): void => {
            this.skewY = v;
          },
          onValidChange: (ok: boolean): void => {
            this.skewYBad = !ok;
          }
        })
      }
      .width(COL_W_SKEW)
      .margin({ left: 8 })
      .alignItems(HorizontalAlign.Start)
    }
    .width('100%')
    .margin({ top: 17 })
    .alignItems(VerticalAlign.Top)
  }

  /**
   * 保持纵横比按钮（原版 ToggleButton）：选中 = 强调色填充 + 白色链环，
   * 未选中 = 白底 + 描边 + 正文色链环。
   */
  @Builder
  private lockButton() {
    Stack() {
      // 链环图标：PaintIcons.ttf U+E71B 提取的 SVG（12×12，dump：PaintFontIcon 613,300 12x12）；
      // 选中态（强调色底）用反色着色，未选中用正文色
      Image($r('app.media.paint_aspect_ratio'))
        .width(12)
        .height(12)
        .fillColor(this.keepRatio ? $r('sys.color.comp_common_contrary') : TEXT_MAIN)
        .draggable(false)
    }
    .width(LOCK_SIZE)
    .height(LOCK_SIZE)
    .borderRadius($r('app.float.paint_radius_control'))
    .backgroundColor(this.keepRatio ? $r('app.color.fluent_accent_fill_default') : $r('app.color.fluent_control_fill_default'))
    .border({
      width: this.keepRatio ? 0 : 1,
      color: $r('app.color.fluent_control_stroke_default')
    })
    .hoverEffect(HoverEffect.None)
    .onClick(() => {
      this.keepRatio = !this.keepRatio;
      if (this.keepRatio) {
        this.onWidthChange(this.widthStr);
      }
    })
  }

  @Builder
  private dialogFooter() {
    PaintButton({
      label: '确定',
      primary: true,
      weight: 1,
      disabled: !this.angleOk(),
      onTap: () => this.apply()
    })
    PaintButton({ label: '取消', weight: 1, onTap: () => { paint.resizeOpen = false; } })
  }

  build() {
    DialogFrame({
      title: '重设大小和倾斜',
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
