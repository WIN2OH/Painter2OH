import { paint } from '../../model/PaintModel';
import { PaintTool } from '../../model/PaintTypes';
import { refreshTextPreview } from '../../engine/tools/TextTool';
import { DocumentBitmap } from '../../engine/render/DocumentBitmap';
import { SelectionFloat } from '../../engine/selection/SelectionFloat';
import { SelectionOverlay } from '../SelectionOverlay';
import { TextFrameOverlay } from '../TextFrameOverlay';
import { ACCENT } from '../Common';
import { layers } from '../../engine/layers/LayerState';
import { CanvasGestures } from '../../engine/input/CanvasGestures';
import { CanvasDisplay } from '../../engine/render/CanvasDisplay';

@ComponentV2
export struct CanvasSurface {
  @Require @Param gestures: CanvasGestures;
  @Require @Param display: CanvasDisplay;
  @Param themeRefresh: boolean = false;
  @Event onResize: () => void = () => {};

  private scaleFactor(): number {
    return paint.viewport.zoom / 100;
  }

  /** px2fp 安全包装（全局 px2fp 已 deprecated；改走 UIContext 实例方法，失败回退原值） */
  private safePx2fp(v: number): number {
    try {
      return this.getUIContext().px2fp(v);
    } catch (e) {
      return v;
    }
  }

  @Builder
  private textEditor() {
    // 文字编辑框（原版：虚线边框 + 闪烁光标；格式实时跟随文本格式条）
    // 文字本体由预览层渲染（与提交渲染器同一路径，两态逐像素一致）；
    // TextArea 仅承载输入与光标：文字透明、背景透明、px2fp 强制像素字号（免受系统字体缩放影响）。
    if (paint.textEditing && paint.tool === PaintTool.Text) {
      // 透明输入层置顶，避免选框节点截获光标定位和输入焦点。
      TextFrameOverlay({
        frameX: paint.textX,
        frameY: paint.textY,
        frameW: paint.textBoxW,
        frameH: paint.textBoxH,
        frameAngle: paint.textRotation,
        zoomRatio: this.scaleFactor()
      })
      TextArea({ text: paint.textStr, placeholder: '' })
        .id('paintTextArea')
        .width(paint.textBoxW * this.scaleFactor())
        .height(paint.textBoxH * this.scaleFactor())
        .wordBreak(WordBreak.BREAK_ALL)
        .fontSize(this.safePx2fp(
          paint.fontSize * this.scaleFactor() * DocumentBitmap.density))
        // 画布文字在文档位图里按 1:1 文档像素排布，投屏时再乘屏幕密度；
        // TextArea 的 lineHeight 是 fp（物理像素），漏乘 density 会让光标行距只有文字的一半。
        .lineHeight(this.safePx2fp(
          paint.fontSize * this.scaleFactor() * 1.25 * DocumentBitmap.density))
        .fontFamily(paint.fontFamily)
        .fontWeight(paint.bold ? 700 : 400)
        .fontStyle(paint.italic ? FontStyle.Italic : FontStyle.Normal)
        .fontColor(Color.Transparent)
        .textAlign(paint.textAlign === 'center' ? TextAlign.Center : paint.textAlign === 'right' ? TextAlign.End : TextAlign.Start)
        .caretColor(ACCENT)
        .backgroundColor(Color.Transparent)
        .borderRadius(0)
        .border({ width: 0 })
        .padding(0)
        .position({ x: paint.textX * this.scaleFactor(), y: paint.textY * this.scaleFactor() })
        .rotate({ angle: paint.textRotation })
        .onAppear(() => {
          // 新建文字区后直接聚焦输入层，避免还要再点一次才能输入。
          setTimeout(() => {
            if (paint.textEditing) {
              this.getUIContext().getFocusController().requestFocus('paintTextArea');
            }
          }, 80);
        })
        .onChange((v: string) => {
          paint.textStr = v;
          refreshTextPreview();
        })
    }
    // 拖拽创建文字区：只显示选区样式边框，松手后切换为文字编辑框。
    if (paint.textDrafting && paint.tool === PaintTool.Text && !paint.textEditing
      && paint.textBoxW > 0 && paint.textBoxH > 0) {
      TextFrameOverlay({
        frameX: paint.textX,
        frameY: paint.textY,
        frameW: paint.textBoxW,
        frameH: paint.textBoxH,
        frameAngle: paint.textRotation,
        zoomRatio: this.scaleFactor(),
        drafting: true
      })
    }
  }

