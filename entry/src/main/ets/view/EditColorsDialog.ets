/**
 * 「编辑颜色」对话框（原版 颜色组 → 编辑颜色），几何对齐 UI_Dump\颜色编辑.png/.txt：
 *   - 顶部 ColorPicker：色相/饱和度二维光谱（256×256）+ 当前颜色预览（44×256）+ 明度竖滑条（33×256）
 *     + 右侧 Hex 输入 / RGB·HSV 模式下拉 / 三个数值输入；
 *   - 「基本颜色」4×12 色板、「自定义颜色」4×6 槽位 + 「+」添加当前色；
 *   - 底栏 确定 / 取消（确定=把颜色写到当前活动颜色 颜色1/颜色2）。
 * 颜色换算（HEX/RGB/HSV）下沉到 engine/color/ColorUtils。
 */
import { paint, BASIC_COLORS, CUSTOM_COLOR_SLOTS, CUSTOM_COLOR_COLS } from '../model/PaintModel';
import {
  ColorRGB, ColorHSV, parseHex, rgbToHex, rgbToHsv, hsvToRgb, hsvToHex, clampNum
} from '../engine/color/ColorUtils';
import { refreshTextPreview } from '../engine/tools/TextTool';
import { TEXT_MAIN } from './Common';
import { DialogFrame } from './widgets/DialogFrame';
import { PaintButton } from './widgets/PaintButton';

const SPECTRUM_W: number = 256;
const SPECTRUM_H: number = 256;
const SLIDER_W: number = 33;
const SLIDER_H: number = 256;
const CARD_W: number = 668;
/** 卡片原始设计高度（含标题/内容/底栏），用于小窗缩放估算 */
const CARD_H: number = 640;
/** 自定义颜色网格的行/列索引常量 */
const CUSTOM_ROW_IDX: number[] = [0, 1, 2, 3];
const CUSTOM_COL_IDX: number[] = [0, 1, 2, 3, 4, 5];

@ComponentV2
export struct EditColorsDialog {
  @Local private h: number = 0;
  @Local private s: number = 0;
  @Local private v: number = 100;
  @Local private hexStr: string = '#000000';
  @Local private rStr: string = '0';
  @Local private gStr: string = '0';
  @Local private bStr: string = '0';
  @Local private hStr: string = '0';
  @Local private sStr: string = '0';
  @Local private vStr: string = '100';
  /** 0 = RGB，1 = HSV */
  @Local private colorMode: number = 0;
  @Local private modeOpen: boolean = false;
  @Local private custom: string[] = [];

  private specSettings: RenderingContextSettings = new RenderingContextSettings(true);
  private specCtx: CanvasRenderingContext2D = new CanvasRenderingContext2D(this.specSettings);
  private valSettings: RenderingContextSettings = new RenderingContextSettings(true);
  private valCtx: CanvasRenderingContext2D = new CanvasRenderingContext2D(this.valSettings);

  aboutToAppear(): void {
    const curHex: string = paint.activeColor === 2 ? paint.color2 : paint.color1;
    let rgb: ColorRGB | null = parseHex(curHex);
    if (rgb === null) {
      rgb = new ColorRGB(0, 0, 0);
    }
    const hsv: ColorHSV = rgbToHsv(rgb.r, rgb.g, rgb.b);
    this.h = hsv.h;
    this.s = hsv.s;
    this.v = hsv.v;
    this.hexStr = rgbToHex(rgb.r, rgb.g, rgb.b);
    this.rStr = String(rgb.r);
    this.gStr = String(rgb.g);
    this.bStr = String(rgb.b);
    this.hStr = String(hsv.h);
    this.sStr = String(hsv.s);
    this.vStr = String(hsv.v);
    const cc: string[] = paint.customColors;
    this.custom = cc.length > 0 ? cc.slice(0) : [];
  }

  // ===== 颜色派生同步 =====
  private syncFromRgb(r: number, g: number, b: number, updateHsvStrings: boolean, updateRgbStrings: boolean): void {
    const hsv: ColorHSV = rgbToHsv(r, g, b);
    this.h = hsv.h;
    this.s = hsv.s;
    this.v = hsv.v;
    this.hexStr = rgbToHex(r, g, b);
    if (updateRgbStrings) {
      this.rStr = String(Math.round(r));
      this.gStr = String(Math.round(g));
      this.bStr = String(Math.round(b));
    }
    if (updateHsvStrings) {
      this.hStr = String(hsv.h);
      this.sStr = String(hsv.s);
      this.vStr = String(hsv.v);
    }
    this.redrawAll();
  }

