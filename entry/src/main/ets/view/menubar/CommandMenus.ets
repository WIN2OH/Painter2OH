/**
 * 命令栏三个下拉菜单内容（文件 / 编辑 / 查看），几何与项序对齐原版 dump（UI_Dump\文件菜单.txt 等）
 * 可用项接真实逻辑；未实现项 disabled 置灰（与原版"设置为桌面背景"同语义）。
 * onAction：任一可用项点击后由 PaintCommandBar 关闭主菜单。
 */
import { common } from '@kit.AbilityKit';
import { SelectionClipboard } from '../../engine/selection/SelectionClipboard';
import { paint } from '../../model/PaintModel';
import { importImageToCanvas, requestNewDocument, requestOpenDocument } from '../../engine/image/ImageDocument';
import { saveImage } from '../../engine/export/ImageSaver';
import { ImageExportFormat } from '../../engine/export/ImageExportFormat';
import { shareImage } from '../../engine/export/ImageSharer';
import { AppWindow } from '../../engine/window/AppWindow';
import { MainCanvas } from '../../engine/render/MainCanvas';
import { MenuRow, MenuCheckRow, MenuSep } from './MenuRows';
import { hostContextOf } from '../Common';

/** 文件菜单（12 项 + 4 分隔线，顺序与原版一致） */
@ComponentV2
export struct FileMenuContent {
  @Param onAction: () => void = () => {};

  private doNew(): void {
    this.onAction();
    const context = hostContextOf(this);
    if (context !== null) {
      requestNewDocument(context);
    }
  }

  private doExit(): void {
    this.onAction();
    // 有未保存修改：先弹保存提示，保存/放弃后再退出
    if (paint.document.modified || paint.selection.pastePending) {
      paint.savePromptAction = 'exit';
      paint.savePromptOpen = true;
      return;
    }
    const context = hostContextOf(this);
    if (context !== null) {
      try {
        context.terminateSelf();
      } catch (e) {
      }
    }
  }

  /** 关闭菜单后请求打开（有未保存修改先弹保存提示，通过后拉起系统图片选择器） */
  private doOpen(): void {
    this.onAction();
    const context = hostContextOf(this);
    if (context !== null) {
      requestOpenDocument(context, this.getUIContext());
    }
  }

  private doImport(): void {
    this.onAction();
    const context = hostContextOf(this);
    if (context !== null) {
      importImageToCanvas(context, this.getUIContext()).catch(() => {
      });
    }
  }

  private doSave(saveAs: boolean, format?: ImageExportFormat | 'other'): void {
    const ui = this.getUIContext();
    this.onAction();
    const context = hostContextOf(this);
    if (context !== null) {
      saveImage(context, ui, saveAs, format).catch(() => {
      });
    }
  }

  private doShare(): void {
    const ui = this.getUIContext();
    this.onAction();
    const context = hostContextOf(this);
    if (context !== null) {
      shareImage(context, ui).catch(() => {
      });
    }
  }

