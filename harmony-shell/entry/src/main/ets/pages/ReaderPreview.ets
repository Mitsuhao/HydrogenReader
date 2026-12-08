import { RoundBackButton } from '../components/RoundBackButton';
import { GlassButtonStyle } from '../components/ImmersiveControls';
import { IMMERSIVE_LEVEL_KEY } from '../core/book/AppAppearance';
import { appLayoutAnimation } from '../components/AppPageMotion';
import { ChapterWebHost } from '../components/ChapterWebHost';
import { ChapterWebQueue } from '../core/source/ChapterWebRenderer';
import { PlaybackBar } from '../components/PlaybackBar';
import { webview } from '@kit.ArkWeb';
import { common } from '@kit.AbilityKit';
import { BookSource } from '../core/source/BookSource';
import { BookSourceAuthStore } from '../core/source/BookSourceAuthStore';
import { BookSourceHttpClient } from '../core/source/BookSourceHttpClient';
import { RuleEvaluator } from '../core/source/RuleEvaluator';
import { VisualChapter } from '../core/media/VisualChapter';
import { ChapterGallery } from '../components/ChapterGallery';
import { ChapterVideo } from '../components/ChapterVideo';
import { ReaderBridge } from '../core/book/ReaderBridge';
import { AudioState, emptyAudioState, NativeAudioService } from '../core/media/NativeAudioService';
import { ReaderVerificationRoute } from '../core/source/ReaderVerificationRoute';
import { SourceVerificationRequest, SourceVerificationResult } from '../core/source/BookSourceVerification';

@Entry
@Component
struct ReaderPreview {
  @StorageProp('legadoPageTopInset') private pageTopInset: number = 15;
  @StorageProp(IMMERSIVE_LEVEL_KEY) private immersiveLevel: number = 0;
  @State private loadError: string = '';
  @State private visual: VisualChapter | null = null;
  @State private playback: AudioState = emptyAudioState();
  private readonly controller: webview.WebviewController = new webview.WebviewController();

  private readonly rulesController: webview.WebviewController = new webview.WebviewController();
  private readonly evaluator: RuleEvaluator = new RuleEvaluator(this.rulesController);
  private readonly bridge: ReaderBridge = new ReaderBridge(this.controller, this.evaluator);
  private readonly chapterWeb: ChapterWebQueue = new ChapterWebQueue();
  private pageLoaded: boolean = false;

  aboutToAppear(): void {
    const context = this.getUIContext().getHostContext() as common.UIAbilityContext;
    this.bridge.setChapterWeb(this.chapterWeb);
    this.bridge.configureLocal(context);
    this.bridge.setVisualHandler((chapter: VisualChapter): void => {
      this.getUIContext().animateTo(appLayoutAnimation(false),
        () => { this.visual = chapter; });
    });
    NativeAudioService.shared.subscribe((state: AudioState): void => { this.playback = state; });
    this.bridge.setNativePageHandler((section: string): Promise<void> =>
      this.getUIContext().getRouter().pushUrl({ url: 'pages/Index', params: { readerSection: section } }));
    try {
      const authStore: BookSourceAuthStore = new BookSourceAuthStore(context);
      this.evaluator.setAuthStore(authStore);
      BookSourceHttpClient.setAuthStore(authStore);
      this.evaluator.setVerificationHandler((source: BookSource, _context,
        request: SourceVerificationRequest): Promise<SourceVerificationResult> => {
        const result: Promise<SourceVerificationResult> = ReaderVerificationRoute.start(source, request);
        this.getUIContext().getRouter().pushUrl({ url: 'pages/Index', params: { readerSection: 'verification' } })
          .catch(() => ReaderVerificationRoute.cancel('无法打开书源验证页面'));
        return result;
      }, () => ReaderVerificationRoute.cancel('规则等待已结束，书源验证已取消'));
      this.evaluator.setToastHandler((source: BookSource, message: string, longDuration: boolean): void => {
        this.getUIContext().getPromptAction().showToast({
          message: source.bookSourceName + '：' + message,
          duration: longDuration ? 5000 : 2000
        });
      });
    } catch (_) {
      this.loadError = '书源服务初始化失败。';
    }
  }

  onPageShow(): void {
    // 首次 onPageShow 早于 ArkWeb 绑定，只有已加载的页面才需接收返回事件。
    if (this.pageLoaded) {
      this.notifyReader("window.dispatchEvent(new Event('legado-reader-resume'))");
    }
  }

  private async notifyReader(script: string): Promise<void> {
    try {
      await this.controller.runJavaScript(script);
    } catch (_) {
      // Web 已卸载或正在重新加载时由下次 onPageEnd 重建前端状态。
    }
  }

  aboutToDisappear(): void {
    NativeAudioService.shared.subscribe(null);
    this.pageLoaded = false;
    this.bridge.setPageActive(false);
    this.evaluator.setReady(false);
  }

