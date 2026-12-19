/**
 * 「重设大小和倾斜」对话框（图像组 → 重设大小；对齐原版 Paint）：
 * - 重设大小：百分比 / 像素 两种单位输入水平(宽)/垂直(高)，可勾选保持纵横比；
 * - 倾斜：水平/垂直角度（度）；
 * - 底栏 确定 / 取消。
 * 计算与像素变换在 engine/image/ImageTransforms（视图只做输入与转发）。
 */
import { paint } from '../model/PaintModel';
import { ImageTransforms } from '../engine/image/ImageTransforms';
import { TEXT_MAIN } from './Common';
import { DialogFrame } from './widgets/DialogFrame';
import { PaintButton } from './widgets/PaintButton';
import { PaintTextBox } from './widgets/TextBox';
import { PaintCheckbox } from './widgets/Checkbox';
import { RadioOption } from './widgets/RadioDot';

@Component
export struct ResizeDialog {
  /** 'percent' | 'px' */
  @State private unit: string = 'percent';
  @State private widthStr: string = '100';
  @State private heightStr: string = '100';
  @State private skewXStr: string = '0';
  @State private skewYStr: string = '0';
  @State private keepRatio: boolean = true;

  aboutToAppear(): void {
    this.fillFromDocument();
  }

  private fillFromDocument(): void {
    if (this.unit === 'percent') {
      this.widthStr = '100';
      this.heightStr = '100';
    } else {
      this.widthStr = `${Math.max(1, Math.round(paint.canvasW))}`;
      this.heightStr = `${Math.max(1, Math.round(paint.canvasH))}`;
    }
  }

  private switchUnit(unit: string): void {
    if (this.unit === unit) {
      return;
    }
    const w = Number(this.widthStr);
    const h = Number(this.heightStr);
    const canvasW = Math.max(1, paint.canvasW);
    const canvasH = Math.max(1, paint.canvasH);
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
    const ratio = paint.canvasH / Math.max(1, paint.canvasW);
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
    const ratio = paint.canvasW / Math.max(1, paint.canvasH);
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
    const canvasW = Math.max(1, paint.canvasW);
    const canvasH = Math.max(1, paint.canvasH);
    const w = Number(this.widthStr);
    const h = Number(this.heightStr);
    if (isNaN(w) || isNaN(h) || w <= 0 || h <= 0) {
      this.toast('请输入有效的宽度和高度');
      return;
    }
    const targetW = this.unit === 'percent' ? canvasW * w / 100 : w;
    const targetH = this.unit === 'percent' ? canvasH * h / 100 : h;
    const sx = Number(this.skewXStr);
    const sy = Number(this.skewYStr);
    if (!Number.isFinite(sx) || !Number.isFinite(sy) || Math.abs(sx) > 89 || Math.abs(sy) > 89) {
      this.toast('倾斜角度应在 -89 到 89 度之间');
      return;
    }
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
    Text('重设大小')
      .fontSize($r('app.float.paint_font_body'))
      .fontWeight(FontWeight.Medium)
      .fontColor(TEXT_MAIN)
      .width('100%')

    Column({ space: 8 }) {
      RadioOption({ label: '百分比', checked: this.unit === 'percent', onTap: () => this.switchUnit('percent') })
      RadioOption({ label: '像素', checked: this.unit === 'px', onTap: () => this.switchUnit('px') })
    }
    .width('100%')
    .margin({ top: 10 })

    Row({ space: 16 }) {
      Column({ space: 4 }) {
        Text('水平:').fontSize($r('app.float.paint_font_body')).fontColor(TEXT_MAIN).width('100%')
        Row({ space: 6 }) {
          Column() {
            PaintTextBox({ text: this.widthStr, boxWidth: '100%', onTextChange: (v: string) => this.onWidthChange(v) })
          }.layoutWeight(1)
          Text(this.unit === 'percent' ? '%' : 'px').fontSize($r('app.float.paint_font_body'))
            .fontColor($r('app.color.paint_text_secondary'))
        }.width('100%')
      }.layoutWeight(1)
      Column({ space: 4 }) {
        Text('垂直:').fontSize($r('app.float.paint_font_body')).fontColor(TEXT_MAIN).width('100%')
        Row({ space: 6 }) {
          Column() {
            PaintTextBox({ text: this.heightStr, boxWidth: '100%', onTextChange: (v: string) => this.onHeightChange(v) })
          }.layoutWeight(1)
          Text(this.unit === 'percent' ? '%' : 'px').fontSize($r('app.float.paint_font_body'))
            .fontColor($r('app.color.paint_text_secondary'))
        }.width('100%')
      }.layoutWeight(1)
    }
    .width('100%')
    .margin({ top: 12 })
    .alignItems(VerticalAlign.Top)

    Row() {
      PaintCheckbox({
        label: '保持纵横比',
        checked: this.keepRatio,
        rowW: 160,
        onToggle: (v: boolean) => {
          this.keepRatio = v;
          if (v) { this.onWidthChange(this.widthStr); }
        }
      })
    }
    .width('100%')
    .margin({ top: 8 })

    Divider().color($r('app.color.paint_divider')).margin({ top: 14, bottom: 14 })

    Text('倾斜 (度)')
      .fontSize($r('app.float.paint_font_body'))
      .fontWeight(FontWeight.Medium)
      .fontColor($r('app.color.paint_text_secondary'))
      .width('100%')

    Row({ space: 16 }) {
      Column({ space: 4 }) {
        Text('水平:').fontSize($r('app.float.paint_font_body')).fontColor(TEXT_MAIN).width('100%')
        PaintTextBox({
          text: this.skewXStr,
          boxWidth: '100%',
          boxHeight: 33,
          onTextChange: (v: string) => {
            this.skewXStr = v;
          }
        })
      }
      .layoutWeight(1)
      .alignItems(HorizontalAlign.Start)
      Column({ space: 4 }) {
        Text('垂直:').fontSize($r('app.float.paint_font_body')).fontColor(TEXT_MAIN).width('100%')
        PaintTextBox({
          text: this.skewYStr,
          boxWidth: '100%',
          boxHeight: 33,
          onTextChange: (v: string) => {
            this.skewYStr = v;
          }
        })
      }
      .layoutWeight(1)
      .alignItems(HorizontalAlign.Start)
    }
    .width('100%')
    .margin({ top: 12 })
    .alignItems(VerticalAlign.Top)
  }

  @Builder
  private dialogFooter() {
    PaintButton({ label: '确定', primary: true, weight: 1, onTap: () => this.apply() })
    PaintButton({ label: '取消', weight: 1, onTap: () => { paint.resizeOpen = false; } })
  }

  build() {
    DialogFrame({
      title: '重设大小和倾斜',
      contentBuilder: (): void => {
        this.dialogContent()
      },
      footerBuilder: (): void => {
        this.dialogFooter()
      }
    })
  }
}
