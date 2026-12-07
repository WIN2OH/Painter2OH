/**
 * 通用模态对话框框架（标题区 / 内容区 / 底栏按钮区），供项目内所有自绘对话框复用。
 * - 无变暗遮罩（对齐原版画图）：只保留透明全屏拦截层，防止点击穿透；
 * - 标题 20 SemiBold，内容区左右 25、底 16 内边距；
 * - 底栏为原版 ContentDialog 页脚：`paint_dialog_footer_bg` 背景 + 顶部 1px 分隔线 + 内边距；
 * - 卡片宽度按视口自适应（默认最宽 544）。
 */
import { paint } from '../../model/PaintModel';
import { TEXT_MAIN } from '../Common';

@Component
export struct DialogFrame {
  title: string = '';
  cardWidth: number = 544;
  /** 整体缩放（小窗口时按比例缩小以完整显示，默认 1 不缩放） */
  contentScale: number = 1;
  @BuilderParam contentBuilder: () => void = this.emptyContent;
  @BuilderParam footerBuilder: () => void = this.emptyFooter;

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
    const vw = paint.viewportW > 0 ? paint.viewportW : this.cardWidth;
    return Math.min(this.cardWidth, Math.max(320, vw - 24));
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
        Column() {
          this.contentBuilder()
        }
        .width('100%')
        .padding({ left: 25, right: 25, bottom: 16 })
        Row({ space: 8 }) {
          this.footerBuilder()
        }
        .width('100%')
        .padding({ left: 24, right: 24, top: 20, bottom: 20 })
        .backgroundColor($r('app.color.paint_dialog_footer_bg'))
        .border({ width: { top: 1 }, color: $r('app.color.paint_divider') })
      }
      .width(this.frameWidth())
      .backgroundColor($r('app.color.paint_surface_white'))
      .borderRadius(8)
      .clip(true)
      .scale({ x: this.contentScale, y: this.contentScale })
      .shadow({ radius: 24, color: $r('app.color.paint_dialog_shadow'), offsetY: 6 })
    }
    .width('100%')
    .height('100%')
  }
}