  build() {
    Column() {
      MenuRow({ icon: $r('app.media.paint_new'), label: '新建', shortcut: 'Ctrl+N', onTap: () => this.doNew() })
      MenuRow({ icon: $r('app.media.paint_open'), label: '打开', shortcut: 'Ctrl+O', onTap: () => this.doOpen() })
      MenuRow({ icon: $r('app.media.paint_import'), label: '导入到画布', onTap: () => this.doImport() })
      MenuRow({ icon: $r('app.media.paint_open'), label: '最近使用的文件', hasSub: true, disabled: true })
      MenuRow({ icon: $r('app.media.paint_save'), label: '保存', shortcut: 'Ctrl+S', onTap: () => this.doSave(false) })
      SaveAsRow({ onAction: () => this.onAction(), onSave: (format: ImageExportFormat | 'other') => {
        this.doSave(true, format);
      } })
      MenuRow({ icon: $r('app.media.paint_save_as'), label: '另存为项目', shortcut: 'Ctrl+Shift+S', disabled: true })
      MenuSep()
      MenuRow({ icon: $r('app.media.paint_print'), label: '打印', hasSub: true, disabled: true })
      MenuRow({ icon: $r('app.media.paint_share'), label: '共享', onTap: () => this.doShare() })
      MenuSep()
      MenuRow({ icon: $r('app.media.paint_desktop_bg'), label: '设置为桌面背景', hasSub: true, disabled: true })
      MenuSep()
      MenuRow({ icon: $r('app.media.paint_image_props'), label: '图像属性', shortcut: 'Ctrl+E',
        onTap: () => {
          paint.imagePropsOpen = true;
          this.onAction();
        } })
      MenuSep()
      MenuRow({ icon: $r('app.media.paint_exit'), label: '退出', onTap: () => this.doExit() })
    }
    .width(220)
    .padding(4)
  }
}

/** “另存为”格式子菜单：编码由 ImageSaver 按所选格式完成。 */
@ComponentV2
struct SaveAsContent {
  @Param onAction: () => void = () => {};
  @Param onSave: (format: ImageExportFormat | 'other') => void = (_format: ImageExportFormat | 'other') => {};

  private pick(format: ImageExportFormat | 'other'): void {
    this.onSave(format);
    this.onAction();
  }

  build() {
    Column() {
      MenuRow({ label: 'PNG 图片', onTap: () => this.pick('png') })
      MenuRow({ label: 'JPEG 图片', onTap: () => this.pick('jpeg') })
      MenuRow({ label: 'BMP 图片', onTap: () => this.pick('bmp') })
      MenuRow({ label: 'GIF 图片', onTap: () => this.pick('gif') })
      MenuRow({ label: '其他格式', onTap: () => this.pick('other') })
    }
    .width(160)
    .padding(4)
  }
}

@ComponentV2
struct SaveAsRow {
  @Param onAction: () => void = () => {};
  @Param onSave: (format: ImageExportFormat | 'other') => void = (_format: ImageExportFormat | 'other') => {};
  @Local private subOpen: boolean = false;

  @Builder
  private saveAsSub() {
    SaveAsContent({ onAction: () => { this.subOpen = false; this.onAction(); }, onSave: this.onSave })
  }

  build() {
    MenuRow({
      icon: $r('app.media.paint_save_as'),
      label: '另存为',
      hasSub: true,
      onTap: () => { this.subOpen = !this.subOpen; }
    })
      .bindPopup(this.subOpen, {
        builder: this.saveAsSub,
        placement: Placement.Right,
        popupColor: $r('app.color.paint_surface_white'),
        enableArrow: false,
        autoCancel: true,
        onStateChange: (e: PopupStateChangeParam) => {
          if (!e.isVisible) { this.subOpen = false; }
        }
      })
  }
}

/** 编辑菜单：剪切 / 复制 / 粘贴 接应用内剪贴板（复制可见层依赖图层，暂置灰） */
@ComponentV2
export struct EditMenuContent {
  @Param onAction: () => void = () => {};

  build() {
    Column() {
      MenuRow({
        icon: $r('app.media.paint_cut'), label: '剪切', shortcut: 'Ctrl+X',
        onTap: () => {
          SelectionClipboard.cut();
          this.onAction();
        }
      })
      MenuRow({
        icon: $r('app.media.paint_copy'), label: '复制', shortcut: 'Ctrl+C',
        onTap: () => {
          SelectionClipboard.copy();
          this.onAction();
        }
      })
      MenuRow({
        icon: $r('app.media.paint_paste'), label: '粘贴', shortcut: 'Ctrl+V',
        disabled: !paint.clipboardHas,
        onTap: () => {
          SelectionClipboard.paste();
          this.onAction();
        }
      })
      MenuRow({ icon: $r('app.media.paint_copy_visible'), label: '复制可见层', shortcut: 'Ctrl+Shift+C', disabled: true })
    }
    .width(220)
    .padding(4)
  }
}

