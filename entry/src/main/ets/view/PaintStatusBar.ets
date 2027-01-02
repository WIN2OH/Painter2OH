/**
 * 状态栏：鼠标位置 + 选区大小（预留） + 画布尺寸 + 缩放百分比 / 缩放滑条 / 缩放按钮
 * 几何对齐 UI_Dump\状态栏.txt/.png：图标 12、文字 11fp、文字列宽 100、分隔线 4.8（线 0.8×20.8）。
 */
import { paint } from '../model/PaintModel';
import { IconButton } from './Common';
import { HSlider } from './widgets/HSlider';
import { PaintComboBox } from './widgets/ComboBox';
import { ZOOM_MIN, ZOOM_MAX, ZOOM_STEP } from '../model/ViewportState';

/** 缩放预设值（对齐原版下拉，从大到小）：1000% … 100%、75%、50%、25%、12.5% */
const ZOOM_PRESET_ITEMS: string[] = [
  '1000%', '900%', '800%', '700%', '600%', '500%', '400%',
  '300%', '200%', '100%', '75%', '50%', '25%', '12.5%'
];
/** 状态栏文字列宽（原版 Grid 该列 MinWidth=100，文本为空时也占位） */
const STATUS_TEXT_W: number = 100;

@ComponentV2
export struct PaintStatusBar {
  /** 缩放下拉是否展开（父级持有，便于与菜单/工具栏互斥） */
  @Local private zoomComboOpen: boolean = false;

  /** 缩放文本：12.5 保留一位小数，其余取整 */
  private zoomText(): string {
    return `${Math.round(paint.viewport.zoom * 10) / 10}`;
  }

  private applyZoom(v: number): void {
    paint.viewport.setZoom(Math.max(ZOOM_MIN, Math.min(ZOOM_MAX, Math.round(v * 10) / 10)));
  }

  /** 上次已应用的缩放文本：回车与失焦都会提交，靠它去重，避免同一值应用两次（两次整体重绘） */
  @Local private lastZoomText: string = '';

  /**
   * 编辑结束时才应用缩放（回车 / 失焦）。
   * 输入过程中不调用 setZoom——缩放会重投整幅画布位图，逐字符应用既卡顿又会打断输入。
   * 非法输入（空、非数字、越界）直接忽略，输入框在失焦后自动回到 paint.viewport.zoom 的真实值。
   */
  private commitZoomText(s: string): void {
    const trimmed = s.trim();
    if (trimmed.length === 0 || trimmed === this.lastZoomText) {
      return;
    }
    const n = Number(trimmed);
    if (isNaN(n) || n < ZOOM_MIN) {
      return;
    }
    this.lastZoomText = trimmed;
    this.applyZoom(n);
  }

  /** 鼠标位置文本：不在画布上时为空（原版：空白但列宽保留） */
  private pointerText(): string {
    if (!paint.viewport.mouseOnCanvas) {
      return '';
    }
    return `${paint.viewport.mouseX}, ${paint.viewport.mouseY}像素`;
  }

  /** 状态栏分组分隔线：4.8 宽（两侧留白）+ 居中 0.8×20.8 竖线 */
  @Builder
  private statusSeparator() {
    Row() {
      Column()
        .width(0.8)
        .height(20.8)
        .backgroundColor($r('app.color.paint_divider'))
    }
    .width(4.8)
    .height('100%')
    .justifyContent(FlexAlign.Center)
    .alignItems(VerticalAlign.Center)
  }

