/** Shape option rows shared by the expanded and collapsed Ribbon states. */
import { ShapeFillItem, SHAPE_FILL_ITEMS } from '../../../model/PaintModel';
import { ACCENT, HOVER_BG, TEXT_MAIN } from '../../Common';
import { LinePreview } from '../../widgets/LinePreview';
import { FillPreview } from '../../widgets/FillPreview';

/** Outline option row with a width preview. */
@ComponentV2
export struct OutlineFlyoutRow {
  @Param lineWidth: number = 3;
  @Param selected: boolean = false;
  @Param onPick: (w: number) => void = (_w: number) => {};
  @Local private hov: boolean = false;

  private label(): string {
    return this.lineWidth <= 0 ? '无轮廓' : `${this.lineWidth}px`;
  }

  build() {
    Row() {
      Column()
        .width(3)
        .height(16)
        .borderRadius(2)
        .backgroundColor(this.selected ? ACCENT : Color.Transparent)
        .margin({ left: 6, right: 10 })
      Text(this.label())
        .fontSize($r('app.float.paint_font_body'))
        .fontColor(TEXT_MAIN)
        .constraintSize({ minWidth: 62 })
        .textAlign(TextAlign.Start)
      Blank()
      LinePreview({ lineWidth: this.lineWidth })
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
    .onClick(() => this.onPick(this.lineWidth))
  }
}

/** Fill option row with a fill preview. */
@ComponentV2
export struct FillFlyoutRow {
  @Param item: ShapeFillItem = SHAPE_FILL_ITEMS[0];
  @Param selected: boolean = false;
  @Param onPick: (mode: string) => void = (_mode: string) => {};
  @Local private hov: boolean = false;

  build() {
    Row() {
      Column()
        .width(3)
        .height(16)
        .borderRadius(2)
        .backgroundColor(this.selected ? ACCENT : Color.Transparent)
        .margin({ left: 6, right: 10 })
      Text(this.item.label)
        .fontSize($r('app.float.paint_font_body'))
        .fontColor(TEXT_MAIN)
        .constraintSize({ minWidth: 62 })
        .textAlign(TextAlign.Start)
      Blank()
      FillPreview({ mode: this.item.mode })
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
    .onClick(() => this.onPick(this.item.mode))
  }
}

/** Fill brush size option row. */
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
      Text(`${this.strokeSize}px`)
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
