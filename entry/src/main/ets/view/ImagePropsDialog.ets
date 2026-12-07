/**
 * 图像属性对话框（原版 文件 → 图像属性 / Ctrl+E），几何对齐 UI_Dump\图像属性.png：
 * - 标题「映像属性」20 SemiBold；
 * - 文件属性（上次保存日期/占用空间/分辨率，只读）；
 * - 单位单选：英寸 / 厘米 / 像素（默认像素）；
 * - 图像大小：宽度/高度 NumberBox + 「默认」按钮（恢复 1152×648）；
 * - 底部「确定」（主色）/「取消」等宽按钮。
 * 尺寸换算逻辑在 PaintState.applyImageSize（视图只做输入与转发），DPI 固定取 paint.dpi（默认 120）。
 */
import { paint, DEFAULT_CANVAS_H, DEFAULT_CANVAS_W } from '../model/PaintModel';
import { ACCENT, TEXT_MAIN } from './Common';
import { RadioOption } from './widgets/RadioDot';

@ComponentV2
export struct ImagePropsDialog {
  @Local private widthStr: string = '';
  @Local private heightStr: string = '';
  /** 'px' | 'in' | 'cm' */
  @Local private unit: string = 'px';

  aboutToAppear(): void {
    this.fillFromDocument();
  }

  private activeDpi(): number {
    return paint.dpi > 0 ? paint.dpi : 120;
  }

  private toDisplay(px: number): number {
    const d = this.activeDpi();
    if (this.unit === 'in') {
      return px / d;
    }
    if (this.unit === 'cm') {
      return px / d * 2.54;
    }
    return px;
  }

  private toPixels(v: number): number {
    const d = this.activeDpi();
    if (this.unit === 'in') {
      return v * d;
    }
    if (this.unit === 'cm') {
      return v * d / 2.54;
    }
    return v;
  }

  private fmt(v: number): string {
    if (this.unit === 'px') {
      return String(Math.round(v));
    }
    return String(Math.round(v * 100) / 100);
  }

  /** 按当前文档像素重新填输入框（切单位 / 打开时） */
  private fillFromDocument(): void {
    this.widthStr = this.fmt(this.toDisplay(paint.canvasW));
    this.heightStr = this.fmt(this.toDisplay(paint.canvasH));
  }

  private switchUnit(u: string): void {
    if (this.unit === u) {
      return;
    }
    this.unit = u;
    this.fillFromDocument();
  }

  /** 「默认」：恢复新文档默认尺寸 1152×648（按当前单位显示） */
  private resetDefault(): void {
    this.widthStr = this.fmt(this.toDisplay(DEFAULT_CANVAS_W));
    this.heightStr = this.fmt(this.toDisplay(DEFAULT_CANVAS_H));
  }

  private toast(message: string): void {
    try {
      this.getUIContext().getPromptAction().showToast({ message: message, duration: 2000 });
    } catch (e) {
    }
  }

  private apply(): void {
    const w = Number(this.widthStr);
    const h = Number(this.heightStr);
    if (isNaN(w) || isNaN(h) || w <= 0 || h <= 0) {
      this.toast('请输入有效的宽度和高度');
      return;
    }
    paint.applyImageSize(w, h, this.unit, this.activeDpi());
    paint.imagePropsOpen = false;
  }

  private cardWidth(): number {
    const vw = paint.viewportW > 0 ? paint.viewportW : 544;
    return Math.min(544, Math.max(320, vw - 24));
  }

  @Builder
  private readOnlyRow(label: string, value: string) {
    Row() {
      Text(label).fontSize(14).fontColor(TEXT_MAIN).width('50%')
      Text(value).fontSize(14).fontColor(TEXT_MAIN).layoutWeight(1)
    }
    .width('100%')
    .margin({ top: 16 })
  }

