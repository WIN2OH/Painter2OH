/**
 * 标尺条组件（查看菜单「标尺」开关）：左上角块 + 横/纵刻度条。
 * 组件仅承载 Canvas 与参数转发（坑 #34：布局能力经 @Param 内部转发），
 * 刻度几何全部在 engine/render/RulerRenderer；父级在滚动/缩放/布局变化时
 * 重算 origin/stripLen 传入，@Monitor 触发重绘。事件穿透（原版 Ruler IsHitTestVisible=0）。
 */
import { RulerRenderer } from '../../engine/render/RulerRenderer';

/** 标尺条宽/高（vp，原版 RulerCorner 20×20） */
export const RULER_SIZE: number = 20;

/** 左上角块（原版 RulerCorner：纯 #F3F3F3，无边线） */
@ComponentV2
export struct RulerCorner {
  build() {
    Column()
      .width(RULER_SIZE)
      .height(RULER_SIZE)
      .backgroundColor($r('app.color.paint_canvas_bg'))
  }
}

/** 横向标尺：置于画布区顶行，weight>0 时在 Row 内拉伸占满余宽 */
@ComponentV2
export struct HRuler {
  @Param weight: number = 0;
  /** 文档 x=0 在条内的位置（vp，随滚动/居中/缩放变化） */
  @Param originX: number = 0;
  @Param zoomFactor: number = 1;
  /** 条长（vp，绘制裁剪用） */
  @Param stripLen: number = 0;
  private settings: RenderingContextSettings = new RenderingContextSettings(true);
  private ctx: CanvasRenderingContext2D = new CanvasRenderingContext2D(this.settings);

  private redraw(): void {
    RulerRenderer.drawHorizontal(this.ctx, this.stripLen, this.originX, this.zoomFactor);
  }

  @Monitor('originX', 'zoomFactor', 'stripLen')
  onParamChange(): void {
    this.redraw();
  }

  build() {
    Canvas(this.ctx)
      .height(RULER_SIZE)
      .layoutWeight(this.weight)
      .hitTestBehavior(HitTestMode.None)
      .onReady(() => this.redraw())
      // 坑 #42：Canvas 组件尺寸变化会拉伸旧缓冲成重影，且 onReady 不再触发；
      // @Monitor 参数重绘又先于布局（画进旧缓冲后被拉伸）——布局完成后强制重绘。
      .onAreaChange(() => {
        this.redraw();
      })
  }
}

/** 纵向标尺：置于画布区左列 20vp 宽、随行高拉伸 */
@ComponentV2
export struct VRuler {
  /** 文档 y=0 在条内的位置（vp） */
  @Param originY: number = 0;
  @Param zoomFactor: number = 1;
  @Param stripLen: number = 0;
  private settings: RenderingContextSettings = new RenderingContextSettings(true);
  private ctx: CanvasRenderingContext2D = new CanvasRenderingContext2D(this.settings);

  private redraw(): void {
    RulerRenderer.drawVertical(this.ctx, this.stripLen, this.originY, this.zoomFactor);
  }

  @Monitor('originY', 'zoomFactor', 'stripLen')
  onParamChange(): void {
    this.redraw();
  }

  build() {
    Canvas(this.ctx)
      .width(RULER_SIZE)
      .height('100%')
      .hitTestBehavior(HitTestMode.None)
      .onReady(() => this.redraw())
      .onAreaChange(() => {
        this.redraw();
      })
  }
}
