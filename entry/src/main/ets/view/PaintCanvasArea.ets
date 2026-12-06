/**
 * 画布区：主画布（已提交像素）+ 透明预览画布（活跃笔画）+ 浮动滑条
 * 职责仅剩：布局、坐标换算、手势转发 ToolRegistry、全量重放（撤销/缩放/尺寸变化）。
 * 绘制逻辑全部在 engine/（工具、渲染注册表、命令）。
 */
import { paint, PaintTool, TEXT_BOX_W } from '../model/PaintModel';
import { history, RenderContext, PaintCommand } from '../engine/PaintCommand';
import { ToolRegistry, ToolEvent } from '../engine/tools/ToolRegistry';
import { AllTools } from '../engine/tools/AllTools';
import { commitEditingText, refreshTextPreview } from '../engine/tools/TextTool';
import { StrokeRenderers } from '../engine/render/RendererRegistry';
import { Preview } from '../engine/render/Preview';
import { VSlider } from './widgets/VSlider';
import { CANVAS_BG, ACCENT } from './Common';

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

  /** 点击是否落在文字编辑框内（逻辑坐标；框内点击交给 TextArea 定位光标） */
  private insideEditBox(lx: number, ly: number): boolean {
    if (!paint.textEditing || paint.tool !== PaintTool.Text) {
      return false;
    }
    const lines = paint.textStr.split('\n').length;
    const h = lines * paint.fontSize * 1.25 + 12;
    return lx >= paint.textX && lx <= paint.textX + TEXT_BOX_W
      && ly >= paint.textY && ly <= paint.textY + h;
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
          // 文字编辑框（原版：虚线边框 + 闪烁光标；格式实时跟随文本格式条）
          // 文字本体由预览层渲染（与提交渲染器同一路径，两态逐像素一致）；
          // TextArea 仅承载输入与光标：文字透明、背景透明、px2fp 强制像素字号（免受系统字体缩放影响）。
          if (paint.textEditing && paint.tool === PaintTool.Text) {
            TextArea({ text: paint.textStr, placeholder: '' })
              .key(`te_${paint.textX}_${paint.textY}`)
              .width(TEXT_BOX_W * this.scaleFactor())
              .fontSize(px2fp(paint.fontSize * this.scaleFactor()))
              .lineHeight(px2fp(paint.fontSize * this.scaleFactor() * 1.25))
              .fontFamily(paint.fontFamily)
              .fontWeight(paint.bold ? 700 : 400)
              .fontStyle(paint.italic ? FontStyle.Italic : FontStyle.Normal)
              .fontColor(Color.Transparent)
              .textAlign(paint.textAlign === 'center' ? TextAlign.Center : paint.textAlign === 'right' ? TextAlign.End : TextAlign.Start)
              .caretColor(ACCENT)
              .backgroundColor(Color.Transparent)
              .borderRadius(0)
              .border({ width: 1, color: ACCENT, style: BorderStyle.Dashed })
              .constraintSize({ minHeight: paint.fontSize * this.scaleFactor() * 1.25 + 12 })
              .padding(0)
              .position({ x: paint.textX * this.scaleFactor(), y: paint.textY * this.scaleFactor() })
              .onChange((v: string) => {
                paint.textStr = v;
                refreshTextPreview();
              })
          }
        }
        .width(paint.canvasW * paint.zoom / 100)
        .height(paint.canvasH * paint.zoom / 100)
        .shadow({ radius: 7, color: $r('app.color.paint_canvas_shadow'), offsetY: 1 })
        .border({ width: 1, color: $r('app.color.paint_canvas_border') })
        .onAppear(() => this.replayAll())
        .onClick((e: ClickEvent) => {
          const ev = this.logical(e.x, e.y);
          // 文字编辑中：框内点击交给 TextArea（光标定位）；框外点击提交并在新落点开框
          if (this.insideEditBox(ev.x, ev.y)) {
            return;
          }
          if (paint.textEditing) {
            commitEditingText();
          }
          ToolRegistry.current().onClick(ev);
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

      // 左侧浮动滑条（原版：铅笔/画笔=大小+不透明度；橡皮=仅大小；油漆桶=填充宽容度；其余工具无滑条）
      if (paint.tool === PaintTool.Pencil || paint.tool === PaintTool.Brush
        || paint.tool === PaintTool.Eraser || paint.tool === PaintTool.Fill) {
        Row({ space: 10 }) {
        // 大小滑条（铅笔/画笔/橡皮）
        if (paint.tool === PaintTool.Pencil || paint.tool === PaintTool.Brush || paint.tool === PaintTool.Eraser) {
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
        }
        // 不透明度滑条（仅铅笔/画笔）
        if (paint.tool === PaintTool.Pencil || paint.tool === PaintTool.Brush) {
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
        // 填充宽容度滑条（仅油漆桶；越大忽略越多颜色差异）
        if (paint.tool === PaintTool.Fill) {
          Column() {
            Image($r('app.media.paint_fill_tool'))
              .width(16)
              .height(16)
              .draggable(false)
              .margin({ bottom: 8 })
              .opacity(0.75)
            VSlider({
              getValue: (): number => paint.fillTolerance,
              setValue: (v: number): void => {
                paint.fillTolerance = Math.round(v);
              },
              len: 316
            })
          }
          .padding({ top: 12, bottom: 14 })
          .backgroundColor($r('app.color.paint_slider_card_bg'))
          .borderRadius(16)
          .shadow({ radius: 6, color: $r('app.color.paint_slider_card_shadow'), offsetY: 1 })
        }
      }
      .height('100%')
      .alignItems(VerticalAlign.Center)
      .padding({ left: 12 })
      }
    }
    .width('100%')
    .height('100%')
    .backgroundColor(CANVAS_BG)
  }
}
