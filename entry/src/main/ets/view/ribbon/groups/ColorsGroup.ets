/**
 * 颜色组：折叠(L4+)时单项下拉；展开为颜色1/2 + 三行调色板 + 编辑颜色
 */
import { paint, PALETTE_ROW1, PALETTE_ROW2, PALETTE_ROW3 } from '../../../model/PaintModel';
import { DropButton, GroupCaption } from '../../Common';
import { CollapsedItem } from '../CollapsedItem';

@ComponentV2
export struct ColorsGroup {
  @Param collapsed: number = 0;

  build() {
    if (this.collapsed >= 4) {
      Column() {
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
            .backgroundColor(paint.activeColor === 1 ? '#0067C0' : Color.Transparent)
            .border({ width: 1, color: paint.activeColor === 1 ? '#0067C0' : '#33000000' })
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
            .backgroundColor(paint.activeColor === 2 ? '#0067C0' : Color.Transparent)
            .border({ width: 1, color: paint.activeColor === 2 ? '#0067C0' : '#33000000' })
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
                    .fill('#28000000')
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
                })
              })
            }
            Row({ space: 3 }) {
              ForEach(PALETTE_ROW2, (c: string) => {
                Stack() {
                  Circle()
                    .width(19)
                    .height(19)
                    .fill('#28000000')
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
                })
              })
            }
            Row({ space: 3 }) {
              ForEach(PALETTE_ROW3, (c: string, idx: number) => {
                Stack() {
                  Circle()
                    .width(19)
                    .height(19)
                    .fill('#28000000')
                  Circle()
                    .width(17)
                    .height(17)
                    .fill(c !== '' ? c : '#FFFFFF')
                }
                .onClick(() => {
                  if (paint.activeColor === 1) {
                    PALETTE_ROW3[idx] = paint.color1;
                  } else {
                    PALETTE_ROW3[idx] = paint.color2;
                  }
                })
              })
            }
          }

          // 编辑颜色
          DropButton({
            icon: $r('app.media.paint_colors'),
            iconSize: 22,
            btnW: 36,
            btnH: 44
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