  private syncFromHsv(h: number, s: number, v: number): void {
    const rgb: ColorRGB = hsvToRgb(h, s, v);
    this.h = h;
    this.s = s;
    this.v = v;
    this.hexStr = rgbToHex(rgb.r, rgb.g, rgb.b);
    this.rStr = String(rgb.r);
    this.gStr = String(rgb.g);
    this.bStr = String(rgb.b);
    this.hStr = String(Math.round(h));
    this.sStr = String(Math.round(s));
    this.vStr = String(Math.round(v));
    this.redrawAll();
  }

  private isNum(s: string): boolean {
    if (s === null || s.length === 0) {
      return false;
    }
    const n = Number(s);
    return !isNaN(n);
  }

  private commitRgbFields(): void {
    if (!this.isNum(this.rStr) || !this.isNum(this.gStr) || !this.isNum(this.bStr)) {
      return;
    }
    const r = clampNum(Number(this.rStr), 0, 255);
    const g = clampNum(Number(this.gStr), 0, 255);
    const b = clampNum(Number(this.bStr), 0, 255);
    this.syncFromRgb(r, g, b, true, false);
  }

  private commitHsvFields(): void {
    if (!this.isNum(this.hStr) || !this.isNum(this.sStr) || !this.isNum(this.vStr)) {
      return;
    }
    const h = clampNum(Number(this.hStr), 0, 359);
    const s = clampNum(Number(this.sStr), 0, 100);
    const v = clampNum(Number(this.vStr), 0, 100);
    this.syncFromHsv(h, s, v);
  }

  private commitHexField(): void {
    const rgb: ColorRGB | null = parseHex(this.hexStr);
    if (rgb === null) {
      return;
    }
    const typed = this.hexStr;
    this.syncFromRgb(rgb.r, rgb.g, rgb.b, true, true);
    // 保留用户正在输入的原文（不回写规范大小写，避免光标跳动）
    this.hexStr = typed;
  }

  private pickColor(hex: string): void {
    const rgb: ColorRGB | null = parseHex(hex);
    if (rgb === null) {
      return;
    }
    this.syncFromRgb(rgb.r, rgb.g, rgb.b, true, true);
  }

  private addCustom(): void {
    if (this.custom.length >= CUSTOM_COLOR_SLOTS) {
      return;
    }
    const next: string[] = this.custom.slice(0);
    next.push(this.hexStr);
    this.custom = next;
    paint.customColors = next.slice(0);
  }

  private currentHex(): string {
    const rgb: ColorRGB = hsvToRgb(this.h, this.s, this.v);
    return rgbToHex(rgb.r, rgb.g, rgb.b);
  }

  private apply(): void {
    paint.setActiveColor(this.currentHex());
    refreshTextPreview();
    paint.editColorsOpen = false;
  }

  // ===== 绘图 =====
  private roundRectPath(ctx: CanvasRenderingContext2D, x: number, y: number, w: number, h: number, r: number): void {
    ctx.beginPath();
    ctx.moveTo(x + r, y);
    ctx.lineTo(x + w - r, y);
    ctx.arcTo(x + w, y, x + w, y + r, r);
    ctx.lineTo(x + w, y + h - r);
    ctx.arcTo(x + w, y + h, x + w - r, y + h, r);
    ctx.lineTo(x + r, y + h);
    ctx.arcTo(x, y + h, x, y + h - r, r);
    ctx.lineTo(x, y + r);
    ctx.arcTo(x, y, x + r, y, r);
    ctx.closePath();
  }

  private redrawAll(): void {
    this.redrawSpectrum();
    this.redrawValue();
  }