  build() {
    Stack({ alignContent: Alignment.Center }) {
      Column()
        .width('100%')
        .height('100%')
        .backgroundColor('#33000000')
        .hitTestBehavior(HitTestMode.Block)
      Column() {
        Column() {
          Text('映像属性')
            .fontSize(20)
            .fontWeight(600)
            .fontColor(TEXT_MAIN)
            .width('100%')
            .margin({ bottom: 28 })
  
          Text('文件属性')
            .fontSize(14)
            .fontWeight(FontWeight.Medium)
            .fontColor(TEXT_MAIN)
            .width('100%')
          this.readOnlyRow('上次保存日期:', '不可用')
          this.readOnlyRow('占用空间:', '不可用')
          this.readOnlyRow('分辨率:', `${this.activeDpi()} DPI`)
  
          Divider().color($r('app.color.paint_divider')).margin({ top: 16 })
  
          Text('单位')
            .fontSize(14)
            .fontWeight(FontWeight.Medium)
            .fontColor(TEXT_MAIN)
            .width('100%')
            .margin({ top: 16, bottom: 16 })
          Column({ space: 8 }) {
            RadioOption({ label: '英寸', checked: this.unit === 'in', onTap: () => this.switchUnit('in') })
            RadioOption({ label: '厘米', checked: this.unit === 'cm', onTap: () => this.switchUnit('cm') })
            RadioOption({ label: '像素', checked: this.unit === 'px', onTap: () => this.switchUnit('px') })
          }
          .width('100%')
  
          Divider().color($r('app.color.paint_divider')).margin({ top: 16 })
  
          Text('图像大小')
            .fontSize(14)
            .fontWeight(FontWeight.Medium)
            .fontColor(TEXT_MAIN)
            .width('100%')
            .margin({ top: 16 })
  
          Row({ space: 16 }) {
            Column({ space: 4 }) {
              Text('宽度:').fontSize(14).fontColor(TEXT_MAIN).width('100%')
              TextInput({ text: this.widthStr })
                .width('100%')
                .height(33)
                .fontSize(14)
                .fontColor(TEXT_MAIN)
                .backgroundColor($r('app.color.paint_surface_white'))
                .border({ width: 1, color: $r('app.color.paint_input_border') })
                .borderRadius(4)
                .padding({ left: 8, right: 8 })
                .onChange((v: string) => { this.widthStr = v; })
            }
            .layoutWeight(1)
            .alignItems(HorizontalAlign.Start)
            Column({ space: 4 }) {
              Text('高度:').fontSize(14).fontColor(TEXT_MAIN).width('100%')
              TextInput({ text: this.heightStr })
                .width('100%')
                .height(33)
                .fontSize(14)
                .fontColor(TEXT_MAIN)
                .backgroundColor($r('app.color.paint_surface_white'))
                .border({ width: 1, color: $r('app.color.paint_input_border') })
                .borderRadius(4)
                .padding({ left: 8, right: 8 })
                .onChange((v: string) => { this.heightStr = v; })
            }
            .layoutWeight(1)
            .alignItems(HorizontalAlign.Start)
            Button('默认')
              .width(98)
              .height(32)
              .fontSize(14)
              .fontColor(TEXT_MAIN)
              .backgroundColor($r('app.color.paint_surface_white'))
              .border({ width: 1, color: $r('app.color.paint_input_border') })
              .borderRadius(4)
              .margin({ top: 18 })
              .onClick(() => this.resetDefault())
          }
          .width('100%')
          .margin({ top: 16 })
          .alignItems(VerticalAlign.Top)
  
        }
        .width('100%')
        .padding({ left: 25, right: 25, top: 25, bottom: 16 })

        Row({ space: 8 }) {
          Button('确定')
            .layoutWeight(1)
            .height(32)
            .fontSize(14)
            .fontColor(Color.White)
            .backgroundColor(ACCENT)
            .borderRadius(4)
            .onClick(() => this.apply())
          Button('取消')
            .layoutWeight(1)
            .height(32)
            .fontSize(14)
            .fontColor(TEXT_MAIN)
            .backgroundColor($r('app.color.paint_surface_white'))
            .border({ width: 1, color: $r('app.color.paint_input_border') })
            .borderRadius(4)
            .onClick(() => { paint.imagePropsOpen = false; })
        }
        .width('100%')
        .padding({ left: 24, right: 24, top: 20, bottom: 20 })
        .backgroundColor($r('app.color.paint_dialog_footer_bg'))
        .border({ width: { top: 1 }, color: $r('app.color.paint_divider') })
      }
      .width(this.cardWidth())
      .backgroundColor($r('app.color.paint_surface_white'))
      .borderRadius(8)
      .clip(true)
      .shadow({ radius: 24, color: '#40000000', offsetY: 6 })
    }
    .width('100%')
    .height('100%')
  }
}
