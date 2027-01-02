/**
 * 通用模态对话框框架（标题区 / 内容区 / 底栏按钮区），供项目内所有自绘对话框复用。
 * - 无变暗遮罩（对齐原版画图）：只保留透明全屏拦截层，防止点击穿透；
 * - 标题 20 SemiBold，内容区左右 25、底 16 内边距；
 * - 底栏为原版 ContentDialog 页脚：`paint_dialog_footer_bg` 背景 + 顶部 1px 分隔线 + 内边距；
 * - 卡片宽度按视口自适应（默认最宽 544）；
 * - 窗口高度不足时卡片限高（窗口内容区 - 48），内容区收缩并纵向滚动；标题/页脚 `flexShrink(0)` 固定不压缩。
 */
import { paint } from '../../model/PaintModel';
import { TEXT_MAIN } from '../Common';

/** 未测量到可用高度时用作「不限高」的占位值（constraintSize 不接受 Infinity） */
const LARGE_MAX = 100000;

@Component
export struct DialogFrame {
  title: string = '';
  cardWidth: number = 544;
  /** 整体缩放（小窗口时按比例缩小以完整显示，默认 1 不缩放） */
  contentScale: number = 1;
  @BuilderParam contentBuilder: () => void = this.emptyContent;
  @BuilderParam footerBuilder: () => void = this.emptyFooter;
  /** DialogFrame 自身可用高度（= 窗口内容区高度，由根 Stack onAreaChange 上报） */
  @State private availH: number = 0;
  /** 标题区 / 页脚实测高度：两者 flexShrink(0) 不会被压缩，故测量值恒为自然高度 */
  @State private headerH: number = 0;
  @State private footerH: number = 0;

  @Builder
  private emptyContent() {
  }

  @Builder
  private emptyFooter() {
  }

  private frameWidth(): number {
    // contentScale<1 时按原始宽度布局再整体缩放，故不再按视口截断宽度
    if (this.contentScale < 1) {
      return this.cardWidth;
    }
    const vw = paint.viewport.width > 0 ? paint.viewport.width : this.cardWidth;
    return Math.min(this.cardWidth, Math.max(320, vw - 24));
  }

  /** 卡片最大高度：窗口内容区高度减去上下留白。availH 由根 Stack 上报，含 expandSafeArea 扩展，
   *  故多留 48（12 视觉留白 + 抵消安全区扩展量），避免卡片底部超出可见窗口。 */
  private cardLayoutMaxH(): number {
    if (this.availH <= 0) {
      return 0;
    }
    return Math.max(200, this.availH - 48);
  }

  /** 内容区可滚动最大高度（布局坐标） */
  private contentMaxH(): number {
    const layoutMax = this.cardLayoutMaxH();
    if (layoutMax <= 0) {
      return 0;
    }
    if (this.headerH <= 0 || this.footerH <= 0) {
      return 0;
    }
    return Math.max(48, layoutMax - this.headerH - this.footerH);
  }

  build() {
    Stack({ alignContent: Alignment.Center }) {
      // 透明拦截层：原版对话框没有变暗遮罩，仅阻止点击到下层界面
      Column()
        .width('100%')
        .height('100%')
        .backgroundColor(Color.Transparent)
        .hitTestBehavior(HitTestMode.Block)
      Column() {
        Text(this.title)
          .fontSize(20)
          .fontWeight(600)
          .fontColor(TEXT_MAIN)
          .width('100%')
          .padding({ left: 25, right: 25, top: 25, bottom: 28 })
          .flexShrink(0)
          .onAreaChange((_old: Area, now: Area) => {
            const h = Number(now.height);
            if (h > 0 && Math.abs(h - this.headerH) > 0.5) {
              this.headerH = h;
            }
          })
        // 内容区：窗口过矮时只让内容区收缩并滚动；标题/页脚 flexShrink(0) 不会被压掉内边距
        Scroll() {
          Column() {
            this.contentBuilder()
          }
          .width('100%')
        }
        .width('100%')
        .padding({ left: 25, right: 25, bottom: 16 })
        .align(Alignment.Top)
        .scrollable(ScrollDirection.Vertical)
        .scrollBar(BarState.Auto)
        .edgeEffect(EdgeEffect.None)
        .constraintSize({ maxHeight: this.contentMaxH() > 0 ? this.contentMaxH() : LARGE_MAX })
        Row({ space: 8 }) {
          this.footerBuilder()
        }
        .width('100%')
        .padding({ left: 24, right: 24, top: 20, bottom: 20 })
        .backgroundColor($r('app.color.paint_dialog_footer_bg'))
        .border({ width: { top: 1 }, color: $r('app.color.paint_divider') })
        .flexShrink(0)
        .onAreaChange((_old: Area, now: Area) => {
          const h = Number(now.height);
          if (h > 0 && Math.abs(h - this.footerH) > 0.5) {
            this.footerH = h;
          }
        })
      }
      .width(this.frameWidth())
      .constraintSize({ maxHeight: this.cardLayoutMaxH() > 0 ? this.cardLayoutMaxH() : LARGE_MAX })
      .backgroundColor($r('app.color.paint_surface_white'))
      .borderRadius($r('app.float.paint_radius_card'))
      .clip(true)
      .scale({ x: this.contentScale, y: this.contentScale })
      .shadow({ radius: 24, color: $r('app.color.paint_dialog_shadow'), offsetY: 6 })
    }
    .width('100%')
    .height('100%')
    .onAreaChange((_old: Area, now: Area) => {
      const h = Number(now.height);
      if (h > 0 && Math.abs(h - this.availH) > 0.5) {
        this.availH = h;
      }
    })
  }
}
