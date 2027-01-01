/**
 * 颜色组：折叠(L4+)时单项下拉（点击弹出调色板浮层）；展开为颜色1/2 + 三行调色板 + 编辑颜色
 */
import { paint } from '../../../model/PaintModel';
import { PALETTE_ROW1, PALETTE_ROW2 } from '../../../model/ColorPalette';
import { GroupCaption, IconButton } from '../../Common';
import { CollapsedItem } from '../CollapsedItem';
import { refreshTextPreview } from '../../../engine/tools/TextTool';
import { shapeTool } from '../../../engine/tools/AllTools';

/** 调色板色块（浮层内用；带当前活动色描边的选中环） */
@ComponentV2
struct ColorWell {
  @Param color: string = '';
  @Param onPick: (c: string) => void = (_c: string) => {};

  build() {
    Stack() {
      if (this.color !== '') {
        Circle()
          .width(18)
          .height(18)
          .fill($r('app.color.paint_color_well_ring'))
        Circle()
          .width(17)
          .height(17)
          .fill(this.color)
      } else {
        Circle()
          .width(18)
          .height(18)
          .fill(Color.Transparent)
          .stroke($r('app.color.paint_color_well_ring'))
          .strokeWidth(1)
      }
    }
    .width(20)
    .height(20)
    .onClick(() => this.onPick(this.color))
  }
}

@ComponentV2
export struct ColorsGroup {
  @Param collapsed: number = 0;
  /** 折叠态调色板浮层开关 */
  @Local private colorsPopup: boolean = false;

  private refreshTextAndShape(): void {
    refreshTextPreview();
    shapeTool.edit.applyStyle();
  }

  private pickColor(c: string): void {
    if (c === '') {
      return;
    }
    if (paint.activeColor === 1) {
      paint.color1 = c;
    } else {
      paint.color2 = c;
    }
    this.refreshTextAndShape();
    this.colorsPopup = false;
  }

  @Builder
  private paletteFlyoutContent() {
    Column() {
      Row({ space: 8 }) {
        // 前景色 / 背景色（尺寸、描边与展开态完全一致）
        Column({ space: 6 }) {
          Stack() {
            Circle()
              .width(24)
              .height(24)
              .fill(paint.color1)
          }
          .width(30)
          .height(30)
          .borderRadius(15)
          .backgroundColor(Color.Transparent)
          .border({ width: 2, color: paint.activeColor === 1 ? $r('app.color.paint_accent') : $r('app.color.paint_color_border') })
          .onClick(() => {
            paint.activeColor = 1;
          })

          Stack() {
            Circle()
              .width(24)
              .height(24)
              .fill(paint.color2)
          }
          .width(30)
          .height(30)
          .borderRadius(15)
          .backgroundColor(Color.Transparent)
          .border({ width: 2, color: paint.activeColor === 2 ? $r('app.color.paint_accent') : $r('app.color.paint_color_border') })
          .onClick(() => {
            paint.activeColor = 2;
          })
        }

        Column({ space: 6 }) {
          Row({ space: 6 }) {
            ForEach(PALETTE_ROW1, (c: string) => {
              ColorWell({
                color: c,
                onPick: (picked: string): void => this.pickColor(picked)
              })
            })
          }
          Row({ space: 6 }) {
            ForEach(PALETTE_ROW2, (c: string) => {
              ColorWell({
                color: c,
                onPick: (picked: string): void => this.pickColor(picked)
              })
            })
          }
          // 第三行与第二行同列、同间距（6vp），不再单独拆成一行
          Row({ space: 6 }) {
            ForEach(paint.customPalette, (c: string, idx: number) => {
              ColorWell({
                color: c,
                onPick: (picked: string): void => this.pickColor(picked)
              })
            }, (c: string, idx: number) => idx.toString() + '_' + c)
          }
        }

        // 编辑颜色（与展开态同图标：色轮 + 加号）；相对前两行色板垂直居中
        Column() {
          IconButton({
            icon: $r('app.media.paint_edit_colors'),
            iconSize: 26,
            btnW: 40,
            btnH: 40,
            onTap: () => {
              this.colorsPopup = false;
              paint.editColorsTarget = 'colors';
              paint.editColorsOpen = true;
            }
          })
        }
        .height(46)
        .justifyContent(FlexAlign.Center)
      }
      .alignItems(VerticalAlign.Top)

      GroupCaption({ label: '颜色' })
    }
    .width(352)
    .padding({ top: 8, left: 6, right: 6, bottom: 6 })
  }

