/**
 * 命令栏：文件 / 编辑 / 查看（bindPopup 下拉菜单）+ 保存 / 共享 / 撤销 / 重做 … 反馈 / 设置
 */
import { paint } from '../model/PaintModel';
import { history } from '../engine/PaintCommand';
import { stepEditHistory } from '../engine/selection/SelectionCommands';
import { saveImage } from '../engine/export/ImageSaver';
import { shareImage } from '../engine/export/ImageSharer';
import { IconButton, TextMenuButton, VDivider, hostContextOf } from './Common';
import { FileMenuContent, EditMenuContent, ViewMenuContent } from './menubar/CommandMenus';

@ComponentV2
export struct PaintCommandBar {
  @Local private fileOpen: boolean = false;
  @Local private editOpen: boolean = false;
  @Local private viewOpen: boolean = false;
  @Local private toggleHover: boolean = false;

  /** 三菜单互斥：打开一个关闭其余 */
  private toggle(which: string): void {
    if (which === 'file') {
      this.fileOpen = !this.fileOpen;
      this.editOpen = false;
      this.viewOpen = false;
    } else if (which === 'edit') {
      this.editOpen = !this.editOpen;
      this.fileOpen = false;
      this.viewOpen = false;
    } else {
      this.viewOpen = !this.viewOpen;
      this.fileOpen = false;
      this.editOpen = false;
    }
  }

  /** 命令栏快捷图标：保存（保存）/ 共享（系统分享面板） */
  private doSave(): void {
    const context = hostContextOf(this);
    if (context !== null) {
      saveImage(context, this.getUIContext(), false).catch(() => {
      });
    }
  }

  private doShare(): void {
    const context = hostContextOf(this);
    if (context !== null) {
      shareImage(context, this.getUIContext()).catch(() => {
      });
    }
  }

  @Builder
  private fileMenuContent() {
    FileMenuContent({ onAction: () => { this.fileOpen = false; } })
  }

  @Builder
  private editMenuContent() {
    EditMenuContent({ onAction: () => { this.editOpen = false; } })
  }

  @Builder
  private viewMenuContent() {
    ViewMenuContent({ onAction: () => { this.viewOpen = false; } })
  }

  build() {
    Row() {
      TextMenuButton({ label: '文件', onTap: () => this.toggle('file') })
        .bindPopup(this.fileOpen, {
          builder: this.fileMenuContent,
          placement: Placement.Bottom,
          radius:8,
          popupColor: Color.Transparent,
          backgroundBlurStyle:BlurStyle.Thick,
          enableArrow: false,
          autoCancel: true,
          onStateChange: (e: PopupStateChangeParam) => {
            if (!e.isVisible) {
              this.fileOpen = false;
            }
          }
        })
      TextMenuButton({ label: '编辑', onTap: () => this.toggle('edit') })
        .bindPopup(this.editOpen, {
          builder: this.editMenuContent,
          placement: Placement.Bottom,
          radius:8,
          popupColor: Color.Transparent,
          backgroundBlurStyle:BlurStyle.Thick,
          enableArrow: false,
          autoCancel: true,
          showInSubWindow:true,
          offset:{x:40,y:0},
          onStateChange: (e: PopupStateChangeParam) => {
            if (!e.isVisible) {
              this.editOpen = false;
            }
          }
        })
      TextMenuButton({ label: '查看', onTap: () => this.toggle('view') })
        .bindPopup(this.viewOpen, {
          builder: this.viewMenuContent,
          placement: Placement.Bottom,
          radius:8,
          popupColor: Color.Transparent,
          backgroundBlurStyle:BlurStyle.Thick,
          enableArrow: false,
          autoCancel: true,
          showInSubWindow:true,
          offset:{x:80,y:0},
          onStateChange: (e: PopupStateChangeParam) => {
            if (!e.isVisible) {
              this.viewOpen = false;
            }
          }
        })

      VDivider({ lineHeight: 22 }).margin({ left: 10, right: 4 })

      IconButton({ icon: $r('app.media.paint_save'), iconSize: 18, btnW: 34, btnH: 32, onTap: () => this.doSave() })
      IconButton({ icon: $r('app.media.paint_share'), iconSize: 18, btnW: 34, btnH: 32, onTap: () => this.doShare() })
      IconButton({
        icon: $r('app.media.paint_undo'),
        iconSize: 18,
        btnW: 34,
        btnH: 32,
        disabled: !history.canUndo && !paint.selection.pastePending,
        onTap: () => stepEditHistory(false)
      })
      IconButton({
        icon: $r('app.media.paint_redo'),
        iconSize: 18,
        btnW: 34,
        btnH: 32,
        disabled: !history.canRedo || paint.selection.pastePending,
        onTap: () => stepEditHistory(true)
      })

      if (paint.ribbonAutoHide) {
        VDivider({ lineHeight: 22 })
        Row({ space: 8 }) {
          Image(paint.ribbonFloating ? $r('app.media.paint_eye_off') : $r('app.media.paint_eye_on'))
            .width(16).height(16)
          if (paint.windowW >= 520) {
            Text(paint.ribbonFloating ? '隐藏工具栏' : '显示工具栏')
              .fontSize($r('app.float.paint_font_body')).fontColor($r('app.color.paint_text_main'))
          }
        }
        .height(30).padding({ left: 9, right: 9 })
        .borderRadius($r('app.float.paint_radius_control'))
        .borderWidth(1).borderColor($r('app.color.fluent_control_stroke_default'))
        .backgroundColor(this.toggleHover ? $r('app.color.fluent_control_fill_secondary') :
          $r('app.color.fluent_control_fill_default'))
        .accessibilityText(paint.ribbonFloating ? '隐藏工具栏' : '显示工具栏')
        .onHover((hover: boolean) => { this.toggleHover = hover; })
        .onClick(() => { paint.ribbonFloating = !paint.ribbonFloating; })
      }
      Blank()

       IconButton({
         icon: $r('app.media.paint_feedback'),
         iconSize: 18,
         btnW: 34,
         btnH: 32,
         onTap: () => { paint.recentUpdatesOpen = true; }
       })
       .bindTips('最近更新', { enableArrow: false })
      IconButton({
        icon: $r('app.media.paint_settings'),
        iconSize: 18,
        btnW: 34,
        btnH: 32,
        selected: paint.settingsOpen,
        onTap: () => { paint.settingsOpen = true; }
      })
    }
    .width('100%')
    .height(38)
    .padding({ left: 8, right: 8 })
    .backgroundColor(Color.Transparent)
    .alignItems(VerticalAlign.Center)
  }
}
