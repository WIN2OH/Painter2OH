/** 最近更新介绍页：命令栏喇叭按钮打开的应用内更新说明。 */
import { paint } from '../model/PaintModel';
import { ACCENT, TEXT_MAIN, TEXT_SUB } from './Common';
import { PaintButton } from './widgets/PaintButton';
import { layers } from '../engine/layers/LayerState';
import { enterBlurClear } from '../engine/selection/SelectionCommands';

@ComponentV2
export struct RecentUpdatesPage {
  @Local private selected: number = 0;

  private select(index: number): void {
    this.selected = index;
  }

  private tryFeature(): void {
    paint.recentUpdatesOpen = false;
    if (this.selected === 1) {
      enterBlurClear();
    } else if (this.selected === 2) {
      layers.open = true;
    }
  }

  @Builder
  private navItem(index: number, title: string, subtitle: string) {
    Row() {
      if (this.selected === index) {
        Column().width(4).height(32).backgroundColor(ACCENT).borderRadius(2)
      } else {
        Blank().width(4)
      }
      Column() {
        Text(title).fontSize(16).fontWeight(FontWeight.Medium).fontColor(TEXT_MAIN)
        Text(subtitle).fontSize(13).fontColor(TEXT_SUB).margin({ top: 6 }).maxLines(2)
      }
      .alignItems(HorizontalAlign.Start)
      .margin({ left: 24 })
      Blank()
    }
    .width('100%')
    .padding({ left: 0, right: 12, top: 12, bottom: 12 })
    .borderRadius($r('app.float.paint_radius_control'))
    .backgroundColor(this.selected === index ? $r('app.color.fluent_subtle_fill_secondary') : Color.Transparent)
    .onClick(() => this.select(index))
  }

  @Builder
  private hero() {
    if (this.selected === 0) {
      Image($r('app.media.paint_update_welcome'))
        .width('100%').aspectRatio(708 / 398).objectFit(ImageFit.Contain).draggable(false)
    } else if (this.selected === 1) {
      Image($r('app.media.paint_update_generative_erase'))
        .width('100%').aspectRatio(708 / 398).objectFit(ImageFit.Contain).draggable(false)
    } else {
      Image($r('app.media.paint_update_layers'))
        .width('100%').aspectRatio(708 / 398).objectFit(ImageFit.Contain).draggable(false)
    }
  }

  @Builder
  private detail() {
    Column() {
      this.hero()
      Column({ space: 10 }) {
        if (this.selected === 0) {
          Text('认识新的创意合作伙伴').fontSize(22).fontWeight(FontWeight.Medium).fontColor(TEXT_MAIN)
          Text('你熟悉的“画图”现在配备了新的创意工具，帮助你像专业人士一样编辑图像，并像有远见的人一样创作艺术。')
            .fontSize(15).fontColor(TEXT_MAIN).lineHeight(24).maxLines(3)
        } else if (this.selected === 1) {
          Text('生成式清除').fontSize(22).fontWeight(FontWeight.Medium).fontColor(TEXT_MAIN)
          Text('使用生成式清除，轻松删除画布中不需要的内容，保留自然、干净的背景。')
            .fontSize(15).fontColor(TEXT_MAIN).lineHeight(24).maxLines(3)
        } else {
          Text('层').fontSize(22).fontWeight(FontWeight.Medium).fontColor(TEXT_MAIN)
          Text('使用图层创建并另存为可编辑项目，让复杂的作品更容易组织和继续编辑。')
            .fontSize(15).fontColor(TEXT_MAIN).lineHeight(24).maxLines(3)
        }
      }
      .width('100%').padding(24)
      .alignItems(HorizontalAlign.Start)
    }
    .width('100%')
  }

  build() {
    Stack() {
      // 不使用全屏背景遮罩，保持主画布和工具栏原有亮度。
      Column().width('100%').height('100%').backgroundColor(Color.Transparent)
      Column() {
        Row() {
          Text('探索全新画图').fontSize(26).fontColor(TEXT_MAIN).fontWeight(FontWeight.Medium)
          Blank()
          Text('×').fontSize(28).fontColor(TEXT_SUB).width(36).height(36).textAlign(TextAlign.Center)
            .onClick(() => { paint.recentUpdatesOpen = false; })
        }
        .width('100%').height(62).padding({ left: 30, right: 18 }).alignItems(VerticalAlign.Center)
        Row({ space: 12 }) {
          Column({ space: 8 }) {
            this.navItem(0, '认识新的创意合作伙伴', '使用 AI 驱动的工具增强创作力')
            this.navItem(1, '生成式清除', '删除带有背景填充的对象')
            this.navItem(2, '层', '使用图层创建并另存为可编辑项目')
            Blank()
          }
          .width('34%').height('100%').padding({ left: 12, right: 4, top: 10, bottom: 10 })
          Column() {
            Scroll() {
              this.detail()
            }.width('100%').layoutWeight(1).align(Alignment.Top).scrollBar(BarState.Auto)
            if (this.selected !== 0) {
              Row() {
                Blank()
                PaintButton({ label: '试试看', primary: true, btnWidth: 66, onTap: () => this.tryFeature() })
              }.width('100%').padding({ right: 12, bottom: 12 })
            }
          }
          .layoutWeight(1).height('100%').backgroundColor($r('app.color.fluent_solid_bg_tertiary'))
          .border({ width: 1, color: $r('app.color.fluent_divider_stroke') })
          .borderRadius($r('app.float.paint_radius_card')).clip(true)
        }
        .layoutWeight(1).padding({ left: 10, right: 16, bottom: 16 })
      }
      .width('96%').height('94%').constraintSize({ maxWidth: 900, maxHeight: 620 })
      .backgroundColor($r('app.color.fluent_solid_bg_base')).borderRadius($r('app.float.paint_radius_card'))
      .shadow({ radius: 24, color: '#55000000', offsetY: 8 })
    }
    .width('100%').height('100%').align(Alignment.Center)
    .onClick(() => {})
  }
}
