/**
 * 文本格式条（原版文字工具激活后 Ribbon 下方浮层，dump 实测 749×48）：
 * 字体系列 190×32 / 字号 72×32 / 加粗·斜体·下划线·删除线 32×32 / 左中右对齐 32×32 / 背景填充 120×32
 * 卸载（切走文字工具 / 进全屏）时提交编辑中的文字（原版行为）。
 */
import { paint, FONT_FAMILIES, FONT_SIZES } from '../model/PaintModel';
import { ACCENT, TEXT_MAIN, VDivider } from './Common';
import { PaintCheckbox } from './widgets/Checkbox';
import { PaintComboBox } from './widgets/ComboBox';
import { commitEditingText, refreshTextPreview } from '../engine/tools/TextTool';

const FONT_SIZE_LABELS: string[] = FONT_SIZES.map((n: number) => n.toString());

/**
 * 文本格式条上的 32×32 切换按钮（图标取自 PaintIcons.ttf，见 tools/extract_text_glyphs.py）。
 * 选中态对齐 UI_Dump\文字编辑.txt：底 #06000000 + 1px #0067C0 描边（图标保持正文色），
 * 不选 = 透明底/透明描边。
 */
@ComponentV2
struct TextStyleButton {
  @Param icon: Resource = $r('app.media.paint_text_bold');
  @Param active: boolean = false;
  @Param onTap: () => void = () => {};

  private pickBorder(): ResourceColor {
    return this.active ? ACCENT : Color.Transparent;
  }

  build() {
    Stack({ alignContent: Alignment.Center }) {
      Image(this.icon)
        .width(16)
        .height(16)
        .fillColor(TEXT_MAIN)
        .draggable(false)
    }
    .width(32)
    .height(32)
    .borderRadius($r('app.float.paint_radius_control'))
    .backgroundColor(this.active ? $r('app.color.fluent_subtle_fill_tertiary') : Color.Transparent)
    .border({ width: 1, color: this.pickBorder() })
    .hoverEffect(HoverEffect.None)
    .onClick(() => {
      this.onTap();
    })
  }
}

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
        menuPadding: 5,
        menuGray: true,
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
        menuPadding: 5,
        menuMaxHeight: 370,
        menuGray: true,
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
      TextStyleButton({
        icon: $r('app.media.paint_text_bold'),
        active: paint.bold,
        onTap: () => {
          paint.bold = !paint.bold;
          refreshTextPreview();
        }
      })
      // 斜体
      TextStyleButton({
        icon: $r('app.media.paint_text_italic'),
        active: paint.italic,
        onTap: () => {
          paint.italic = !paint.italic;
          refreshTextPreview();
        }
      })
      // 下划线
      TextStyleButton({
        icon: $r('app.media.paint_text_underline'),
        active: paint.underline,
        onTap: () => {
          paint.underline = !paint.underline;
          refreshTextPreview();
        }
      })
      // 删除线
      TextStyleButton({
        icon: $r('app.media.paint_text_strike'),
        active: paint.strikethrough,
        onTap: () => {
          paint.strikethrough = !paint.strikethrough;
          refreshTextPreview();
        }
      })

      VDivider()

      // 左对齐
      TextStyleButton({
        icon: $r('app.media.paint_text_align_left'),
        active: paint.textAlign === 'left',
        onTap: () => {
          paint.textAlign = 'left';
          refreshTextPreview();
        }
      })
      // 居中对齐
      TextStyleButton({
        icon: $r('app.media.paint_text_align_center'),
        active: paint.textAlign === 'center',
        onTap: () => {
          paint.textAlign = 'center';
          refreshTextPreview();
        }
      })
      // 右对齐
      TextStyleButton({
        icon: $r('app.media.paint_text_align_right'),
        active: paint.textAlign === 'right',
        onTap: () => {
          paint.textAlign = 'right';
          refreshTextPreview();
        }
      })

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
    .borderRadius($r('app.float.paint_radius_card'))
    .backgroundColor($r('app.color.fluent_solid_bg_tertiary'))
    .shadow({ radius: 14, color: $r('app.color.paint_popup_shadow'), offsetY: 3 })
  }
}