  private redrawSpectrum(): void {
    const ctx = this.specCtx;
    if (ctx === undefined) {
      return;
    }
    const W = SPECTRUM_W;
    const H = SPECTRUM_H;
    ctx.clearRect(0, 0, W, H);
    // 水平色相渐变
    const hue = ctx.createLinearGradient(0, 0, W, 0);
    hue.addColorStop(0, '#FF0000');
    hue.addColorStop(1 / 6, '#FFFF00');
    hue.addColorStop(2 / 6, '#00FF00');
    hue.addColorStop(3 / 6, '#00FFFF');
    hue.addColorStop(4 / 6, '#0000FF');
    hue.addColorStop(5 / 6, '#FF00FF');
    hue.addColorStop(1, '#FF0000');
    ctx.fillStyle = hue;
    ctx.fillRect(0, 0, W, H);
    // 竖直白覆盖：上=饱和，下=白（饱和度轴）
    const sat = ctx.createLinearGradient(0, 0, 0, H);
    sat.addColorStop(0, 'rgba(255,255,255,0)');
    sat.addColorStop(1, 'rgba(255,255,255,1)');
    ctx.fillStyle = sat;
    ctx.fillRect(0, 0, W, H);
    // 明度不压暗光谱（与 WinUI ColorPicker 一致：光谱固定显示色相×饱和度，明度由右侧竖条控制）
    // 边框
    ctx.strokeStyle = 'rgba(0,0,0,0.16)';
    ctx.lineWidth = 1;
    ctx.strokeRect(0.5, 0.5, W - 1, H - 1);
    // 选择圆点
    const px = clampNum((this.h / 359) * W, 8, W - 8);
    const py = clampNum((1 - this.s / 100) * H, 8, H - 8);
    ctx.beginPath();
    ctx.arc(px, py, 8, 0, Math.PI * 2);
    ctx.lineWidth = 1.5;
    ctx.strokeStyle = 'rgba(0,0,0,0.55)';
    ctx.stroke();
    ctx.beginPath();
    ctx.arc(px, py, 7, 0, Math.PI * 2);
    ctx.lineWidth = 2;
    ctx.strokeStyle = '#FFFFFF';
    ctx.stroke();
  }

  private redrawValue(): void {
    const ctx = this.valCtx;
    if (ctx === undefined) {
      return;
    }
    const W = SLIDER_W;
    const H = SLIDER_H;
    const cx = W / 2;
    ctx.clearRect(0, 0, W, H);
    const top = hsvToHex(this.h, this.s, 100);
    const grad = ctx.createLinearGradient(0, 0, 0, H);
    grad.addColorStop(0, top);
    grad.addColorStop(1, '#000000');
    ctx.fillStyle = grad;
    this.roundRectPath(ctx, cx - 2, 0, 4, H, 2);
    ctx.fill();
    ctx.strokeStyle = 'rgba(0,0,0,0.15)';
    ctx.lineWidth = 1;
    this.roundRectPath(ctx, cx - 2.5, 0.5, 5, H - 1, 2.5);
    ctx.stroke();
    // 滑块
    const ty = 9 + (1 - this.v / 100) * (H - 18);
    ctx.beginPath();
    ctx.arc(cx, ty, 9, 0, Math.PI * 2);
    ctx.fillStyle = '#FFFFFF';
    ctx.fill();
    ctx.lineWidth = 1;
    ctx.strokeStyle = 'rgba(0,0,0,0.35)';
    ctx.stroke();
    ctx.beginPath();
    ctx.arc(cx, ty, 2.6, 0, Math.PI * 2);
    ctx.fillStyle = '#3A3A3A';
    ctx.fill();
  }

  private pickSpectrum(x: number, y: number): void {
    const nx = clampNum(x, 0, SPECTRUM_W);
    const ny = clampNum(y, 0, SPECTRUM_H);
    const h = Math.round((nx / SPECTRUM_W) * 359);
    const sat = Math.round((1 - ny / SPECTRUM_H) * 100);
    this.syncFromHsv(h, sat, this.v);
  }

  private pickValue(y: number): void {
    const ny = clampNum(y, 9, SLIDER_H - 9);
    const v = Math.round((1 - (ny - 9) / (SLIDER_H - 18)) * 100);
    this.syncFromHsv(this.h, this.s, v);
  }

  // ===== 布局 =====
  private computeScale(): number {
    const vw = paint.viewportW > 0 ? paint.viewportW : 1280;
    const vh = (paint.viewportH > 0 ? paint.viewportH : 800) + 190;
    const sx = (vw - 24) / CARD_W;
    const sy = (vh - 40) / CARD_H;
    return Math.max(0.3, Math.min(1, Math.min(sx, sy)));
  }

