/**
 * 颜色组：折叠(L4+)时单项下拉；展开为颜色1/2 + 三行调色板 + 编辑颜色
 */
import { paint, PALETTE_ROW1, PALETTE_ROW2 } from '../../../model/PaintModel';
import { GroupCaption, IconButton } from '../../Common';
import { CollapsedItem } from '../CollapsedItem';
import { refreshTextPreview } from '../../../engine/tools/TextTool';

@ComponentV2
export struct ColorsGroup {
  @Param collapsed: number = 0;

  build() {
    if (this.collapsed >= 4) {
      Column() {
        Blank()
        CollapsedItem({
          icon: $r('app.media.paint_colors'),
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
            .backgroundColor(paint.activeColor === 1 ? $r('app.color.paint_accent') : Color.Transparent)
            .border({ width: 1, color: paint.activeColor === 1 ? $r('app.color.paint_accent') : $r('app.color.paint_color_border') })
            .onClick(() => {
              paint.activeColor = 1;
            })

            Stack() {
              Circle()
                .width(18)
                .height(18)
                .fill(paint.color2)
            }
            .width(24)
            .height(24)
            .borderRadius(12)
            .backgroundColor(paint.activeColor === 2 ? $r('app.color.paint_accent') : Color.Transparent)
            .border({ width: 1, color: paint.activeColor === 2 ? $r('app.color.paint_accent') : $r('app.color.paint_color_border') })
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
                    .fill($r('app.color.paint_color_well_empty'))
                  Circle()
                    .width(17)
                    .height(17)
                    .fill(c)
                }
                .onClick(() => {
                  if (paint.activeColor === 1) {
                    paint.color1 = c;
                  } else {
                    paint.color2 = c;
                  }
                  refreshTextPreview();
                })
              })
            }
            Row({ space: 3 }) {
              ForEach(PALETTE_ROW2, (c: string) => {
                Stack() {
                  Circle()
                    .width(19)
                    .height(19)
                    .fill($r('app.color.paint_color_well_empty'))
                  Circle()
                    .width(17)
                    .height(17)
                    .fill(c)
                }
                .onClick(() => {
                  if (paint.activeColor === 1) {
                    paint.color1 = c;
                  } else {
                    paint.color2 = c;
                  }
                  refreshTextPreview();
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
                      .fill($r('app.color.paint_color_well_empty'))
                    Circle()
                      .width(17)
                      .height(17)
                      .fill(c)
                  } else {
                    Circle()
                      .width(19)
                      .height(19)
                      .fill(Color.Transparent)
                      .stroke('#29000000')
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
                    refreshTextPreview();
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
