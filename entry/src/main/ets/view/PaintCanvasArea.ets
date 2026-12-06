/**
 * 画布区：主画布（已提交像素）+ 透明预览画布（活跃笔画）+ 浮动滑条
 * 职责仅剩：布局、坐标换算、手势转发 ToolRegistry、全量重放（撤销/缩放/尺寸变化）。
 * 绘制逻辑全部在 engine/（工具、渲染注册表、命令）。
 */
import { paint } from '../model/PaintModel';
import { history, RenderContext, PaintCommand } from '../engine/PaintCommand';
import { ToolRegistry, ToolEvent } from '../engine/tools/ToolRegistry';
import { AllTools } from '../engine/tools/AllTools';
import { StrokeRenderers } from '../engine/render/RendererRegistry';
import { Preview } from '../engine/render/Preview';
import { VSlider } from './widgets/VSlider';
import { CANVAS_BG } from './Common';

@ComponentV2
export struct PaintCanvasArea {
  private settings: RenderingContextSettings = new RenderingContextSettings(true);
  private ctx: CanvasRenderingContext2D = new CanvasRenderingContext2D(this.settings);
  private previewSettings: RenderingContextSettings = new RenderingContextSettings(true);
  private previewCtx: CanvasRenderingContext2D = new CanvasRenderingContext2D(this.previewSettings);

  aboutToAppear(): void {
    AllTools.registerBuiltinTools();
    RenderContext.instance.ctx = this.ctx;
    Preview.ctx = this.previewCtx;
    history.subscribe(() => this.onHistoryChange());
  }

  private scaleFactor(): number {
    return paint.zoom / 100;
  }

  /** 历史变化：撤销/重做置 needsReplay 时全量重放（execute 已增量渲染） */
  private onHistoryChange(): void {
    if (history.needsReplay) {
      history.needsReplay = false;
      this.replayAll();
    }
  }

  /** 全量重放：清空主画布并按序重放命令栈 */
  private replayAll(): void {
    const z = this.scaleFactor();
    this.ctx.setTransform(z, 0, 0, z, 0, 0);
    this.ctx.clearRect(0, 0, paint.canvasW, paint.canvasH);
    for (const cmd of history.undoStack) {
      (cmd as PaintCommand).apply();
    }
    Preview.render();
  }

  /** 逻辑坐标换算（物理事件 -> 画布逻辑坐标） */
  private logical(lx: number, ly: number): ToolEvent {
    const k = this.scaleFactor();
    return new ToolEvent(lx / k, ly / k);
  }

  @Builder
  private handleNode(posX: number, posY: number) {
    Rect({ width: 7, height: 7 })
      .fill($r('app.color.paint_canvas_fill'))
      .position({ x: posX, y: posY })
  }

  build() {
    Stack({ alignContent: Alignment.Start }) {
      // 画布滚动区
      Scroll() {
        Stack() {
          // 主画布（已提交命令的像素）
          Canvas(this.ctx)
            .width(paint.canvasW * paint.zoom / 100)
            .height(paint.canvasH * paint.zoom / 100)
            .backgroundColor($r('app.color.paint_surface_white'))
            .onAreaChange(() => this.replayAll())
          // 预览层（活跃笔画：自由绘制/形状拖拽；透明）
          Canvas(this.previewCtx)
            .width(paint.canvasW * paint.zoom / 100)
            .height(paint.canvasH * paint.zoom / 100)
            .hitTestBehavior(HitTestMode.Transparent)
          // 画布选择手柄（固定大小，位于画布边角与中点）
          this.handleNode(0, 0)
          this.handleNode(paint.canvasW * paint.zoom / 200 - 3.5, 0)
          this.handleNode(paint.canvasW * paint.zoom / 100 - 7, 0)
          this.handleNode(0, paint.canvasH * paint.zoom / 200 - 3.5)
          this.handleNode(paint.canvasW * paint.zoom / 100 - 7, paint.canvasH * paint.zoom / 200 - 3.5)
          this.handleNode(0, paint.canvasH * paint.zoom / 100 - 7)
          this.handleNode(paint.canvasW * paint.zoom / 200 - 3.5, paint.canvasH * paint.zoom / 100 - 7)
          this.handleNode(paint.canvasW * paint.zoom / 100 - 7, paint.canvasH * paint.zoom / 100 - 7)
        }
        .width(paint.canvasW * paint.zoom / 100)
        .height(paint.canvasH * paint.zoom / 100)
        .shadow({ radius: 7, color: $r('app.color.paint_canvas_shadow'), offsetY: 1 })
        .border({ width: 1, color: $r('app.color.paint_canvas_border') })
        .onAppear(() => this.replayAll())
        .onClick((e: ClickEvent) => {
          ToolRegistry.current().onClick(this.logical(e.x, e.y));
        })
        // priorityGesture：画布拖拽优先于外层 Scroll 滚动（垂直拖拽曾被 Scroll 抢走导致画不出）
        .priorityGesture(
          PanGesture({ fingers: 1, direction: PanDirection.All, distance: 1 })
            .onActionStart((e: GestureEvent) => {
              ToolRegistry.current().onDown(this.logical(e.fingerList[0].localX, e.fingerList[0].localY));
            })
            .onActionUpdate((e: GestureEvent) => {
              ToolRegistry.current().onMove(this.logical(e.fingerList[0].localX, e.fingerList[0].localY));
            })
            .onActionEnd(() => {
              ToolRegistry.current().onUp(new ToolEvent(0, 0));
            })
        )
      }
      .width('100%')
      .height('100%')
      .scrollBar(BarState.Off)
      .align(Alignment.Center)
      .edgeEffect(EdgeEffect.None)
      .onAreaChange((_oldValue: Area, newValue: Area) => {
        // 视口尺寸上报（查看菜单"适应窗口"缩放用）
        paint.viewportW = Number(newValue.width);
        paint.viewportH = Number(newValue.height);
      })

      // 左侧浮动滑条（大小≡ / 不透明度水滴）
      Row({ space: 10 }) {
        Column() {
          Image($r('app.media.paint_size_button_icon'))
            .width(16)
            .height(16)
            .draggable(false)
            .margin({ bottom: 8 })
            .opacity(0.75)
          VSlider({
            getValue: (): number => paint.brushSize,
            setValue: (v: number): void => {
              paint.brushSize = Math.round(v);
            },
            len: 316
          })
        }
        .padding({ top: 12, bottom: 14 })
        .backgroundColor($r('app.color.paint_slider_card_bg'))
        .borderRadius(16)
        .shadow({ radius: 6, color: $r('app.color.paint_slider_card_shadow'), offsetY: 1 })

        Column() {
          Image($r('app.media.paint_opacity_icon'))
            .width(16)
            .height(16)
            .draggable(false)
            .margin({ bottom: 8 })
            .opacity(0.75)
          VSlider({
            getValue: (): number => paint.opacity,
            setValue: (v: number): void => {
              paint.opacity = Math.round(v);
            },
            len: 316
          })
        }
        .padding({ top: 12, bottom: 14 })
        .backgroundColor($r('app.color.paint_slider_card_bg'))
        .borderRadius(16)
        .shadow({ radius: 6, color: $r('app.color.paint_slider_card_shadow'), offsetY: 1 })
      }
      .height('100%')
      .alignItems(VerticalAlign.Center)
      .padding({ left: 12 })
    }
    .width('100%')
    .height('100%')
    .backgroundColor(CANVAS_BG)
  }
}
