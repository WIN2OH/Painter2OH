import { paint } from '../../model/PaintModel';
import { Preview } from '../../engine/render/Preview';
import { MainCanvas } from '../../engine/render/MainCanvas';
import { BlurClearSession } from '../../engine/image/BlurClearSession';
import { PaintButton } from '../widgets/PaintButton';
@ComponentV2
export struct BlurClearToolbar {
  private applyBlurClear(): void {
    BlurClearSession.apply().then((ok: boolean) => {
      if (ok) {
        Preview.clear();
        MainCanvas.refresh();
      } else {
        try {
          this.getUIContext().getPromptAction().showToast({ message: '请先涂抹清除区域。', duration: 2000 });
        } catch (e) { }
      }
    }).catch(() => { });
  }

  build() {
    Flex({direction: FlexDirection.Column }) {
      Flex() {
        Blank()
          .hitTestBehavior(HitTestMode.Transparent)
        Flex({
          direction: FlexDirection.Row,
          alignItems: ItemAlign.Center
        }) {
          Row({ space: 0 }) {
            PaintButton({
              icon: true,
              iconImg: $r('app.media.Paint_Fluent_Icons_Regular_Add_To'),
              TabStyle: true,
              TabActive: !paint.blurClearSubtract,
              TransparentMode: paint.blurClearSubtract,
              weight: 1,
              onTap: () => {
                paint.blurClearSubtract = false;
                Preview.render();
              }
            })
            PaintButton({
              icon: true,
              iconImg: $r('app.media.Paint_Fluent_Icons_Regular_Remove_From'),
              TabStyle: true,
              TabActive: paint.blurClearSubtract,
              TransparentMode: !paint.blurClearSubtract,
              weight: 1,
              onTap: () => {
                paint.blurClearSubtract = true;
                Preview.render();
              }
            })
          }
          .width(100)
          .borderRadius(4)
          .borderWidth(1)
          .borderColor($r('app.color.fluent_control_stroke_secondary'))
          .backgroundColor($r('app.color.fluent_control_alt_fill_secondary'))
          Text(paint.blurClearSubtract ? '减少要清除的区域' : '绘制要擦除的区域').fontSize(16).fontColor($r('app.color.paint_text_main')).margin({ left: 2, right: 8 })
          PaintButton({
            label:'应用',
            primary: true,
            btnWidth:70,
            disabled: !paint.blurClearHasMask,
            onTap: () => {
              this.applyBlurClear();
            }
          })
        }
        .width('auto')
        .padding({ left: 8, right: 8, top: 8, bottom: 8 })
        .backgroundColor($r('app.color.fluent_solid_bg_tertiary'))
        .borderRadius(10)
        .shadow({ radius: 10, color: $r('app.color.paint_popup_shadow'), offsetY: 3 })
        .zIndex(10)
        Blank()
          .hitTestBehavior(HitTestMode.Transparent)
      }
      .hitTestBehavior(HitTestMode.Transparent)
      Blank()
        .hitTestBehavior(HitTestMode.Transparent)
    }
    .hitTestBehavior(HitTestMode.Transparent)
  }
}
