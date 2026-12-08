/**
 * 文本格式条（原版文字工具激活后 Ribbon 下方浮层，dump 实测 749×48）：
 * 字体系列 190×32 / 字号 72×32 / 加粗·斜体·下划线·删除线 32×32 / 左中右对齐 32×32 / 背景填充 120×32
 * 卸载（切走文字工具 / 进全屏）时提交编辑中的文字（原版行为）。
 */
import { paint, FONT_FAMILIES, FONT_SIZES } from '../model/PaintModel';
import { ACCENT, SELECT_BG, TEXT_MAIN, VDivider } from './Common';
import { PaintCheckbox } from './widgets/Checkbox';
import { PaintComboBox } from './widgets/ComboBox';
import { commitEditingText, refreshTextPreview } from '../engine/tools/TextTool';

const FONT_SIZE_LABELS: string[] = FONT_SIZES.map((n: number) => n.toString());

@ComponentV2
export struct TextToolbar {
  /** 当前打开的下拉：-1 无 / 0 字体系列 / 1 字号（互斥） */
  @Local activeCombo: number = -1;

  aboutToDisappear(): void {
    commitEditingText();
  }

  build() {
    Row({ space: 8 }) {
      // 字体系列下拉（普通组合框）
      PaintComboBox({
        value: paint.fontFamily,
        items: FONT_FAMILIES,
        selectedValue: paint.fontFamily,
        boxWidth: 190,
        boxHeight: 32,
        textSize: 13,
        padLeft: 10,
        menuWidth: 184,
        menuPadding: 4,
        menuItemPadLeft: 10,
        menuGray: true,
        menuAccentSelected: true,
        open: this.activeCombo === 0,
        onOpenChange: (v: boolean) => { this.activeCombo = v ? 0 : -1; },
        onPick: (name: string) => {
          paint.fontFamily = name;
          refreshTextPreview();
        }
      })

      // 字号下拉（可编辑组合框：点文字进入编辑，点右侧箭头展开）
      PaintComboBox({
        value: paint.fontSize.toString(),
        items: FONT_SIZE_LABELS,
        selectedValue: paint.fontSize.toString(),
        editable: true,
        numeric: true,
        boxWidth: 72,
        boxHeight: 32,
        textSize: 13,
        padLeft: 10,
        menuWidth: 72,
        menuPadding: 4,
        menuItemCenter: false,
        menuItemPadLeft: 0,
        menuMaxHeight: 320,
        menuGray: true,
        menuAccentSelected: true,
        open: this.activeCombo === 1,
        onOpenChange: (v: boolean) => { this.activeCombo = v ? 1 : -1; },
        onPick: (s: string) => {
          paint.fontSize = Number(s);
          refreshTextPreview();
        },
        onTextChange: (s: string) => {
          const n = Number(s);
          if (!isNaN(n) && n > 0) {
            paint.fontSize = Math.min(500, Math.floor(n));
            refreshTextPreview();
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

      // 背景填充（填充色用颜色2）
      PaintCheckbox({
        checked: paint.textBgFill,
        label: '背景填充',
        onToggle: (v: boolean) => {
          paint.textBgFill = v;
          refreshTextPreview();
        }
      })
    }
    .clip(true)
    .height(48)
    .padding({ left: 8, right: 8 })
    .borderRadius(8)
    .backgroundColor($r('app.color.paint_surface_white'))
    .shadow({ radius: 14, color: $r('app.color.paint_popup_shadow'), offsetY: 3 })
  }
}