  @Builder
  private handles() {
    // 画布缩放预览（拖动中显示虚线目标范围，松手才应用尺寸）
    if (this.gestures.resize.active) {
      Column()
        .width(this.gestures.resize.targetW * paint.viewport.zoom / 100)
        .height(this.gestures.resize.targetH * paint.viewport.zoom / 100)
        .border({ width: 1, color: ACCENT, style: BorderStyle.Dashed })
        .position({ x: this.gestures.resize.offsetX(), y: this.gestures.resize.offsetY() })
        .hitTestBehavior(HitTestMode.None)
    }
    // 画布缩放手柄（7×7 白底黑边，完整显示在画布外侧、不压画面；有选区或全屏查看模式时隐藏）
    // 注意：不能用带参 @Builder 连续调用（会叠成一个），这里全部显式节点。
    if (!paint.selection.active && !paint.textEditing && !paint.textDrafting
      && !paint.shapeEditing && !paint.viewport.fullscreen) {
      // 左上 / 上中 / 右上（柄内边缘贴画布边）
      Column().width(7).height(7).backgroundColor(Color.White).border({ width: 1, color: Color.Black })
        .position({ x: -7, y: -7 })
      Column().width(7).height(7).backgroundColor(Color.White).border({ width: 1, color: Color.Black })
        .position({ x: paint.document.canvasW * paint.viewport.zoom / 200 - 3.5, y: -7 })
      Column().width(7).height(7).backgroundColor(Color.White).border({ width: 1, color: Color.Black })
        .position({ x: paint.document.canvasW * paint.viewport.zoom / 100, y: -7 })
      // 左中 / 右中
      Column().width(7).height(7).backgroundColor(Color.White).border({ width: 1, color: Color.Black })
        .position({ x: -7, y: paint.document.canvasH * paint.viewport.zoom / 200 - 3.5 })
      Column().width(7).height(7).backgroundColor(Color.White).border({ width: 1, color: Color.Black })
        .position({ x: paint.document.canvasW * paint.viewport.zoom / 100, y: paint.document.canvasH * paint.viewport.zoom / 200 - 3.5 })
      // 左下 / 下中 / 右下
      Column().width(7).height(7).backgroundColor(Color.White).border({ width: 1, color: Color.Black })
        .position({ x: -7, y: paint.document.canvasH * paint.viewport.zoom / 100 })
      Column().width(7).height(7).backgroundColor(Color.White).border({ width: 1, color: Color.Black })
        .position({ x: paint.document.canvasW * paint.viewport.zoom / 200 - 3.5, y: paint.document.canvasH * paint.viewport.zoom / 100 })
      Column().width(7).height(7).backgroundColor(Color.White).border({ width: 1, color: Color.Black })
        .position({ x: paint.document.canvasW * paint.viewport.zoom / 100, y: paint.document.canvasH * paint.viewport.zoom / 100 })
    }
  }