  @Builder
  private numRow(label: string, kind: string) {
    Row({ space: 8 }) {
      TextInput({ text: this.fieldValue(kind) })
        .width(120)
        .height(33)
        .fontSize(14)
        .fontColor(TEXT_MAIN)
        .backgroundColor($r('app.color.paint_surface_white'))
        .border({ width: 1, color: $r('app.color.paint_input_border') })
        .borderRadius(4)
        .padding({ left: 10, right: 10 })
        .type(InputType.Number)
        .onChange((v: string) => {
          if (kind === 'r') {
            this.rStr = v;
            this.commitRgbFields();
          } else if (kind === 'g') {
            this.gStr = v;
            this.commitRgbFields();
          } else if (kind === 'b') {
            this.bStr = v;
            this.commitRgbFields();
          } else if (kind === 'h') {
            this.hStr = v;
            this.commitHsvFields();
          } else if (kind === 's') {
            this.sStr = v;
            this.commitHsvFields();
          } else {
            this.vStr = v;
            this.commitHsvFields();
          }
        })
      Text(label)
        .fontSize(14)
        .fontColor(TEXT_MAIN)
        .width(122)
    }
    .width(250)
  }

  private fieldValue(kind: string): string {
    if (kind === 'r') {
      return this.rStr;
    }
    if (kind === 'g') {
      return this.gStr;
    }
    if (kind === 'b') {
      return this.bStr;
    }
    if (kind === 'h') {
      return this.hStr;
    }
    if (kind === 's') {
      return this.sStr;
    }
    return this.vStr;
  }

  @Builder
  private modeItem(label: string, idx: number) {
    Row() {
      Text(label).fontSize(14).fontColor(TEXT_MAIN)
    }
    .width('100%')
    .height(32)
    .padding({ left: 11 })
    .backgroundColor(this.colorMode === idx ? '#14000000' : Color.Transparent)
    .onClick(() => {
      this.colorMode = idx;
      this.modeOpen = false;
    })
  }

  @Builder
  private modeMenuContent() {
    Column() {
      this.modeItem('RGB', 0)
      this.modeItem('HSV', 1)
    }
    .width(120)
    .backgroundColor('#FFFFFF')
    .borderRadius(4)
    .border({ width: 1, color: $r('app.color.paint_input_border') })
    .shadow({ radius: 12, color: '#33000000', offsetY: 2 })
  }

  @Builder
  private colorField() {
    Row() {
      // 色相/饱和度光谱
      Canvas(this.specCtx)
        .width(SPECTRUM_W)
        .height(SPECTRUM_H)
        .onReady(() => this.redrawSpectrum())
        .onTouch((e: TouchEvent) => {
          if ((e.type === TouchType.Down || e.type === TouchType.Move) && e.touches.length > 0) {
            this.pickSpectrum(e.touches[0].x, e.touches[0].y);
          }
        })

      Column().width(12)

      // 当前颜色预览
      Column()
        .width(44)
        .height(SPECTRUM_H)
        .backgroundColor(this.currentHex())
        .borderRadius(2)
        .border({ width: 1, color: '#33000000' })
        .margin({ right: 16 })

      // 明度竖滑条
      Canvas(this.valCtx)
        .width(SLIDER_W)
        .height(SLIDER_H)
        .onReady(() => this.redrawValue())
        .onTouch((e: TouchEvent) => {
          if ((e.type === TouchType.Down || e.type === TouchType.Move) && e.touches.length > 0) {
            this.pickValue(e.touches[0].y);
          }
        })

      // 右侧输入区
      Column({ space: 12 }) {
        TextInput({ text: this.hexStr })
          .width(120)
          .height(33)
          .fontSize(14)
          .fontColor(TEXT_MAIN)
          .backgroundColor($r('app.color.paint_surface_white'))
          .border({ width: 1, color: $r('app.color.paint_input_border') })
          .borderRadius(4)
          .padding({ left: 10, right: 10 })
          .onChange((v: string) => {
            this.hexStr = v;
            this.commitHexField();
          })

        // 模式下拉（RGB / HSV）
        Stack() {
          Row() {
            Text(this.colorMode === 0 ? 'RGB' : 'HSV')
              .fontSize(14)
              .fontColor(TEXT_MAIN)
            Blank()
            Image($r('app.media.paint_caret'))
              .width(8)
              .height(8)
              .opacity(0.8)
          }
          .width('100%')
          .height('100%')
          .padding({ left: 11, right: 10 })
          .border({ width: 1, color: $r('app.color.paint_input_border') })
          .borderRadius(4)
          .backgroundColor($r('app.color.paint_surface_white'))
          .onClick(() => {
            this.modeOpen = !this.modeOpen;
          })
        }
        .width(120)
        .height(32)
        .bindPopup(this.modeOpen, {
          builder: this.modeMenuContent,
          placement: Placement.Bottom,
          popupColor: '#FFFFFF',
          enableArrow: false,
          autoCancel: true,
          onStateChange: (e: PopupStateChangeParam) => {
            if (!e.isVisible) {
              this.modeOpen = false;
            }
          }
        })

        if (this.colorMode === 0) {
          this.numRow('红色', 'r')
          this.numRow('绿色', 'g')
          this.numRow('蓝色', 'b')
        } else {
          this.numRow('色相', 'h')
          this.numRow('饱和度', 's')
          this.numRow('亮度', 'v')
        }
      }
      .width(250)
      .alignItems(HorizontalAlign.Start)
      .margin({ left: 6 })
    }
    .width('100%')
    .alignItems(VerticalAlign.Top)
    .padding({ top: 4 })
  }

