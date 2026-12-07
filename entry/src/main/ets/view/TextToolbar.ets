/**
 * 文本格式条（原版文字工具激活后 Ribbon 下方浮层，dump 实测 749×48）：
 * 字体系列 190×32 / 字号 72×32 / 加粗·斜体·下划线·删除线 32×32 / 左中右对齐 32×32 / 背景填充 120×32
 * 卸载（切走文字工具 / 进全屏）时提交编辑中的文字（原版行为）。
 */
import { paint, FONT_FAMILIES, FONT_SIZES } from '../model/PaintModel';
import { ACCENT, HOVER_BG, SELECT_BG, TEXT_MAIN, VDivider } from './Common';
import { commitEditingText, refreshTextPreview } from '../engine/tools/TextTool';

@ComponentV2
export struct TextToolbar {
  @Local fontPopup: boolean = false;
  @Local sizePopup: boolean = false;

  aboutToDisappear(): void {
    commitEditingText();
  }

  @Builder
  private fontList() {
    Column() {
      ForEach(FONT_FAMILIES, (name: string) => {
        Text(name)
          .fontSize(13)
          .fontColor(paint.fontFamily === name ? ACCENT : TEXT_MAIN)
          .width(180)
          .height(32)
          .textAlign(TextAlign.Start)
          .padding({ left: 10 })
          .backgroundColor(paint.fontFamily === name ? SELECT_BG : Color.Transparent)
          .onClick(() => {
            paint.fontFamily = name;
            this.fontPopup = false;
            refreshTextPreview();
          })
      }, (name: string) => name)
    }
    .width(184)
    .padding(4)
  }

  @Builder
  private sizeList() {
    Column() {
      ForEach(FONT_SIZES, (n: number) => {
        Text(n.toString())
          .fontSize(13)
          .fontColor(paint.fontSize === n ? ACCENT : TEXT_MAIN)
          .width(64)
          .height(32)
          .textAlign(TextAlign.Center)
          .backgroundColor(paint.fontSize === n ? SELECT_BG : Color.Transparent)
          .onClick(() => {
            paint.fontSize = n;
            this.sizePopup = false;
            refreshTextPreview();
          })
      }, (n: number) => n.toString())
    }
    .width(72)
    .padding(4)
  }

