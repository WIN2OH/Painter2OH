/**
 * 状态栏：画布尺寸 + 旋转画布 / 缩放百分比 / 缩放滑条 / 缩放按钮
 */
import { paint } from '../model/PaintModel';
import { IconButton } from './Common';
import { HSlider } from './widgets/HSlider';
import { PaintComboBox } from './widgets/ComboBox';

/** 缩放预设值（对齐原版下拉，从大到小）：1000% … 100%、75%、50%、25%、12.5% */
const ZOOM_PRESET_ITEMS: string[] = [
  '1000%', '900%', '800%', '700%', '600%', '500%', '400%',
  '300%', '200%', '100%', '75%', '50%', '25%', '12.5%'
];
const ZOOM_MIN: number = 10;
const ZOOM_MAX: number = 1000;

@ComponentV2
export struct PaintStatusBar {
  /** 缩放下拉是否展开（父级持有，便于与菜单/工具栏互斥） */
  @Local private zoomComboOpen: boolean = false;

  /** 缩放文本：12.5 保留一位小数，其余取整 */
  private zoomText(): string {
    return `${Math.round(paint.zoom * 10) / 10}`;
  }

  private applyZoom(v: number): void {
    paint.setZoom(Math.max(ZOOM_MIN, Math.min(ZOOM_MAX, Math.round(v * 10) / 10)));
  }

  /** 编辑态输入的缩放值：仅接受数字（编辑态尾缀 % 已隐藏） */
  private applyZoomText(s: string): void {
    const n = Number(s);
    if (!isNaN(n) && n >= ZOOM_MIN) {
      this.applyZoom(n);
    }
  }

  build() {
    Row() {
      Image($r('app.media.paint_canvas_size'))
        .width(13)
        .height(13)
        .draggable(false)
      Text(`${paint.canvasW} × ${paint.canvasH}像素`)
        .fontSize(12)
        .fontColor($r('app.color.paint_text_status'))
        .margin({ left: 7 })

      Blank()

      // 适应窗口大小：默认=括号+空心圆，激活=叠加实心圆（PaintIcons E45E/E45D）
      Stack() {
        IconButton({
          icon: $r('app.media.paint_fit_view'),
          iconOverlay: $r('app.media.paint_fit_view_on'),
          showOverlay: paint.fitView,
          iconSize: 15,
          btnW: 30,
          btnH: 28,
          onTap: () => {
            paint.zoomFit();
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
            this.applyZoom(n);
          }
        },
        onTextChange: (s: string) => {
          this.applyZoomText(s);
        }
      })
        .margin({ left: 8 })

      IconButton({
        icon: $r('app.media.paint_zoom_out'),
        iconSize: 15,
        btnW: 30,
        btnH: 28,
        disabled: paint.zoom <= 10,
        onTap: () => {
          paint.setZoom(Math.max(10, paint.zoom - 10));
        }
      })

      // 缩放滑条（自定义组件，与左侧浮动滑条同一视觉）
      HSlider({
        getValue: (): number => paint.zoom,
        setValue: (v: number): void => {
          paint.setZoom(Math.round(v));
        },
        len: 130,
        minValue: 10,
        maxValue: 1000,
        step: 5
      })
        .margin({ left: 4, right: 4 })

      IconButton({
        icon: $r('app.media.paint_zoom_in'),
        iconSize: 15,
        btnW: 30,
        btnH: 28,
        disabled: paint.zoom >= ZOOM_MAX,
        onTap: () => {
          paint.setZoom(Math.min(ZOOM_MAX, paint.zoom + 10));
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