/** 查看菜单"缩放"子菜单内容（放大/缩小/100%/适应窗口） */
@ComponentV2
export struct ZoomSubContent {
  @Param onAction: () => void = () => {};

  private pick(fn: () => void): void {
    fn();
    this.onAction();
  }

  build() {
    Column() {
      MenuRow({ label: '放大', onTap: () => this.pick(() => paint.viewport.zoomBy(25)) })
      MenuRow({ label: '缩小', onTap: () => this.pick(() => paint.viewport.zoomBy(-25)) })
      MenuRow({ label: '100%', onTap: () => this.pick(() => { paint.viewport.setZoom(100); }) })
      MenuRow({ label: '适应窗口', onTap: () => this.pick(() => paint.viewport.zoomFit()) })
    }
    .width(180)
    .padding(4)
  }
}

/** 查看菜单"缩放"行：点击弹出右侧子菜单 */
@ComponentV2
struct ZoomRow {
  @Param onAction: () => void = () => {};
  @Local private subOpen: boolean = false;

  @Builder
  private zoomSub() {
    ZoomSubContent({ onAction: () => { this.subOpen = false; this.onAction(); } })
  }

  build() {
    MenuRow({
      icon: $r('app.media.paint_zoom'),
      label: '缩放',
      hasSub: true,
      onTap: () => {
        this.subOpen = !this.subOpen;
      }
    })
      .bindPopup(this.subOpen, {
        builder: this.zoomSub,
        placement: Placement.Right,
        popupColor: $r('app.color.paint_surface_white'),
        enableArrow: false,
        autoCancel: true,
        onStateChange: (e: PopupStateChangeParam) => {
          if (!e.isVisible) {
            this.subOpen = false;
          }
        }
      })
  }
}

/** 查看菜单（8 项，顺序与原版一致） */
@ComponentV2
export struct ViewMenuContent {
  @Param onAction: () => void = () => {};

  private chooseRibbonMode(autoHide: boolean): void {
    this.onAction();
    paint.setRibbonAutoHide(autoHide);
  }

  build() {
    Column() {
      ZoomRow({ onAction: () => this.onAction() })
      MenuCheckRow({
        label: '标尺',
        shortcut: 'Ctrl+R',
        checked: paint.viewport.showRuler,
        onTap: () => {
          paint.viewport.showRuler = !paint.viewport.showRuler;
          this.onAction();
        }
      })
      MenuCheckRow({
        label: '网格线',
        shortcut: 'Ctrl+G',
        checked: paint.viewport.showGrid,
        onTap: () => {
          paint.viewport.showGrid = !paint.viewport.showGrid;
          MainCanvas.refresh();
          this.onAction();
        }
      })
      MenuCheckRow({
        label: '状态栏',
        checked: paint.viewport.showStatusBar,
        onTap: () => {
          paint.viewport.showStatusBar = !paint.viewport.showStatusBar;
          this.onAction();
        }
      })
      MenuCheckRow({ label: '始终显示工具栏', checked: !paint.ribbonAutoHide, onTap: () => this.chooseRibbonMode(false) })
      MenuCheckRow({ label: '自动隐藏工具栏', checked: paint.ribbonAutoHide, onTap: () => this.chooseRibbonMode(true) })
      MenuCheckRow({
        label: '全屏',
        shortcut: 'F11',
        onTap: () => {
          AppWindow.setFullscreen(true);
          this.onAction();
        }
      })
      MenuRow({
        icon: $r('app.media.paint_thumbnail'),
        label: '缩略图',
        onTap: () => {
          paint.viewport.thumbnailOpen = !paint.viewport.thumbnailOpen;
          this.onAction();
        }
      })
    }
    .width(220)
    .padding(4)
  }
}