  @Builder
  private ReaderWeb() {
    Stack({ alignContent: Alignment.Top }) {
      // 本地阅读页接收业务数据。书源脚本由下方独立的规则 WebView 执行。
      Web({ src: 'resource://rawfile/reader/index.html', controller: this.controller })
        .verticalScrollBarAccess(false)
        .javaScriptAccess(true)
        .domStorageAccess(false)
        .fileAccess(false)
        .blockNetwork(true)
        .mixedMode(MixedMode.None)
        .darkMode(WebDarkMode.Auto)
        .forceDarkAccess(false)
        .javaScriptProxy({
          object: this.bridge, name: 'LegadoReaderNative', methodList: ['dispatch'], controller: this.controller
        })
        .onLoadIntercept((event) => event.data.isMainFrame() &&
          !/^resource:\/\/rawfile\/reader\/index\.html(?:#.*)?$/.test(event.data.getRequestUrl()) &&
          !/^file:\/\/\/[^?#]*\/rawfile\/reader\/index\.html(?:#.*)?$/.test(event.data.getRequestUrl()))
        .onPageBegin(() => {
          this.pageLoaded = false;
          this.bridge.setPageActive(false);
        })
        .onPageEnd(() => {
          this.pageLoaded = true;
          this.bridge.setPageActive(true);
          // React 可能在 onPageEnd 之前或之后挂载，事件与标记覆盖两种顺序。
          this.notifyReader(
            "window.LegadoReaderReady = true; window.dispatchEvent(new Event('legado-reader-ready'))"
          );
        })
        .onErrorReceive((event) => {
          if (event.request.isMainFrame()) {
            this.pageLoaded = false;
            this.bridge.setPageActive(false);
            this.loadError = 'React 阅读页加载失败，请重新打包 reader/ 静态资源。';
          }
        })
        .width('100%')
        .height('100%')

      ChapterWebHost({ queue: this.chapterWeb })

      Web({ src: 'resource://rawfile/rule_sandbox.html', controller: this.rulesController })
        .javaScriptAccess(true)
        .javaScriptProxy({
          object: this.evaluator.getNativeBridge(),
          name: 'LegadoRuleBridge',
          methodList: ['request', 'loginView', 'verification', 'crypto', 'userAgent', 'refreshExplore', 'toast', 'complete'],
          controller: this.rulesController
        })
        .domStorageAccess(false)
        .fileAccess(false)
        .blockNetwork(true)
        .mixedMode(MixedMode.None)
        .onLoadIntercept((event) => event.data.isMainFrame() &&
          event.data.getRequestUrl() !== 'resource://rawfile/rule_sandbox.html')
        .onPageEnd(() => this.evaluator.setReady(true))
        .onErrorReceive((event) => {
          if (event.request.isMainFrame()) {
            this.evaluator.setReady(false);
            this.loadError = '书源规则页面加载失败。';
          }
        })
        .width(1)
        .height(1)
        .opacity(0)

      if (this.loadError.length > 0) {
        Text(this.loadError)
          .fontSize(16)
          .fontColor($r('app.color.status_text'))
          .backgroundColor($r('app.color.card_background'))
          .padding(16)
          .width('100%')
      }
    }
    .width('100%')
    .layoutWeight(1)
    .backgroundColor($r('app.color.page_background'))
  }

  onBackPress(): boolean {
    if (this.visual === null) return false;
    this.closeVisual();
    return true;
  }

  private closeVisual(direction: number = 0): void {
    this.visual = null;
    if (direction !== 0) {
      // 目录由 React 持有，原生界面只提交上一章或下一章的方向。
      this.notifyReader("window.dispatchEvent(new CustomEvent('legado-visual-chapter',{detail:" +
        direction.toString() + "}))");
    }
  }

  @Builder
  private VisualOverlay(chapter: VisualChapter) {
    Column() {
      Row() {
        RoundBackButton({ action: (): void => this.closeVisual() })
      }.width('100%').padding({ left: 12, right: 12, top: this.pageTopInset })
      Text(chapter.title).fontSize(17).maxLines(1).width('100%')
        .textOverflow({ overflow: TextOverflow.Ellipsis })
        .fontColor($r('app.color.status_text')).padding({ left: 12, right: 12, top: 8, bottom: 8 })
      if (chapter.kind === 'image') {
        ChapterGallery({ chapter: chapter })
      } else {
        ChapterVideo({ chapter: chapter })
      }
      Row({ space: 12 }) {
        Button('上一章').attributeModifier(new GlassButtonStyle(this.immersiveLevel)).enabled(chapter.hasPrevious).onClick(() => this.closeVisual(-1))
        Blank()
        Button('下一章').attributeModifier(new GlassButtonStyle(this.immersiveLevel)).enabled(chapter.hasNext).onClick(() => this.closeVisual(1))
      }.width('100%').padding({ left: 12, right: 12, top: 4, bottom: 28 })
    }
    .width('100%').height('100%')
    .backgroundColor($r('app.color.page_background'))
    .transition(TransitionEffect.OPACITY)
  }

  build() {
    Stack() {
      Column() {
        this.ReaderWeb()
        if (this.playback.phase !== 'idle') {
          PlaybackBar({ playback: this.playback })
        }
      }
      .width('100%')
      .height('100%')
      .accessibilityLevel(this.visual === null ? 'auto' : 'no-hide-descendants')
      .hitTestBehavior(this.visual === null ? HitTestMode.Default : HitTestMode.None)
      if (this.visual !== null) {
        this.VisualOverlay(this.visual)
      }
    }
    .width('100%')
    .height('100%')
    .backgroundColor($r('app.color.page_background'))
  }
}
