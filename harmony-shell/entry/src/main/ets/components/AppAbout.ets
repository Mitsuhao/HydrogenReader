import { LengthMetrics } from '@kit.ArkUI';
import { APP_CARD_RADIUS } from '../core/book/AppAppearance';
import { AppActionGlass } from './AppNavigationGlass';
import { ThemeColors } from '../core/book/ReaderConfigStore';
import { common, bundleManager } from '@kit.AbilityKit';
import { util } from '@kit.ArkTS';

const ABOUT_LINE_SPACING: number = 2;

@Component
export struct AppAbout {
  @Prop colors: ThemeColors;
  @Prop glassLevel: number = 0;
  @Prop reduceMotion: boolean = false;
  @State private version: string = '';
  @State private license: string = '';
  @State private notice: string = '';
  @State private message: string = '';
  private noticeRequest: number = 0;

  aboutToAppear(): void {
    try {
      const info = bundleManager.getBundleInfoForSelfSync(bundleManager.BundleFlag.GET_BUNDLE_INFO_DEFAULT);
      this.version = info.versionName;
    } catch (_) { /* The introduction is still available without version metadata. */ }
  }

  private async toggleNotice(rawFile: string): Promise<void> {
    const request = ++this.noticeRequest;
    this.license = '';
    this.message = '';
    if (this.notice === rawFile) {
      this.notice = '';
      return;
    }
    this.notice = rawFile;
    try {
      const context = this.getUIContext().getHostContext() as common.UIAbilityContext;
      const bytes = await context.resourceManager.getRawFileContent(rawFile);
      if (this.noticeRequest === request) this.license = util.TextDecoder.create('utf-8').decodeToString(bytes);
    } catch (_) {
      if (this.noticeRequest === request) this.message = '无法读取许可文本。收起后可重试。';
    }
  }

  @Builder
  private sectionTitle(title: string) {
    Text(title).width('100%').fontSize(18).lineSpacing(LengthMetrics.vp(ABOUT_LINE_SPACING)).textAlign(TextAlign.JUSTIFY)
      .fontWeight(FontWeight.Medium).fontColor(this.colors.text)
  }

  @Builder
  private aboutText(text: string) {
    Text(text).width('100%').fontSize(16).lineSpacing(LengthMetrics.vp(ABOUT_LINE_SPACING)).textAlign(TextAlign.JUSTIFY).fontColor(this.colors.text)
  }

  @Builder
  private linkText(text: string) {
    Text(text).width('100%').fontSize(14).lineSpacing(LengthMetrics.vp(ABOUT_LINE_SPACING)).textAlign(TextAlign.JUSTIFY).fontColor(this.colors.secondary)
      .copyOption(CopyOptions.LocalDevice).wordBreak(WordBreak.BREAK_ALL)
  }

  @Builder
  private credit(title: string, description: string, address: string) {
    Column({ space: 4 }) {
      Text(title).width('100%').fontSize(16).lineSpacing(LengthMetrics.vp(ABOUT_LINE_SPACING)).textAlign(TextAlign.JUSTIFY)
        .fontWeight(FontWeight.Medium).fontColor(this.colors.text)
      this.aboutText(description)
      this.linkText(address)
    }.width('100%').alignItems(HorizontalAlign.Start)
  }

  @Builder
  private licenseEntry(rawFile: string, label: string) {
    Button(this.notice === rawFile ? '收起' + label : label, { buttonStyle: ButtonStyleMode.NORMAL })
      .width('100%').constraintSize({ minHeight: 46 }).fontSize(14)
      .attributeModifier(new AppActionGlass(this.glassLevel, this.colors.background, 22, this.reduceMotion))
      .accessibilityDescription('展开或收起本机保存的许可文本').onClick(() => this.toggleNotice(rawFile))
    if (this.notice === rawFile) {
      if (this.license.length > 0) {
        Text(this.license).width('100%').fontSize(14).lineSpacing(LengthMetrics.vp(ABOUT_LINE_SPACING)).textAlign(TextAlign.JUSTIFY).fontColor(this.colors.text)
          .copyOption(CopyOptions.LocalDevice).wordBreak(WordBreak.BREAK_WORD)
      } else if (this.message.length > 0) {
        this.aboutText(this.message)
      } else {
        LoadingProgress().width(24).height(24).accessibilityText('正在读取许可文本')
      }
    }
  }

