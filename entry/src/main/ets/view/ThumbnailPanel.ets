/**
 * 缩略图面板（查看 → 缩略图，对齐 UI_Dump\缩略图.txt/.png 的 PaintUI.ThumbnailPanel）：
 * - 画布区右上浮动卡片：宽 460（窄窗口收缩，dump 值），半透明白底 #80FFFFFF + 1px #EBEBEB 描边，
 *   ThemeShadow 阴影，右上浮动不占布局（卡片外点击穿透，可继续绘图——对齐原版侧栏面板行为）；
 * - 头部（PanelContentWithHeader 语义）：标题「缩略图」14fp + 右上角关闭按钮（X = 关面板）；
 * - 内容 = 当前文档全幅缩览（ConstrainedBox 语义：等比缩放、完整可见、居中，上下 24 留白）；
 *   历史栈变化（落笔/撤销/重做/清空）自动重导出刷新；超大像素图降采样后再显示。
 * 纯展示 + 关闭开关；渲染走 engine/export/CanvasExporter（视图零绘制逻辑）。
 */
import { image } from '@kit.ImageKit';
import { paint } from '../model/PaintModel';
import { history } from '../engine/PaintCommand';
import { renderDocumentPixelMap } from '../engine/export/CanvasExporter';
import { TEXT_MAIN } from './Common';

/** 头部行高（标题 14fp + 上下留白） */
const HEADER_H: number = 44;
/** 内容区上下留白（dump: Padding 0,24,0,24） */
const PAD_V: number = 24;
/** 缩览像素图降采样上限（略高于最大显示宽，兼顾窗口放大） */
const MAX_PM_W: number = 640;

/** 卡片宽：dump 460；窗口过窄时收缩（不小于 320） */
export function thumbnailCardWidth(): number {
  const vw = paint.viewportW;
  return vw > 0 ? Math.min(460, Math.max(320, vw - 24)) : 460;
}

@ComponentV2
export struct ThumbnailPanel {
  /** 当前文档缩览像素图（null = 尚未渲染完成） */
  @Local private pm: image.PixelMap | null = null;
  /** 缩览像素图尺寸（px） */
  @Local private imgW: number = 0;
  @Local private imgH: number = 0;
  @Local private loading: boolean = false;
  /** 最近一次缩览对应的文档签名（尺寸×命令数），相同则跳过重导出 */
  private lastSig: string = '';
  /** 正在导出中（并发 refresh 合并为一次） */
  private rendering: boolean = false;
  /** 历史订阅 id（aboutToDisappear 退订） */
  private subId: number = -1;

  aboutToAppear(): void {
    this.subId = history.subscribe(() => {
      this.refresh();
    });
    this.refresh();
  }

  aboutToDisappear(): void {
    history.unsubscribe(this.subId);
  }

  /** 文档签名：画布尺寸或命令栈变化即视为内容变化 */
  private signature(): string {
    return `${Math.round(paint.canvasW)}x${Math.round(paint.canvasH)}:${history.undoStack.length}`;
  }

  /** 重新导出文档全图（异步；相同签名跳过，导出中合并） */
  private refresh(): void {
    if (this.rendering) {
      return;
    }
    const sig = this.signature();
    if (sig === this.lastSig && this.pm !== null) {
      return;
    }
    this.rendering = true;
    this.loading = true;
    renderDocumentPixelMap().then(async (p: image.PixelMap) => {
      // 超大文档降采样（缩览最多 640px 宽足够，避免万级像素画图驻留显存）
      const info = p.getImageInfoSync();
      if (info.size.width > MAX_PM_W) {
        await p.scale(MAX_PM_W / info.size.width, MAX_PM_W / info.size.width);
      }
      const sized = p.getImageInfoSync();
      this.lastSig = sig;
      this.imgW = sized.size.width;
      this.imgH = sized.size.height;
      this.pm = p;
      this.loading = false;
      this.rendering = false;
    }).catch(() => {
      this.loading = false;
      this.rendering = false;
    });
  }

  /** 内容区可用高（卡片高受视口约束：视口 - 头部 - 上下留白 - 上下边距） */
  private availContentH(): number {
    if (paint.viewportH <= 0) {
      return 0;
    }
    return Math.max(0, paint.viewportH - HEADER_H - PAD_V * 2 - 40);
  }

  /** 缩览等比系数：宽不超卡片内宽、高不超内容区可用高、不放大 */
  private thumbScale(): number {
    if (this.imgW <= 0 || this.imgH <= 0) {
      return 0;
    }
    const innerW = thumbnailCardWidth() - PAD_V * 2 - 4;
    let k = Math.min(1, innerW / this.imgW);
    const availH = this.availContentH();
    if (availH > 0 && this.imgH * k > availH) {
      k = availH / this.imgH;
    }
    return k;
  }

  private thumbW(): number {
    const k = this.thumbScale();
    return k > 0 ? Math.max(1, this.imgW * k) : 0;
  }

  private thumbH(): number {
    const k = this.thumbScale();
    return k > 0 ? Math.max(1, this.imgH * k) : 0;
  }

  build() {
    Column() {
      // 头部：标题 + 关闭按钮（对齐 PanelContentWithHeader：标题 14fp 正文色，X 关闭）
      Row() {
        Text('缩略图')
          .fontSize(14)
          .fontWeight(FontWeight.Normal)
          .fontColor(TEXT_MAIN)
        Blank()
        SymbolGlyph($r('sys.symbol.xmark'))
          .fontSize(14)
          .fontColor([TEXT_MAIN])
          .padding(6)
          .borderRadius(4)
          .onClick(() => {
            paint.thumbnailOpen = false;
          })
      }
      .width('100%')
      .height(HEADER_H)
      .padding({ left: 24, right: 14, top: 4, bottom: 4 })
      .flexShrink(0)

      // 内容：文档全幅缩览（等比、完整可见、居中；上下 24 留白）
      Column() {
        if (this.pm !== null) {
          Image(this.pm)
            .width(this.thumbW())
            .height(this.thumbH())
            .objectFit(ImageFit.Fill)
            .draggable(false)
            .interpolation(ImageInterpolation.None)
        } else if (this.loading) {
          LoadingProgress()
            .width(28)
            .height(28)
            .color(TEXT_MAIN)
        } else {
          Text('暂无缩略图')
            .fontSize(12)
            .fontColor($r('app.color.paint_text_secondary'))
        }
      }
      .width('100%')
      .layoutWeight(1)
      .padding({ top: PAD_V, bottom: PAD_V })
      .justifyContent(FlexAlign.Center)
    }
    .width(thumbnailCardWidth())
    .constraintSize({ maxHeight: paint.viewportH > 0 ? Math.max(200, paint.viewportH - 24) : 10000 })
    .backgroundColor($r('app.color.paint_thumbnail_bg'))
    .borderRadius(4)
    .border({ width: 1, color: $r('app.color.paint_thumbnail_border') })
    .shadow({ radius: 16, color: $r('app.color.paint_dialog_shadow'), offsetY: 6 })
    .clip(true)
  }
}