  build() {
    if (this.collapsed >= 4) {
      Column() {
        Blank()
        Stack() {
          CollapsedItem({
            icon: $r('app.media.paint_colors'),
            onTap: () => {
              this.colorsPopup = !this.colorsPopup;
            }
          })
        }
        .bindPopup(this.colorsPopup, {
          builder: this.paletteFlyoutContent,
          placement: Placement.Bottom,
          popupColor: $r('app.color.fluent_solid_bg_tertiary'),
          backgroundBlurStyle:BlurStyle.NONE,
          radius: 8,
          enableArrow: false,
          autoCancel: true,
          onStateChange: (e: PopupStateChangeParam) => {
            if (!e.isVisible) {
              this.colorsPopup = false;
            }
          }
        })
        Blank()
        GroupCaption({ label: '颜色' })
      }
      .height('100%')
    } else {
      Column() {
        Row({ space: 8 }) {
          // 颜色1 / 颜色2
          Column({ space: 6 }) {
            Stack() {
              Circle()
                .width(24)
                .height(24)
                .fill(paint.color1)
            }
            .width(30)
            .height(30)
            .borderRadius(15)
            .backgroundColor(Color.Transparent)
            .border({ width: 2, color: paint.activeColor === 1 ? $r('app.color.paint_accent') : $r('app.color.paint_color_border') })
            .onClick(() => {
              paint.activeColor = 1;
            })

            Stack() {
              Circle()
                .width(24)
                .height(24)
                .fill(paint.color2)
            }
            .width(30)
            .height(30)
            .borderRadius(15)
            .backgroundColor(Color.Transparent)
            .border({ width: 2, color: paint.activeColor === 2 ? $r('app.color.paint_accent') : $r('app.color.paint_color_border') })
            .onClick(() => {
              paint.activeColor = 2;
            })
          }
          .margin({ top: 2 })

          // 三行调色板（外圈描边 + 内圆纯色；第 3 行为空槽，点击吸附当前编辑色）
          Column({ space: 2 }) {
            Row({ space: 3 }) {
              ForEach(PALETTE_ROW1, (c: string) => {
                Stack() {
                  Circle()
                    .width(19)
                    .height(19)
                    .fill($r('app.color.paint_color_well_ring'))
                  Circle()
                    .width(18)
                    .height(18)
                    .fill(c)
                }
                .onClick(() => {
                  if (paint.activeColor === 1) {
                    paint.color1 = c;
                  } else {
                    paint.color2 = c;
                  }
                  this.refreshTextAndShape();
                })
              })
            }
            Row({ space: 3 }) {
              ForEach(PALETTE_ROW2, (c: string) => {
                Stack() {
                  Circle()
                    .width(19)
                    .height(19)
                    .fill($r('app.color.paint_color_well_ring'))
                  Circle()
                    .width(18)
                    .height(18)
                    .fill(c)
                }
                .onClick(() => {
                  if (paint.activeColor === 1) {
                    paint.color1 = c;
                  } else {
                    paint.color2 = c;
                  }
                  this.refreshTextAndShape();
                })
              })
            }
            Row({ space: 3 }) {
              // 第 3 行 = 调色板自定义行（与「编辑颜色」对话框添加的颜色联动）
              // 空槽：透明底 + 细描边圈（不填充白色），点击不写入当前色
              ForEach(paint.customPalette, (c: string, idx: number) => {
                Stack() {
                  if (c !== '') {
                    Circle()
                      .width(19)
                      .height(19)
                      .fill($r('app.color.paint_color_well_ring'))
                    Circle()
                      .width(18)
                      .height(18)
                      .fill(c)
                  } else {
                    Circle()
                      .width(19)
                      .height(19)
                      .fill(Color.Transparent)
                      .stroke($r('app.color.paint_color_well_ring'))
                      .strokeWidth(1)
                  }
                }
                .onClick(() => {
                  if (c !== '') {
                    if (paint.activeColor === 1) {
                      paint.color1 = c;
                    } else {
                      paint.color2 = c;
                    }
                    this.refreshTextAndShape();
                  }
                })
              }, (c: string, idx: number) => idx.toString() + '_' + c)
            }
          }

          // 编辑颜色（原版图标 = ColorPicker.scale-200：色轮 + 加号）
          IconButton({
            icon: $r('app.media.paint_edit_colors'),
            iconSize: 26,
            btnW: 40,
            btnH: 40,
            onTap: () => {
              paint.editColorsTarget = 'colors';
              paint.editColorsOpen = true;
            }
          })
        }
        .alignItems(VerticalAlign.Center)
        .padding({ top: 4 })

        Blank()
        GroupCaption({ label: '颜色' })
      }
      .height('100%')
    }
  }
}
