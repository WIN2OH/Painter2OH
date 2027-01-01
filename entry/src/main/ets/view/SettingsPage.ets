/** 设置页覆盖编辑区，画布与工具会话保持挂载。 */
import { bundleManager } from '@kit.AbilityKit';
import { themeMode } from '../engine/theme/ThemeMode';
import { syncWindowTheme } from '../engine/theme/WindowTheme';
import { toast } from '../engine/export/Feedback';
import { hostContextOf, TEXT_MAIN, TEXT_SUB, ACCENT, HOVER_BG } from './Common';
import { PaintButton } from './widgets/PaintButton';
import { RadioOption } from './widgets/RadioDot';

const PROJECT_URL = 'https://gitee.com/system_administrator/mspaint2ohos';

@ComponentV2
struct SettingsThemeCard {
  @Local private expanded: boolean = true;
  @Local private hovered: boolean = false;

  private choose(mode: string): void {
    const context = hostContextOf(this);
    if (context === null) {
      this.notify('无法切换主题，请稍后重试。');
      return;
    }
    themeMode.apply(context, mode);
    // 应用内资源由 setColorMode 换肤，窗口系统栏必须同时刷新，否则顶部会残留反色栏
    syncWindowTheme();
  }

  /** 统一提示出口（build 内不直接调工具函数） */
  private notify(message: string): void {
    toast(this.getUIContext(), message);
  }

  build() {
    Column() {
      Row({ space: 12 }) {
        Image($r('app.media.paint_fluent_icons_regular_filters'))
          .width(20)
          .height(20)
        Text('应用主题').fontSize($r('app.float.paint_font_body')).fontColor(TEXT_MAIN)
        Blank()
        SymbolGlyph(this.expanded ? $r('sys.symbol.chevron_up') : $r('sys.symbol.chevron_down'))
          .fontSize(12).fontColor([TEXT_MAIN])
      }
      .width('100%').height(48).padding({ left: 16, right: 18 })
      .backgroundColor(this.hovered ? HOVER_BG : $r('app.color.fluent_card_bg_default'))
      .onHover((over: boolean) => { this.hovered = over; })
      .onClick(() => { this.expanded = !this.expanded; })
      if (this.expanded) {
        Column({ space: 8 }) {
          RadioOption({ label: '浅色', checked: themeMode.choice === 'light', onTap: () => this.choose('light') })
          RadioOption({ label: '深色', checked: themeMode.choice === 'dark', onTap: () => this.choose('dark') })
          RadioOption({ label: '使用系统设置', checked: themeMode.choice === 'system', onTap: () => this.choose('system') })
        }
        .width('100%').padding({ left: 52, right: 16, top: 16, bottom: 24 })
        .border({ width: { top: 1 }, color: $r('app.color.paint_divider') })
      }
    }
    .width('100%').backgroundColor($r('app.color.fluent_card_bg_secondary'))
    .borderRadius($r('app.float.paint_radius_control')).clip(true)
    .border({ width: 1, color: $r('app.color.fluent_control_stroke_default') })
  }
}

@ComponentV2
struct SettingsAboutCard {
  @Local private versionLabel: string = '画图';

  aboutToAppear(): void {
    try {
      const info = bundleManager.getBundleInfoForSelfSync(bundleManager.BundleFlag.GET_BUNDLE_INFO_DEFAULT);
      this.versionLabel = `画图 ${info.versionName}`;
    } catch (e) {
      this.versionLabel = '画图';
    }
  }

  private openProject(path: string): void {
    const context = hostContextOf(this);
    if (context === null) { return; }
    const ui = this.getUIContext();
    try {
      context.openLink(PROJECT_URL + path).catch(() => { toast(ui, '无法打开链接，请检查浏览器设置。'); });
    } catch (e) {
      toast(ui, '无法打开链接，请检查浏览器设置。');
    }
  }

  build() {
    Column() {
      Text('关于画图').fontSize($r('app.float.paint_font_body')).fontWeight(FontWeight.Medium)
        .fontColor(TEXT_MAIN).lineHeight(21).margin({ bottom: 4 })
      Text(this.versionLabel).fontSize($r('app.float.paint_font_body')).fontColor(TEXT_MAIN).lineHeight(20)
      Text('Win画图 · 鸿蒙版').fontSize($r('app.float.paint_font_body')).fontColor(TEXT_SUB).lineHeight(20)
      Text('© 2026 BUGP Association').fontSize($r('app.float.paint_font_body')).fontColor(TEXT_SUB).lineHeight(20)
      Text('许可条款').fontSize($r('app.float.paint_font_body')).fontColor(ACCENT).height(32)
        .margin({ top: 20 }).onClick(() => this.openProject('/blob/master/LICENSE'))
      Text('项目主页').fontSize($r('app.float.paint_font_body')).fontColor(ACCENT).height(32)
        .onClick(() => this.openProject(''))
      Text('使用文档').fontSize($r('app.float.paint_font_body')).fontColor(ACCENT).height(32)
        .onClick(() => this.openProject('/wiki'))
      Row() {
        PaintButton({ label: '发送反馈', btnWidth: 84, onTap: () => this.openProject('/issues') })
      }.margin({ top: 16 })
    }
    .width('100%').alignItems(HorizontalAlign.Start)
  }
}

@ComponentV2
export struct SettingsPage {
  @Param onBack: () => void = () => {};
  @Local private pageW: number = 0;
  @Local private backHover: boolean = false;

  @Builder
  private appearance() {
    Column({ space: 4 }) {
      Text('外观').fontSize($r('app.float.paint_font_body')).fontWeight(FontWeight.Medium)
        .fontColor(TEXT_MAIN).width('100%').lineHeight(21)
      SettingsThemeCard()
    }.width('100%')
  }

  build() {
    Column() {
      Row({ space: 12 }) {
        Stack() {
          SymbolGlyph($r('sys.symbol.arrow_left')).fontSize(18).fontColor([TEXT_MAIN])
        }
        .width(40).height(36).borderRadius($r('app.float.paint_radius_control'))
        .backgroundColor(this.backHover ? HOVER_BG : Color.Transparent)
        .accessibilityText('返回画图').onHover((over: boolean) => { this.backHover = over; })
        .onClick(() => this.onBack())
        Text('设置').fontSize(20).fontWeight(FontWeight.Medium).fontColor(TEXT_MAIN)
      }
      .width('100%').height(72).padding({ left: 4 })
      Scroll() {
        if (this.pageW >= 850) {
          Row({ space: 56 }) {
            Column() { this.appearance() }.layoutWeight(1)
            Column() { SettingsAboutCard() }.width(254)
          }.width('100%').alignItems(VerticalAlign.Top)
        } else {
          Column({ space: 26 }) {
            this.appearance()
            SettingsAboutCard()
          }.width('100%')
        }
      }
      .layoutWeight(1).width('100%').align(Alignment.Top)
      .padding({ left: this.pageW < 560 ? 20 : 56, right: this.pageW < 560 ? 20 : 56, bottom: 28 })
      .scrollBar(BarState.Auto)
    }
    .width('100%').height('100%').backgroundColor(Color.Transparent)
    .onAreaChange((_old: Area, area: Area) => { this.pageW = Number(area.width); })
  }
}
