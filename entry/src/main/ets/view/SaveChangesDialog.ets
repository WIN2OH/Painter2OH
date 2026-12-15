/**
 * 保存提示对话框（原版画图「是否要保存?」ContentDialog，退出/新建/打开共用）：
 * 标题「是否要保存?」，内容 `"xxx"中有未保存的更改。`，按钮 保存 / 不保存 / 取消。
 * 通过（保存成功或不保存）后执行 paint.savePromptAction 记录的待办动作：
 * 'exit' 退出应用 | 'new' 新建文档 | 'open' 拉起打开图片选择器；取消则只关对话框。
 * 复用 DialogFrame 组件（标题区/内容区/底栏按钮区）。
 */
import { common } from '@kit.AbilityKit';
import { UIContext } from '@kit.ArkUI';
import { paint } from '../model/PaintModel';
import { documentBaseName } from '../engine/export/DocName';
import { saveImage } from '../engine/export/ImageSaver';
import { newImageDocument, openImageDocument } from '../engine/image/ImageDocument';
import { TEXT_MAIN, hostContextOf } from './Common';
import { DialogFrame } from './widgets/DialogFrame';
import { PaintButton } from './widgets/PaintButton';

@ComponentV2
export struct SaveChangesDialog {
  @Local private acting: boolean = false;

  /** 关闭对话框并执行待办动作（context/ui 由调用方在组件仍挂载时先取好，异步续行后组件可能已摘除） */
  private performPending(context: common.UIAbilityContext, ui: UIContext): void {
    const action = paint.savePromptAction;
    paint.savePromptOpen = false;
    paint.savePromptAction = 'exit';
    if (action === 'new') {
      newImageDocument(context);
      return;
    }
    if (action === 'open') {
      openImageDocument(context, ui).catch(() => {
      });
      return;
    }
    try {
      context.terminateSelf();
    } catch (e) {
    }
  }

  /** 保存成功后继续待办动作；保存取消/失败则留在当前文档（与原版一致） */
  private async saveThenContinue(): Promise<void> {
    if (this.acting) {
      return;
    }
    const context = hostContextOf(this);
    if (context === null) {
      return;
    }
    this.acting = true;
    const ui = this.getUIContext();
    paint.savePromptOpen = false;
    saveImage(context, ui, false).then((ok: boolean) => {
      this.acting = false;
      if (ok) {
        this.performPending(context, ui);
      }
    }).catch(() => {
      this.acting = false;
    });
  }

  @Builder
  private dialogContent() {
    Text(`"${documentBaseName()}"中有未保存的更改。`)
      .fontSize($r('app.float.paint_font_body'))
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
        this.saveThenContinue();
      }
    })
    PaintButton({
      label: '不保存',
      weight: 1,
      onTap: () => {
        const c = hostContextOf(this);
        if (c !== null) {
          this.performPending(c, this.getUIContext());
        }
      }
    })
    PaintButton({
      label: '取消',
      weight: 1,
      onTap: () => {
        paint.savePromptOpen = false;
        paint.savePromptAction = 'exit';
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
