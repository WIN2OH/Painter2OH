import { layers } from '../../engine/layers/LayerState';
import { LayerActions } from '../../engine/layers/LayerActions';

const LAYER_BACKGROUND_COLORS: string[] = [
  '#FFFFFF', '#F3F3F3', '#D9EAF7', '#DDEBD7', '#FFF0CC', '#F5D9D7',
  '#D8D8D8', '#A6A6A6', '#87B7D8', '#8DBB83', '#E9BC63', '#D48B84',
  '#000000', '#404040', '#1F4E79', '#375623', '#806000', '#843C0C'
];

@ComponentV2
export struct BackgroundColorDialog {
  @Param onClose: () => void = () => {};

  build() {
    Stack() {
      Column()
        .width('100%')
        .height('100%')
        .backgroundColor($r('app.color.fluent_smoke'))
        .onClick(() => this.onClose())
      Column({ space: 14 }) {
        Row() {
          Text('背景颜色')
            .fontSize(18)
            .fontColor($r('app.color.paint_text_main'))
          Blank()
          Text('×')
            .fontSize(20)
            .fontColor($r('app.color.paint_text_secondary'))
            .onClick(() => this.onClose())
        }
        .width('100%')
        Text('选择画布背景颜色')
          .fontSize(14)
          .fontColor($r('app.color.paint_text_secondary'))
          .width('100%')
        Grid() {
          ForEach(LAYER_BACKGROUND_COLORS, (color: string) => {
            GridItem() {
              Stack() {
                Column()
                  .width(30)
                  .height(30)
                  .backgroundColor(color)
                  .borderRadius($r('app.float.paint_radius_control'))
                  .border({ width: layers.background === color ? 2 : 1, color: layers.background === color ? $r('app.color.paint_accent') : $r('app.color.fluent_control_stroke_secondary') })
                if (layers.background === color) {
                  Text('✓')
                    .fontSize(14)
                    .fontColor(color === '#FFFFFF' || color === '#F3F3F3' ? $r('app.color.paint_text_main') : $r('app.color.fluent_text_on_accent'))
                }
              }
              .width(40)
              .height(40)
              .onClick(() => {
                LayerActions.setBackground(color);
                this.onClose();
              })
            }
          }, (color: string) => color)
        }
        .columnsTemplate('repeat(6, 1fr)')
        .rowsGap(2)
        .width('100%')
        .height(132)
        Row({ space: 8 }) {
          Column()
            .width(22)
            .height(22)
            .backgroundColor(Color.Transparent)
            .border({ width: 1, color: $r('app.color.fluent_control_stroke_secondary') })
          Text('透明背景')
            .fontSize(14)
            .fontColor($r('app.color.paint_text_main'))
          Blank()
        }
        .width('100%')
        .height(36)
        .onClick(() => {
          LayerActions.toggleBackground();
          this.onClose();
        })
      }
      .width(300)
      .padding(20)
      .backgroundColor($r('app.color.fluent_solid_bg_quarternary'))
      .borderRadius($r('app.float.paint_radius_card'))
      .shadow({ radius: 18, color: $r('app.color.paint_popup_shadow'), offsetY: 4 })
      .align(Alignment.Center)
    }
    .width('100%')
    .height('100%')
  }
}
