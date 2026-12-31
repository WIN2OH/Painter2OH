/** Shape option rows shared by the expanded and collapsed Ribbon states. */
import { ACCENT, HOVER_BG, TEXT_MAIN } from '../../Common';
import { LinePreview } from '../../widgets/LinePreview';

interface ShapeStyleOption {
  mode: string;
  label: string;
  sample: Resource;
}

const BRUSH_STYLES: ShapeStyleOption[] = [
  { mode: 'crayon', label: '蜡笔', sample: $r('app.media.paint_crayon_swoosh') },
  { mode: 'marker', label: '记号笔', sample: $r('app.media.paint_marker_swoosh') },
  { mode: 'oilbrush', label: '油画笔', sample: $r('app.media.paint_oil_brush_swoosh') },
  { mode: 'pencil', label: '普通铅笔', sample: $r('app.media.paint_natural_pencil_swoosh') },
  { mode: 'watercolor', label: '水彩画笔', sample: $r('app.media.paint_watercolor_swoosh') }
];

@ComponentV2
export struct ShapeStyleMenu {
  @Param isOutline: boolean = false;
  @Param currentMode: string = 'none';
  @Param onPick: (mode: string) => void = (_mode: string) => {};

  build() {
    Column({ space: 5 }) {
      ShapeStyleRow({ label: this.isOutline ? '无边框' : '无填充',
        sample: $r('app.media.paint_no_fill_outline'),
        selected: this.currentMode === 'none', onPick: () => this.onPick('none') })
      ShapeStyleRow({ label: this.isOutline ? '实心边框' : '纯色填充',
        sample: this.isOutline ? $r('app.media.paint_solid_outline') : $r('app.media.paint_solid_fill'),
        selected: this.currentMode === 'solid', onPick: () => this.onPick('solid') })
      ForEach(BRUSH_STYLES, (item: ShapeStyleOption) => {
        ShapeStyleRow({ label: item.label, sample: item.sample,
          selected: this.currentMode === item.mode, onPick: () => this.onPick(item.mode) })
      }, (item: ShapeStyleOption): string => item.mode)
    }
    .width(240)
    .padding({ left: 3, right: 3, top: 6, bottom: 6 })
  }
}

@ComponentV2
struct ShapeStyleRow {
  @Param label: string = '';
  @Param sample: Resource = $r('app.media.paint_no_fill_outline');
  @Param selected: boolean = false;
  @Param onPick: () => void = () => {};
  @Local private hov: boolean = false;

  build() {
    Row() {
      Column()
        .width(3)
        .height(16)
        .borderRadius(2)
        .backgroundColor(this.selected ? ACCENT : Color.Transparent)
        .margin({ right: 8 })
      Text(this.label)
        .fontSize($r('app.float.paint_font_body'))
        .fontColor(TEXT_MAIN)
        .constraintSize({ minWidth: 62 })
        .textAlign(TextAlign.Start)
      Blank()
      Image(this.sample).width(96).height(40).objectFit(ImageFit.Contain).draggable(false)
    }
    .width('100%')
    .height(40)
    .borderRadius($r('app.float.paint_radius_control'))
    .backgroundColor(this.selected || this.hov ? HOVER_BG : Color.Transparent)
    .hoverEffect(HoverEffect.None)
    .onHover((h: boolean) => {
      this.hov = h;
    })
    .onClick(() => this.onPick())
  }
}

/** 形状描边线宽。 */
@ComponentV2
export struct SizeFlyoutRow {
  @Param strokeSize: number = 3;
  @Param selected: boolean = false;
  @Param onPick: (sz: number) => void = (_sz: number) => {};
  @Local private hov: boolean = false;

  build() {
    Row() {
      Column()
        .width(3)
        .height(16)
        .borderRadius(2)
        .backgroundColor(this.selected ? ACCENT : Color.Transparent)
        .margin({ left: 6, right: 10 })
      Text(`${this.strokeSize} 像素`)
        .fontSize($r('app.float.paint_font_body'))
        .fontColor(TEXT_MAIN)
        .constraintSize({ minWidth: 62 })
        .textAlign(TextAlign.Start)
      Blank()
      LinePreview({ lineWidth: this.strokeSize })
    }
    .width(237)
    .height(42)
    .borderRadius($r('app.float.paint_radius_control'))
    .backgroundColor(this.selected ? $r('app.color.paint_select_bg_alt') :
      (this.hov ? HOVER_BG : Color.Transparent))
    .hoverEffect(HoverEffect.None)
    .onHover((h: boolean) => {
      this.hov = h;
    })
    .onClick(() => this.onPick(this.strokeSize))
  }
}