  build() {
    Row() {
      // 鼠标位置（不在画布上时文本留空）
      Image($r('app.media.paint_cursor'))
        .width(12)
        .height(12)
        .draggable(false)
      Text(this.pointerText())
        .fontSize(11)
        .fontColor($r('app.color.paint_text_status'))
        .width(STATUS_TEXT_W)
        .maxLines(1)
        .margin({ left: 6 })

      this.statusSeparator()

      // 选区大小（无选区时为空，列宽保留）
      Image($r('app.media.paint_object_size'))
        .width(12)
        .height(12)
        .draggable(false)
      Text(paint.selection.selectionText())
        .fontSize(11)
        .fontColor($r('app.color.paint_text_status'))
        .width(STATUS_TEXT_W)
        .maxLines(1)
        .margin({ left: 6 })

      this.statusSeparator()

      // 画布尺寸
      Image($r('app.media.paint_canvas_size'))
        .width(12)
        .height(12)
        .draggable(false)
      Text(`${paint.document.canvasW} × ${paint.document.canvasH}像素`)
        .fontSize(11)
        .fontColor($r('app.color.paint_text_status'))
        .width(STATUS_TEXT_W)
        .maxLines(1)
        .margin({ left: 6 })

      Blank()

      // 适应窗口大小：默认=括号+空心圆，激活=叠加实心圆（PaintIcons E45E/E45D）
      Stack() {
        IconButton({
          icon: $r('app.media.paint_fit_view'),
          iconOverlay: $r('app.media.paint_fit_view_on'),
          showOverlay: paint.viewport.fitView,
          iconSize: 15,
          btnW: 30,
          btnH: 28,
          onTap: () => {
            paint.viewport.zoomFit();
          }
        })
      }
      .bindTips('适应窗口大小',{ enableArrow:false })

      // 缩放百分比：可编辑组合框，菜单从上方弹出（状态栏贴近窗口底缘），预设值对齐原版
      PaintComboBox({
        value: this.zoomText(),
        valueSuffix: '%',
        items: ZOOM_PRESET_ITEMS,
        selectedValue: `${this.zoomText()}%`,
        editable: true,
        boxWidth: 72,
        boxHeight: 26,
        textSize: 12,
        padLeft: 8,
        menuWidth: 120,
        menuPadding: 5,
        menuItemHeight: 37,
        menuMaxHeight: 370,
        placement: Placement.Top,
        open: this.zoomComboOpen,
        onOpenChange: (v: boolean) => {
          this.zoomComboOpen = v;
        },
        onPick: (s: string) => {
          const n = Number(s.substring(0, s.length - 1));
          if (!isNaN(n)) {
            // 记下文字，避免随后失焦时把同一个值再应用一次
            this.lastZoomText = `${n}`;
            this.applyZoom(n);
          }
        },
        // 输入过程中只记录，不应用（见 commitZoomText 注释）
        onTextChange: (_s: string) => {
        },
        onCommitText: (s: string) => {
          this.commitZoomText(s);
        }
      })
        .margin({ left: 8 })

      IconButton({
        icon: $r('app.media.paint_zoom_out'),
        iconSize: 15,
        btnW: 30,
        btnH: 28,
        disabled: paint.viewport.zoom <= 10,
        onTap: () => {
          paint.viewport.setZoom(Math.max(10, paint.viewport.zoom - 10));
        }
      })

      // 缩放滑条（自定义组件，与左侧浮动滑条同一视觉）
      HSlider({
        getValue: (): number => paint.viewport.zoom,
        setValue: (v: number): void => {
          paint.viewport.setZoom(Math.round(v));
        },
        len: 130,
        minValue: ZOOM_MIN,
        maxValue: ZOOM_MAX,
        step: ZOOM_STEP
      })
        .margin({ left: 4, right: 4 })

      IconButton({
        icon: $r('app.media.paint_zoom_in'),
        iconSize: 15,
        btnW: 30,
        btnH: 28,
        disabled: paint.viewport.zoom >= ZOOM_MAX,
        onTap: () => {
          paint.viewport.setZoom(Math.min(ZOOM_MAX, paint.viewport.zoom + 10));
        }
      })
    }
    .width('100%')
    .height(38)
    .padding({ left: 14, right: 14 })
    .backgroundColor(Color.Transparent)
    .border({ width: { top: 1 }, color: $r('app.color.paint_status_border') })
    .alignItems(VerticalAlign.Center)
  }
}
