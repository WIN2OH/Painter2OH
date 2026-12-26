/**
 * 层面板（对齐原版「层」停靠栏）：右侧独占 107vp 卡片，上/右/下各留 12vp。
 * - 顶部 38vp：圆形「+」新建层；
 * - 中部：82×82 缩略图（棋盘透明底、选中蓝框、隐藏发灰），拖动排序；
 * - 底部：背景色块（点击改色，右键/长按显隐）；
 * - 每层右键/长按菜单：隐藏图层 / 复制层 / 向下合并 / 上移 / 下移 / 删除图层。
 * 视图只做布局与转发，图层操作全在 engine/layers/LayerActions。
 */
import { layers, PaintLayer } from '../../engine/layers/LayerState';
import { LayerActions } from '../../engine/layers/LayerActions';
import { MenuRow } from '../menubar/MenuRows';
import { paint } from '../../model/PaintModel';
import { themeMode } from '../../engine/theme/ThemeMode';

/** 卡片宽（缩略图 82 + 左右内边距） */
const CARD_W: number = 107;
/** 右/上/下留白 */
const GAP: number = 12;
/** 缩略图边长与行间距 */
const THUMB: number = 82;
const ROW_GAP: number = 8;
/** 棋盘格边长（vp，对齐原版细密透明底） */
const CHECK: number = 5;

/** 透明底棋盘格（小画布一次绘制，随缩略图尺寸缩放） */
@ComponentV2
struct LayerChecker {
  private settings: RenderingContextSettings = new RenderingContextSettings(true);
  private ctx: CanvasRenderingContext2D = new CanvasRenderingContext2D(this.settings);

  private fillCells(dark: boolean): void {
    const n = Math.ceil(THUMB / CHECK);
    for (let row = 0; row < n; row++) {
      for (let col = 0; col < n; col++) {
        const light = (row + col) % 2 === 0;
        this.ctx.fillStyle = dark
          ? (light ? '#3A3A3A' : '#2A2A2A')
          : (light ? '#FFFFFF' : '#E8E8E8');
        this.ctx.fillRect(col * CHECK, row * CHECK, CHECK, CHECK);
      }
    }
  }

  build() {
    Canvas(this.ctx)
      .width('100%')
      .height('100%')
      .onReady(() => {
        this.fillCells(themeMode.dark);
      })
  }
}

@ComponentV2
struct LayerRow {
  @Param layer: PaintLayer = new PaintLayer();
  @Param selected: boolean = false;
  @Local menuOpen: boolean = false;
  @Local dragDy: number = 0;

  private index(): number {
    return layers.indexOf(this.layer.id);
  }

  private canMerge(): boolean {
    const i = this.index();
    return i > 0 && layers.items[i].visible && layers.items[i - 1].visible;
  }

  private openMenu(): void {
    LayerActions.select(this.layer.id);
    this.menuOpen = true;
  }

  private endDrag(): void {
    const step = Math.round(-this.dragDy / (THUMB + ROW_GAP));
    const from = this.index();
    const to = Math.max(0, Math.min(layers.items.length - 1, from + step));
    if (step !== 0 && from >= 0 && to !== from) {
      LayerActions.move(this.layer.id, to);
    }
    this.dragDy = 0;
  }