  build() {
    Column({ space: 12 }) {
      Column({ space: 14 }) {
        Row({ space: 12 }) {
          Image($r('app.media.app_icon')).width(56).height(56).objectFit(ImageFit.Contain)
            .borderRadius(12).clip(true).accessibilityLevel('no')
          Column({ space: 4 }) {
            Text($r('app.string.app_name')).width('100%').fontSize(24).lineSpacing(LengthMetrics.vp(ABOUT_LINE_SPACING)).textAlign(TextAlign.JUSTIFY)
              .fontWeight(FontWeight.Bold).fontColor(this.colors.text)
            Text($r('app.string.app_codename')).width('100%').fontSize(14).lineSpacing(LengthMetrics.vp(ABOUT_LINE_SPACING)).textAlign(TextAlign.JUSTIFY)
              .fontColor(this.colors.secondary)
            if (this.version.length > 0) {
              Text(`版本 ${this.version}`).width('100%').fontSize(14).lineSpacing(LengthMetrics.vp(ABOUT_LINE_SPACING)).textAlign(TextAlign.JUSTIFY)
                .fontColor(this.colors.secondary)
            }
          }.layoutWeight(1).alignItems(HorizontalAlign.Start)
        }.width('100%')
        this.aboutText('氢阅读是面向 HarmonyOS 的原生阅读器。支持本地 TXT 和未加密 EPUB、自行导入的书源、RSS 订阅、网页转书、听书和文字朗读。')
      }.width('100%').alignItems(HorizontalAlign.Start).padding(16).borderRadius(APP_CARD_RADIUS).backgroundColor(this.colors.panel)

      Column({ space: 8 }) {
        this.sectionTitle('阅读')
        this.aboutText('原生分页排版，可调字号、行距、段距与页边距；翻页支持无动画、滑动和淡入，快速连翻时直接复用刚排好的页面。进度条本章与全书等长，拖动即可跳转。页眉集中章节、目录、书签、换源和设置，系统返回先收起当前面板。')
        this.aboutText('目录按需加载，可单独刷新而保留原有位置；书签与章节内搜索跟随进度保存。朗读按段高亮并支持跨页续读，可接系统或网络音源。')
      }.width('100%').alignItems(HorizontalAlign.Start).padding(16).borderRadius(APP_CARD_RADIUS).backgroundColor(this.colors.panel)

      Column({ space: 8 }) {
        this.sectionTitle('书架与书籍信息')
        this.aboutText('书架支持分组、拖动排序、书单与多选管理；长按封面弹出预览，可直接进入详情、多选或删除。最近阅读以轮播卡片呈现，打开后回到上次位置。删除自动缓存不会移除下载任务、手动缓存和本地书。')
        this.aboutText('书籍详情提供封面背景、评分与自定义标签，右上角刷新目录时失败会保留原目录并提示。')
      }.width('100%').alignItems(HorizontalAlign.Start).padding(16).borderRadius(APP_CARD_RADIUS).backgroundColor(this.colors.panel)

      Column({ space: 8 }) {
        this.sectionTitle('书源、订阅与网页')
        this.aboutText('可导入 Legado 书源，在线搜书与发现页共用一个书源托盘，支持锁定单个书源搜索并滚动续载结果。书源可批量校验，只有明确不可用才会标记；登录与受保护书源默认保留。浏览器延迟到真正导航时才创建内核，支持多标签、历史快照和内置过滤规则。')
      }.width('100%').alignItems(HorizontalAlign.Start).padding(16).borderRadius(APP_CARD_RADIUS).backgroundColor(this.colors.panel)

      Column({ space: 8 }) {
        this.sectionTitle('插图、音视频与屏幕适配')
        this.aboutText('章节内的插图可按原图保存到系统图库或另存为文件；章节视频支持全屏、画中画、手势调节亮度和音量。')
        this.aboutText('折叠屏展开时侧栏收窄为圆角胶囊，浮层不再遮挡内容区；手机与平板共用同一套响应式布局，浅色与暗色主题分别取色。')
      }.width('100%').alignItems(HorizontalAlign.Start).padding(16).borderRadius(APP_CARD_RADIUS).backgroundColor(this.colors.panel)

      Column({ space: 8 }) {
        this.sectionTitle('联网与隐私')
        this.aboutText('在线内容、账号与访问权限由相应的书源、网站或服务管理。网络朗读会向你选用的音源发送当前朗读文字。')
      }.width('100%').alignItems(HorizontalAlign.Start).padding(16).borderRadius(APP_CARD_RADIUS).backgroundColor(this.colors.panel)

      Column({ space: 8 }) {
        this.sectionTitle('AI 辅助开发声明')
        this.aboutText('氢阅读开发过程中使用了 OpenAI GPT‑6（gpt-6.2-sol）、Kimi 3.1 Pro 和 DeepSeek V4.1 Flash 辅助开发。')
      }.width('100%').alignItems(HorizontalAlign.Start).padding(16).borderRadius(APP_CARD_RADIUS).backgroundColor(this.colors.panel)

      Column({ space: 12 }) {
        this.sectionTitle('开源致谢')
        this.credit('React、React DOM 与 Scheduler',
          '用于内置网页阅读预览。React 与 React DOM 为 19.3.1，Scheduler 为 0.28.0。采用 MIT 许可证。',
          'https://github.com/facebook/react')
        this.licenseEntry('react_mit_notice.txt', 'React 组件许可（MIT）')
        this.credit('quick-chinese-transfer',
          '繁简转换使用 0.2.17 版字典数据。感谢上游致谢的 HanLP 与 chinese-utils。采用 Apache 2.0 许可证。',
          'https://github.com/liuyueyi/quick-chinese-transfer/tree/0.2.17')
        this.licenseEntry('rule_chinese_notice.txt', '字典出处与许可（Apache 2.0）')
      }.width('100%').alignItems(HorizontalAlign.Start).padding(16).borderRadius(APP_CARD_RADIUS).backgroundColor(this.colors.panel)

      Column({ space: 12 }) {
        this.sectionTitle('上游与设计参考')
        Column({ space: 4 }) {
          this.aboutText('Legado 社区与 Sigma（legado-E）提供了书源格式、阅读体验和规则兼容参考。两者采用 GNU GPL v3。')
          this.linkText('https://github.com/gedoor/legado')
          this.linkText('https://github.com/Luoyacheng/legado-E')
        }.width('100%').alignItems(HorizontalAlign.Start)
        this.licenseEntry('legado_gpl_v3.txt', 'Legado 与 Sigma 许可（GPL v3）')
        this.credit('Origo X', '参考了安卓端的书架布局与阅读交互。', 'https://github.com/miloquinn/origo-x')
        this.credit('Via 鸿蒙社区移植项目', '参考了浏览器的轻量功能组织。', 'https://github.com/morozov130300/via-on-HarmonyOS')
        this.credit('HarmonyOS 官方示例',
          '参考了 ImmersiveReading、SmartReach、WindowOrientation、window-pip、AudioBook 和 AVPlayer 系列示例。',
          'https://gitcode.com/HarmonyOS_Samples')
      }.width('100%').alignItems(HorizontalAlign.Start).padding(16).borderRadius(APP_CARD_RADIUS).backgroundColor(this.colors.panel)
    }.width('100%').alignItems(HorizontalAlign.Start)
  }
}
