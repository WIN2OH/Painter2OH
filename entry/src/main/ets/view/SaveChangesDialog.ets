/**
 * 退出保存提示（原版画图关闭时的「是否保存更改」对话框）：
 * 标题「画图」，内容「是否将更改保存到“xxx”？」，按钮 保存 / 不保存 / 取消。
 * 复用 DialogFrame 组件（标题区/内容区/底栏按钮区）。
 */
import { common } from '@kit.AbilityKit';
import { paint } from '../model/PaintModel';
import { documentBaseName } from '../engine/export/DocName';
import { saveImage } from '../engine/export/ImageSaver';
import { ACCENT, TEXT_MAIN } from './Common';
import { DialogFrame } from './widgets/DialogFrame';

@ComponentV2
export struct SaveChangesDialog {
  @Local private acting: boolean = false;

  private exitNow(): void {
    const context = getContext(this) as common.UIAbilityContext;
    context.terminateSelf();
  }

  private async saveThenExit(): Promise<void> {
    if (this.acting) {
      return;
    }
    this.acting = true;
    const context = getContext(this) as common.UIAbilityContext;
    const ui = this.getUIContext();
    paint.exitPromptOpen = false;
    const ok = await saveImage(context, ui, false);
    this.acting = false;
    if (ok) {
      context.terminateSelf();
    }
  }

  @Builder
  private dialogContent() {
    Text(`"${documentBaseName()}"中有未保存的更改。`)
      .fontSize(14)
      .fontColor(TEXT_MAIN)
      .width('100%')
      .lineHeight(22)
  }

  @Builder
  private dialogFooter() {
    Button('保存')
      .layoutWeight(1)
      .height(32)
      .fontSize(14)
      .fontColor(Color.White)
      .backgroundColor(ACCENT)
      .borderRadius(4)
      .onClick(() => {
        this.saveThenExit();
      })
    Button('不保存')
      .layoutWeight(1)
      .height(32)
      .fontSize(14)
      .fontColor(TEXT_MAIN)
      .backgroundColor($r('app.color.paint_surface_white'))
      .border({ width: 1, color: $r('app.color.paint_input_border') })
      .borderRadius(4)
      .onClick(() => {
        this.exitNow();
      })
    Button('取消')
      .layoutWeight(1)
      .height(32)
      .fontSize(14)
      .fontColor(TEXT_MAIN)
      .backgroundColor($r('app.color.paint_surface_white'))
      .border({ width: 1, color: $r('app.color.paint_input_border') })
      .borderRadius(4)
      .onClick(() => {
        paint.exitPromptOpen = false;
      })
  }

  build() {
    DialogFrame({
      title: '是否要保存?',
      cardWidth: 320,
      contentBuilder: (): void => {
        this.dialogContent()
      },
      footerBuilder: (): void => {
        this.dialogFooter()
      }
    })
  }
}