  @Builder
  menuBuilder() {
    Column({ space: 0 }) {
      MenuRow({
        icon: this.layer.visible ? $r('app.media.paint_eye_off') : $r('app.media.paint_eye_on'),
        label: this.layer.visible ? '隐藏图层' : '显示图层',
        shortcut: 'Ctrl+H',
        onTap: () => {
          this.menuOpen = false;
          LayerActions.toggle(this.layer.id);
        }
      })
      MenuRow({
        icon: $r('app.media.paint_copy'),
        label: '复制层',
        onTap: () => {
          this.menuOpen = false;
          LayerActions.duplicate(this.layer.id);
        }
      })
      MenuRow({
        icon: $r('app.media.paint_layers'),
        label: '向下合并',
        disabled: !this.canMerge(),
        onTap: () => {
          this.menuOpen = false;
          LayerActions.merge(this.layer.id);
        }
      })
      MenuRow({
        icon: $r('app.media.paint_up_arrow'),
        label: '上移',
        shortcut: 'Ctrl+Shift+Page Up',
        disabled: this.index() >= layers.items.length - 1,
        onTap: () => {
          this.menuOpen = false;
          LayerActions.move(this.layer.id, this.index() + 1);
        }
      })
      MenuRow({
        icon: $r('app.media.paint_down_arrow'),
        label: '下移',
        shortcut: 'Ctrl+Shift+Page Down',
        disabled: this.index() <= 0,
        onTap: () => {
          this.menuOpen = false;
          LayerActions.move(this.layer.id, this.index() - 1);
        }
      })
      MenuRow({
        icon: $r('app.media.paint_delete_selection'),
        label: '删除图层',
        shortcut: 'Ctrl+Shift+Del',
        disabled: layers.items.length < 2,
        onTap: () => {
          this.menuOpen = false;
          LayerActions.remove(this.layer.id);
        }
      })
    }
    .width(244)
    .padding(4)
    .backgroundColor($r('app.color.paint_surface_white'))
    .borderRadius($r('app.float.paint_radius_card'))
    .border({ width: 1, color: $r('app.color.fluent_control_stroke_default') })
  }

  build() {
    Column() {
      Stack() {
        // 缩略图本体：点击选中、右键/长按菜单、竖向拖动排序
        Stack() {
          LayerChecker()
          if (this.layer.thumb !== null) {
            Image(this.layer.thumb)
              .objectFit(ImageFit.Contain)
              .width('100%')
              .height('100%')
              .opacity(this.layer.visible ? 1 : 0.35)
          }
        }
        .width(THUMB)
        .height(THUMB)
        .clip(true)
        .borderRadius($r('app.float.paint_radius_control'))
      .border({
        width: 1,
        // 深色主题下淡白描边（12%）几乎看不见，选中框用更亮的强调色
        color: this.selected ? $r('app.color.paint_accent') : $r('app.color.paint_canvas_border')
      })
        .onClick(() => LayerActions.select(this.layer.id))
        .onMouse((e: MouseEvent) => {
          if (e.action === MouseAction.Press && e.button === MouseButton.Right) {
            this.openMenu();
          }
        })
        .gesture(LongPressGesture({ repeat: false, duration: 600 })
          .onAction(() => this.openMenu()))
        // 拖动改层序：竖向拖动超过行高整数倍即换位（Scroll 滚动优先，这里强制抢手势）
        .priorityGesture(PanGesture({ fingers: 1, direction: PanDirection.Vertical, distance: 8 })
          .onActionUpdate((e: GestureEvent) => {
            this.dragDy = e.offsetY;
          })
          .onActionEnd(() => this.endDrag())
          .onActionCancel(() => {
            this.dragDy = 0;
          }))
        .bindPopup(this.menuOpen, {
          builder: this.menuBuilder,
          placement: Placement.Left,
          popupColor: $r('app.color.paint_surface_white'),
          enableArrow: false,
          autoCancel: true,
          onStateChange: (e: PopupStateChangeParam) => {
            if (!e.isVisible) {
              this.menuOpen = false;
            }
          }
        })

        // 右上角眼睛开关（与背景块同一套交互：只切显隐，不选中）
        Row() {
          Image(this.layer.visible ? $r('app.media.paint_eye_on') : $r('app.media.paint_eye_off'))
            .width(14)
            .height(14)
        }
        .width(24)
        .height(24)
        .justifyContent(FlexAlign.Center)
        .backgroundColor($r('app.color.paint_surface_white'))
        .borderRadius(12)
        .border({ width: 1, color: $r('app.color.fluent_control_stroke_default') })
        .position({ x: THUMB - 26, y: 2 })
        .onClick(() => LayerActions.toggle(this.layer.id))
      }
      .width(THUMB)
      .height(THUMB)
      .translate({ y: this.dragDy })
      .zIndex(this.dragDy !== 0 ? 2 : 0)
    }
    .width('100%')
    .padding({ top: ROW_GAP })
    .alignItems(HorizontalAlign.Center)
  }
}