  @Builder
  private basicSwatch(color: string) {
    Stack() {
      Circle()
        .width(22)
        .height(22)
        .fill(color)
        .stroke('#33000000')
        .strokeWidth(1)
    }
    .width(26)
    .height(26)
    .onClick(() => this.pickColor(color))
  }

  @Builder
  private emptySwatch() {
    Stack() {
      Circle()
        .width(22)
        .height(22)
        .fill(Color.Transparent)
        .stroke('#B3B3B3')
        .strokeWidth(1)
        .strokeDashArray([3, 3])
    }
    .width(26)
    .height(26)
  }

  @Builder
  private filledSwatch(color: string) {
    Stack() {
      Circle()
        .width(22)
        .height(22)
        .fill(color)
        .stroke('#33000000')
        .strokeWidth(1)
    }
    .width(26)
    .height(26)
    .onClick(() => this.pickColor(color))
  }

  @Builder
  private basicColorsBlock() {
    Column() {
      Text('基本颜色')
        .fontSize(14)
        .fontColor(TEXT_MAIN)
        .width('100%')
      Column({ space: 4 }) {
        ForEach(BASIC_COLORS, (row: string[], rowIdx: number) => {
          Row({ space: 4 }) {
            ForEach(row, (c: string, colIdx: number) => {
              this.basicSwatch(c)
            }, (c: string, colIdx: number) => rowIdx + '_' + colIdx)
          }
        }, (row: string[], rowIdx: number) => rowIdx.toString())
      }
      .margin({ top: 16 })
      .alignItems(HorizontalAlign.Start)
    }
    .width(365)
    .alignItems(HorizontalAlign.Start)
  }

  @Builder
  private customColorsBlock() {
    Column() {
      Row() {
        Text('自定义颜色')
          .fontSize(14)
          .fontColor(TEXT_MAIN)
        Blank()
        Stack() {
          Text('+')
            .fontSize(20)
            .fontColor('#3A3A3A')
            .fontWeight(FontWeight.Regular)
        }
        .width(24)
        .height(24)
        .borderRadius(4)
        .border({ width: 1, color: '#C8C8C8' })
        .backgroundColor($r('app.color.paint_surface_white'))
        .onClick(() => this.addCustom())
      }
      .width('100%')
      .alignItems(VerticalAlign.Center)
      Column({ space: 4 }) {
        ForEach(CUSTOM_ROW_IDX, (r: number) => {
          Row({ space: 4 }) {
            ForEach(CUSTOM_COL_IDX, (c: number) => {
              if (r * CUSTOM_COLOR_COLS + c < this.custom.length) {
                this.filledSwatch(this.custom[r * CUSTOM_COLOR_COLS + c])
              } else {
                this.emptySwatch()
              }
            }, (c: number) => r + '_' + c)
          }
        }, (r: number) => r.toString())
      }
      .margin({ top: 16 })
      .alignItems(HorizontalAlign.Start)
    }
    .width(182)
    .alignItems(HorizontalAlign.Start)
  }

  @Builder
  private dialogContent() {
    Column() {
      this.colorField()

      Row({ space: 24 }) {
        this.basicColorsBlock()
        this.customColorsBlock()
      }
      .width('100%')
      .margin({ top: 16 })
      .alignItems(VerticalAlign.Top)
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
  }

  @Builder
  private dialogFooter() {
    PaintButton({ label: '确定', primary: true, weight: 1, onTap: () => this.apply() })
    PaintButton({ label: '取消', weight: 1, onTap: () => { paint.editColorsOpen = false; } })
  }

  build() {
    DialogFrame({
      title: '编辑颜色',
      cardWidth: CARD_W,
      contentScale: this.computeScale(),
      contentBuilder: (): void => {
        this.dialogContent()
      },
      footerBuilder: (): void => {
        this.dialogFooter()
      }
    })
  }
}


