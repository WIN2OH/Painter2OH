/**
 * 退出保存提示（原版画图关闭时的「是否保存更改」对话框）：
 * 标题「画图」，内容「是否将更改保存到“xxx”？」，按钮 保存 / 不保存 / 取消。
 * 复用 DialogFrame 组件（标题区/内容区/底栏按钮区）。
 */
import { common } from '@kit.AbilityKit';
import { paint } from '../model/PaintModel';
import { documentBaseName } from '../engine/export/DocName';
import { saveImage } from '../engine/export/ImageSaver';
import { TEXT_MAIN } from './Common';
import { DialogFrame } from './widgets/DialogFrame';
import { PaintButton } from './widgets/PaintButton';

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
    PaintButton({
      label: '保存',
      primary: true,
      weight: 1,
      onTap: () => {
        this.saveThenExit();
      }
    })
    PaintButton({
      label: '不保存',
      weight: 1,
      onTap: () => {
        this.exitNow();
      }
    })
    PaintButton({
      label: '取消',
      weight: 1,
      onTap: () => {
        paint.exitPromptOpen = false;
      }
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