@ComponentV2
export struct LayerPanel {
  build() {
    Column() {
      Column() {
        // 顶部：圆形新建层按钮（原版 38vp 行、居中的 26vp 圆钮）
        Row() {
          Stack() {
            Circle()
              .width(26)
              .height(26)
              .fill($r('app.color.fluent_control_fill_default'))
              .stroke($r('app.color.fluent_control_stroke_secondary'))
              .strokeWidth(1)
            SymbolGlyph($r('sys.symbol.plus'))
              .fontSize(14)
              .fontColor([$r('app.color.paint_text_main')])
          }
          .width(30)
          .height(30)
          .onClick(() => LayerActions.add())
        }
        .width('100%')
        .height(38)
        .justifyContent(FlexAlign.Center)

        // 层列表（自顶向下显示；items 内部仍为底→顶）
        Scroll() {
          Column() {
            ForEach(layers.items.slice().reverse(), (layer: PaintLayer) => {
              LayerRow({
                layer: layer,
                selected: layer.id === layers.activeId
              })
            }, (layer: PaintLayer) => String(layer.id))
          }
          .width('100%')
        }
        .layoutWeight(1)
        .width('100%')
        .scrollBar(BarState.Auto)
        .align(Alignment.Top)

        // 底部：背景色块（棋盘=透明；右上角眼睛与图层一致地切换显隐；点击改色）
        Stack() {
          Stack() {
            LayerChecker()
            if (layers.backgroundVisible) {
              Column()
                .width(THUMB - 20)
                .height(THUMB - 20)
            .backgroundColor(layers.background)
            .borderRadius($r('app.float.paint_radius_control'))
            .border({ width: 1, color: $r('app.color.paint_canvas_border') })
            }
          }
          .width(THUMB)
          .height(THUMB)
          .clip(true)
          .borderRadius($r('app.float.paint_radius_control'))
          .border({ width: 1, color: $r('app.color.fluent_control_stroke_default') })
          .onClick(() => {
            // 复用「编辑颜色」对话框，只改背景色，不改颜色1/颜色2
            paint.editColorsTarget = 'background';
            paint.editColorsOpen = true;
          })

          Row() {
            Image(layers.backgroundVisible ? $r('app.media.paint_eye_on') : $r('app.media.paint_eye_off'))
              .width(14)
              .height(14)
          }
          .width(24)
          .height(24)
          .justifyContent(FlexAlign.Center)
          .backgroundColor($r('app.color.paint_surface_white'))
          .borderRadius(12)
          .border({ width: 1, color: $r('app.color.fluent_control_stroke_default') })
          .position({ x: THUMB - 26, y: 2 })
          .onClick(() => LayerActions.toggleBackground())
        }
        .width(THUMB)
        .height(THUMB)
        .margin({ bottom: ROW_GAP })
      }
      .width(CARD_W)
      .height('100%')
      .padding({ top: 8, bottom: 8 })
      .backgroundColor($r('app.color.fluent_solid_bg_tertiary'))
      .borderRadius($r('app.float.paint_radius_card'))
      .border({ width: 1, color: $r('app.color.fluent_control_stroke_default') })
      .shadow({ radius: 12, color: $r('app.color.paint_popup_shadow'), offsetX: -2, offsetY: 2 })
    }
    .width(CARD_W + GAP)
    .height('100%')
    .padding({ top: GAP, right: GAP, bottom: GAP })
    .alignItems(HorizontalAlign.End)
  }
}