  build() {
    Stack() {
      // 主画布（已提交命令的像素）
      Stack() {
        // 透明背景棋盘格：原版 Checker.png 16×16 平铺。
        // **尺寸固定 16vp，不随缩放变化**——原版的棋盘格是视图装饰，不是文档像素，
        // 放大画布时格子保持同样大小（旧实现乘了 zoom，放大后格子跟着变大，与原版不符）。
        Column()
          .width(this.themeRefresh ? '100%' : paint.document.canvasW * paint.viewport.zoom / 100)
          .height(this.themeRefresh ? '100%' : paint.document.canvasH * paint.viewport.zoom / 100)
          .backgroundImage($r('app.media.paint_checker'), ImageRepeat.XY)
          .backgroundImageSize({
            width: 16,
            height: 16
          })
          // 用透明度（不用可见性）切换：保留布局，避免影响画布居中与手柄定位
          .opacity(layers.backgroundVisible ? 0 : 1)
          .hitTestBehavior(HitTestMode.None)
        Canvas(this.display.ctx)
          // 显式宽高优先于百分比：只在主题切换时临时置 auto，让 onAreaChange 重投（含棋盘格）
          .width(this.themeRefresh ? '100%' : paint.document.canvasW * paint.viewport.zoom / 100)
          .height(this.themeRefresh ? '100%' : paint.document.canvasH * paint.viewport.zoom / 100)
          .backgroundColor(Color.Transparent)
          .onAreaChange(() => {
            this.display.resized();
            this.onResize();
          })
      }
      .width(paint.document.canvasW * paint.viewport.zoom / 100)
      .height(paint.document.canvasH * paint.viewport.zoom / 100)
      .alignContent(Alignment.TopStart)
      // 预览层（活跃笔画：自由绘制/形状拖拽；透明）
      Canvas(this.display.previewCtx)
        .width(this.themeRefresh ? '100%' : paint.document.canvasW * paint.viewport.zoom / 100)
        .height(this.themeRefresh ? '100%' : paint.document.canvasH * paint.viewport.zoom / 100)
        .hitTestBehavior(HitTestMode.Transparent)
      // 选区覆盖层（虚线选框 + 句柄 + 旋转手柄；声明式绘制，事件穿透；
      // 内容变换中（缩放/旋转浮动）只保留选框，不显示句柄——框即目标矩形）
      SelectionOverlay({
        active: paint.selection.active,
        drafting: paint.selection.drafting || paint.selection.moving || SelectionFloat.transforming,
        selX: paint.selection.x,
        selY: paint.selection.y,
        selW: paint.selection.w,
        selH: paint.selection.h,
        selPath: paint.selection.path,
        selRaster: paint.selection.raster,
        rowOffsets: paint.selection.rowOffsets,
        runs: paint.selection.runs,
        maskVersion: paint.selection.maskVersion,
        canvasW: paint.document.canvasW,
        canvasH: paint.document.canvasH,
        zoomRatio: this.scaleFactor()
      })
      this.handles()
      // 形状绘制完成后先保留矢量预览，显示与选区一致的可调框。
      if (paint.shapeEditing && paint.tool === PaintTool.Shape) {
        TextFrameOverlay({
          frameX: paint.shapeEditX,
          frameY: paint.shapeEditY,
          frameW: paint.shapeEditW,
          frameH: paint.shapeEditH,
          frameAngle: paint.shapeEditAngle,
          zoomRatio: this.scaleFactor()
        })
      }
      this.textEditor()
    }
    .align(Alignment.Center)
    .width(paint.document.canvasW * paint.viewport.zoom / 100)
    .height(paint.document.canvasH * paint.viewport.zoom / 100)
    .shadow({ radius: 7, color: $r('app.color.paint_canvas_shadow'), offsetY: 1 })
    .border({ width: 1, color: $r('app.color.paint_canvas_border') })
    .onAppear(() => this.display.replayAll())
    .onAreaChange(() => this.onResize())
    .onClick((e: ClickEvent) => this.gestures.click(e))
    .onHover((hovered: boolean) => this.gestures.hover(hovered))
    .onMouse((e: MouseEvent) => this.gestures.mouse(e))
    .priorityGesture(
      PanGesture({ fingers: 1, direction: PanDirection.All, distance: 1 })
        .onActionStart((e: GestureEvent) => this.gestures.start(e))
        .onActionUpdate((e: GestureEvent) => this.gestures.move(e))
        .onActionEnd(() => this.gestures.finish(false))
        .onActionCancel(() => this.gestures.finish(true))
    )
  }
}