  build() {
    Row({ space: 8 }) {
      // 字体系列下拉
      Row({ space: 4 }) {
        Text(paint.fontFamily)
          .fontSize(13)
          .fontColor(TEXT_MAIN)
          .maxLines(1)
        SymbolGlyph($r('sys.symbol.chevron_down'))
          .fontSize(10)
          .fontColor([ACCENT])
      }
      .width(190)
      .height(32)
      .justifyContent(FlexAlign.SpaceBetween)
      .padding({ left: 10, right: 8 })
      .borderRadius(4)
      .backgroundColor(this.fontPopup ? HOVER_BG : $r('app.color.paint_control_fill_tertiary'))
      .onClick(() => {
        this.fontPopup = !this.fontPopup;
        this.sizePopup = false;
      })
      .bindPopup(this.fontPopup, {
        builder: this.fontList,
        placement: Placement.Bottom,
        popupColor: $r('app.color.window_background'),
        radius:8,
        enableArrow: false,
        autoCancel: true,
        onStateChange: (e: PopupStateChangeParam) => {
          if (!e.isVisible) {
            this.fontPopup = false;
          }
        }
      })

      // 字号下拉
      Row({ space: 4 }) {
        Text(paint.fontSize.toString())
          .fontSize(13)
          .fontColor(TEXT_MAIN)
        SymbolGlyph($r('sys.symbol.chevron_down'))
          .fontSize(10)
          .fontColor([ACCENT])
      }
      .width(72)
      .height(32)
      .justifyContent(FlexAlign.SpaceBetween)
      .padding({ left: 10, right: 8 })
      .borderRadius(4)
      .backgroundColor(this.sizePopup ? HOVER_BG : $r('app.color.paint_control_fill_tertiary'))
      .onClick(() => {
        this.sizePopup = !this.sizePopup;
        this.fontPopup = false;
      })
      .bindPopup(this.sizePopup, {
        builder: this.sizeList,
        placement: Placement.Bottom,
        radius:8,
        popupColor: $r('app.color.window_background'),
        enableArrow: false,
        autoCancel: true,
        onStateChange: (e: PopupStateChangeParam) => {
          if (!e.isVisible) {
            this.sizePopup = false;
          }
        }
      })

      VDivider()

      // 加粗
      Text('B')
        .fontSize(15)
        .fontWeight(paint.bold ? 700 : 400)
        .fontColor(paint.bold ? ACCENT : TEXT_MAIN)
        .width(32)
        .height(32)
        .textAlign(TextAlign.Center)
        .borderRadius(4)
        .backgroundColor(paint.bold ? SELECT_BG : Color.Transparent)
        .onClick(() => {
          paint.bold = !paint.bold;
          refreshTextPreview();
        })
      // 斜体
      Text('I')
        .fontSize(15)
        .fontStyle(paint.italic ? FontStyle.Italic : FontStyle.Normal)
        .fontColor(paint.italic ? ACCENT : TEXT_MAIN)
        .width(32)
        .height(32)
        .textAlign(TextAlign.Center)
        .borderRadius(4)
        .backgroundColor(paint.italic ? SELECT_BG : Color.Transparent)
        .onClick(() => {
          paint.italic = !paint.italic;
          refreshTextPreview();
        })
      // 下划线
      Text('U')
        .fontSize(15)
        .decoration({ type: paint.underline ? TextDecorationType.Underline : TextDecorationType.None })
        .fontColor(paint.underline ? ACCENT : TEXT_MAIN)
        .width(32)
        .height(32)
        .textAlign(TextAlign.Center)
        .borderRadius(4)
        .backgroundColor(paint.underline ? SELECT_BG : Color.Transparent)
        .onClick(() => {
          paint.underline = !paint.underline;
          refreshTextPreview();
        })
      // 删除线
      Text('S')
        .fontSize(15)
        .decoration({ type: paint.strikethrough ? TextDecorationType.LineThrough : TextDecorationType.None })
        .fontColor(paint.strikethrough ? ACCENT : TEXT_MAIN)
        .width(32)
        .height(32)
        .textAlign(TextAlign.Center)
        .borderRadius(4)
        .backgroundColor(paint.strikethrough ? SELECT_BG : Color.Transparent)
        .onClick(() => {
          paint.strikethrough = !paint.strikethrough;
          refreshTextPreview();
        })

      VDivider()

      // 左对齐
      Stack(){
        SymbolGlyph($r('sys.symbol.text_alignleft'))
          .fontSize(16)
          .fontColor([paint.textAlign === 'left' ? ACCENT : TEXT_MAIN])
          .onClick(() => {
            paint.textAlign = 'left';
            refreshTextPreview();
          })
      }
      .borderRadius(4)
      .width(32)
      .height(32)
      .backgroundColor(paint.textAlign === 'left' ? SELECT_BG : Color.Transparent)
      // 居中对齐
      Stack(){
        SymbolGlyph($r('sys.symbol.text_aligncenter'))
          .fontSize(16)
          .fontColor([paint.textAlign === 'center' ? ACCENT : TEXT_MAIN])
          .onClick(() => {
            paint.textAlign = 'center';
            refreshTextPreview();
          })
      }
      .width(32)
      .height(32)
      .borderRadius(4)
      .backgroundColor(paint.textAlign === 'center' ? SELECT_BG : Color.Transparent)
      // 右对齐
      Stack(){
        SymbolGlyph($r('sys.symbol.text_alignright'))
          .fontSize(16)
          .fontColor([paint.textAlign === 'right' ? ACCENT : TEXT_MAIN])
          .onClick(() => {
            paint.textAlign = 'right';
            refreshTextPreview();
          })
      }
      .width(32)
      .height(32)
      .borderRadius(4)
      .backgroundColor(paint.textAlign === 'right' ? SELECT_BG : Color.Transparent)

      VDivider()

      // 背景填充（色块用颜色2）
      Row({ space: 6 }) {
        Checkbox()
          .width(16)
          .height(16)
          .selectedColor(ACCENT)
          .select(paint.textBgFill)
          .onChange((v: boolean) => {
            paint.textBgFill = v;
            refreshTextPreview();
          })
        Text('背景填充')
          .fontSize(13)
          .fontColor(TEXT_MAIN)
      }
      .width(120)
      .height(32)
    }
    .clip(true)
    .height(48)
    .padding({ left: 8, right: 8 })
    .borderRadius(8)
    .backgroundColor($r('app.color.paint_surface_white'))
    .shadow({ radius: 14, color: $r('app.color.paint_popup_shadow'), offsetY: 3 })
  }
}

