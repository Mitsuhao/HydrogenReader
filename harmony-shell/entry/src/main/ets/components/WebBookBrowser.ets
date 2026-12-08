import { APP_MOTION_DAMPING_KEY, DEFAULT_APP_MOTION_DAMPING } from '../core/book/AppAppearance';
import { AppActionGlass } from './AppNavigationGlass';
import { appRevealTransition } from './AppPageMotion';
import { RoundBackButton } from './RoundBackButton';
import { ThemeColors } from '../core/book/ReaderConfigStore';
import { webview } from '@kit.ArkWeb';
import { common } from '@kit.AbilityKit';
import { util } from '@kit.ArkTS';
import { WebBookChapter, WebBookLink, WebBookPage, mergeWebBookChapters, parseWebBookPage,
  parseWebBookUrl } from '../core/book/WebBook';

@Component
export struct WebBookBrowser {
  @Prop glassLevel: number = 0;
  @Prop appIconBlur: number = 1;
  @Prop appIconDark: boolean = false;
  @Prop reduceMotion: boolean = false;
  @StorageProp(APP_MOTION_DAMPING_KEY) private motionDamping: number = DEFAULT_APP_MOTION_DAMPING;
  @Prop appColors: ThemeColors | null = null;
  @Link preview: boolean;
  initialPage: WebBookPage | null = null;
  initialAddress: string = '';
  openInBrowser: (address: string) => void = () => {};
  save: (address: string, title: string, author: string, chapters: WebBookChapter[]) => Promise<void> = async () => {};
  @State private address: string = '';
  @State private initialUrl: string = '';
  @State private loaded: boolean = false;
  @State private working: boolean = false;
  @State private saving: boolean = false;
  @State private error: string = '';
  @State private title: string = '';
  @State private author: string = '';
  @State private pageChapters: WebBookChapter[] = [];
  @State private links: WebBookLink[] = [];
  @State private selectedText: string = '';
  @State private draft: WebBookChapter[] = [];
  private readonly browser: webview.WebviewController = new webview.WebviewController();
  private pageUrl: string = '';
  private sourceUrl: string = '';
  private generation: number = 0;
  private active: boolean = true;
  private loadingFailed: boolean = false;

  private actionGlass(primary: boolean = false): AppActionGlass {
    const fill = primary ? (this.appColors?.accent ?? '#FF0A59F7') : (this.appColors?.panel ?? '#FFFFFFFF');
    return new AppActionGlass(this.glassLevel, fill, 22, this.reduceMotion, primary, undefined, !this.appIconDark);
  }

  aboutToAppear(): void {
    const address = parseWebBookUrl(this.initialAddress);
    if (this.initialPage !== null && address) {
      this.applyExtractedPage(this.initialPage, address);
    }
  }

  private applyExtractedPage(page: WebBookPage, address: string): void {
    this.pageUrl = address;
    if (!this.sourceUrl) this.sourceUrl = address.split('#')[0];
    if (!this.title) this.title = page.bookTitle || address;
    if (!this.author) this.author = page.author;
    this.pageChapters = page.chapters;
    this.links = page.links;
    this.selectedText = page.chapters[0]?.text ?? '';
    this.preview = true;
  }

  aboutToDisappear(): void {
    this.active = false;
    this.generation++;
    if (this.initialUrl) {
      try { this.browser.stop(); } catch (_) {}
    }
  }

  private navigate(value: string): void {
    const address: string = parseWebBookUrl(value);
    if (!address) {
      this.error = '请输入有效的 HTTP 或 HTTPS 网页地址';
      return;
    }
    this.error = '';
    this.preview = false;
    this.address = address;
    this.loadingFailed = false;
    if (!this.initialUrl) {
      this.initialUrl = address;
    } else {
      try { this.browser.loadUrl(address); } catch (_) { this.error = '无法打开该网页'; }
    }
  }

  private goBackWeb(): void {
    try {
      if (this.browser.accessBackward()) {
        this.browser.backward();
      } else {
        this.error = '没有上一页';
      }
    } catch (_) {
      this.error = '网页尚未打开';
    }
  }

  private async extract(): Promise<void> {
    if (!this.loaded || this.working || !this.pageUrl || this.loadingFailed) return;
    this.working = true;
    this.error = '';
    const generation: number = this.generation;
    try {
      const address: string = parseWebBookUrl(this.browser.getUrl()) || this.pageUrl;
      const context: common.UIAbilityContext = this.getUIContext().getHostContext() as common.UIAbilityContext;
      const script: Uint8Array = context.resourceManager.getRawFileContentSync('web_book_extract.js');
      const raw: string = await this.browser.runJavaScript(util.TextDecoder.create('utf-8').decodeToString(script));
      if (!this.active || generation !== this.generation) return;
      const page: WebBookPage = parseWebBookPage(raw, address);
      if (page.chapters.length === 0 && page.links.length === 0) {
        this.error = '此页未识别到可读正文或目录。可先在网页中打开一章。';
        return;
      }
      this.applyExtractedPage(page, address);
    } catch (_) {
      if (this.active && generation === this.generation) this.error = '无法提取此页，请刷新网页后重试';
    } finally {
      if (this.active) this.working = false;
    }
  }

  private addPage(): void {
    try {
      this.draft = mergeWebBookChapters(this.draft, this.pageChapters);
    } catch (error) {
      this.error = error instanceof Error ? error.message : '无法添加该页正文';
    }
  }

  private async saveDraft(): Promise<void> {
    if (this.saving || !this.title.trim()) return;
    this.error = '';
    if (this.draft.length === 0) this.addPage();
    if (this.error || this.draft.length === 0) return;
    this.saving = true;
    try {
      await this.save(this.sourceUrl, this.title, this.author, this.draft);
    } catch (error) {
      if (this.active) this.error = error instanceof Error ? error.message : '无法保存到书架';
    } finally {
      if (this.active) this.saving = false;
    }
  }

  @Builder
  private buildPreview() {
    Scroll() {
      Column({ space: 10 }) {
        TextInput({ text: this.title, placeholder: '书名' }).maxLength(160)
          .accessibilityText('书名').onChange((value: string) => { this.title = value; })
        Text(this.pageUrl).fontSize(12).fontColor(this.appColors?.secondary ?? $r('app.color.secondary_text')).maxLines(2)
        Row({ space: 8 }) {
          Button(this.draft.length > 0 ? '保存目录并阅读' : '加入书架并阅读').attributeModifier(this.actionGlass(true))
            .enabled(!this.saving && !!this.title.trim() && this.pageChapters.length + this.draft.length > 0)
            .onClick(() => { this.saveDraft(); })
        }.width('100%')
        if (this.pageChapters.length > 0) {
          Text(`本页正文 · ${this.pageChapters.length} 章`).fontWeight(FontWeight.Medium)
          ForEach(this.pageChapters, (chapter: WebBookChapter) => {
            Button(chapter.title, { buttonStyle: ButtonStyleMode.TEXTUAL })
              .width('100%').onClick(() => { this.selectedText = chapter.text; })
          }, (chapter: WebBookChapter, index: number) => `${index}:${chapter.url}`)
          if (this.initialPage === null) {
            Button('将本页加入待保存目录').attributeModifier(this.actionGlass())
              .enabled(!this.saving).onClick(() => { this.addPage(); })
          }
          Text(this.selectedText.slice(0, 1800)).width('100%').fontSize(15).lineHeight(24)
        }
        if (this.draft.length > 0) {
          Text(`待保存目录 · ${this.draft.length} 章`).fontWeight(FontWeight.Medium)
          ForEach(this.draft, (chapter: WebBookChapter, index: number) => {
            Row() {
              Text(chapter.title).layoutWeight(1).fontSize(14)
              Button('移除').attributeModifier(this.actionGlass()).enabled(!this.saving)
                .onClick(() => { this.draft = this.draft.filter((_: WebBookChapter, i: number) => i !== index); })
            }.width('100%')
          }, (chapter: WebBookChapter) => `${chapter.url}:${chapter.title}`)
        }
        if (this.links.length > 0) {
          Text('网页目录链接').fontWeight(FontWeight.Medium)
          Text(this.initialPage === null ? '打开章节并提取正文，可将多页加入同一本书。' :
            '打开章节后，可从浏览器重新转书。').fontSize(13)
            .fontColor(this.appColors?.secondary ?? $r('app.color.secondary_text'))
          ForEach(this.links, (link: WebBookLink) => {
            Button(link.title, { buttonStyle: ButtonStyleMode.TEXTUAL }).width('100%')
              .enabled(!this.saving).onClick(() => {
                if (this.initialPage === null) this.navigate(link.url);
                else this.openInBrowser(link.url);
              })
          }, (link: WebBookLink) => link.url)
        }
      }.width('100%').alignItems(HorizontalAlign.Start)
    }.layoutWeight(1).width('100%').align(Alignment.Top).scrollBar(BarState.Off)
      .transition(appRevealTransition(this.motionDamping, this.reduceMotion, -6))
  }

  build() {
    Column({ space: 8 }) {
      if (!this.preview) {
        Row({ space: 8 }) {
          TextInput({ text: this.address, placeholder: '输入小说网页地址' }).type(InputType.URL)
            .layoutWeight(1).maxLength(2048).onChange((value: string) => { this.address = value; })
            .onSubmit(() => { this.navigate(this.address); })
          Button('打开').attributeModifier(this.actionGlass()).onClick(() => { this.navigate(this.address); })
        }.width('100%')
        Row({ space: 8 }) {
          RoundBackButton({ description: '网页后退', available: !!this.initialUrl,
            appIconBlur: this.appIconBlur, appIconDark: this.appIconDark,
            arrowColor: this.appColors?.text ?? $r('app.color.status_text'),
            circleColor: this.appColors?.panel ?? $r('app.color.card_background'),
            action: (): void => this.goBackWeb() })
          Button(this.working ? '正在提取…' : '预览转书').attributeModifier(this.actionGlass()).enabled(this.loaded && !this.working)
            .onClick(() => { this.extract(); })
        }.width('100%')
      }
      if (this.error) Text(this.error).width('100%').fontSize(13).fontColor(this.appColors?.secondary ?? $r('app.color.secondary_text'))
      if (this.initialUrl) {
        Web({ src: this.initialUrl, controller: this.browser, incognitoMode: true })
          .verticalScrollBarAccess(false)
          .fileAccess(false).mixedMode(MixedMode.None).javaScriptAccess(true).domStorageAccess(false)
          .multiWindowAccess(false).allowWindowOpenMethod(false)
          .geolocationAccess(false)
          .onPermissionRequest((event) => { event.request.deny(); })
          .onShowFileSelector((event) => {
            event.result.handleFileList([]);
            return true;
          })
          .onLoadIntercept((event) => event.data.isMainFrame() && !parseWebBookUrl(event.data.getRequestUrl()))
          .onPageBegin(() => {
            this.generation++;
            this.loaded = false;
            this.loadingFailed = false;
            this.error = '';
          })
          .onPageEnd((event) => {
            if (this.loadingFailed) return;
            this.pageUrl = parseWebBookUrl(event.url);
            this.loaded = !!this.pageUrl;
            if (this.pageUrl) this.address = this.pageUrl;
          })
          .onErrorReceive((event) => {
            if (event.request.isMainFrame()) {
              this.loadingFailed = true;
              this.error = '网页加载失败，请检查地址或网络后重试';
            }
          })
          .onHttpErrorReceive((event) => {
            if (event.request.isMainFrame()) {
              this.loadingFailed = true;
              this.error = `网页服务器返回 HTTP ${event.response.getResponseCode()}`;
            }
          })
          .width('100%').layoutWeight(1).visibility(this.preview ? Visibility.None : Visibility.Visible)
      }
      if (this.preview) this.buildPreview()
    }.width('100%').layoutWeight(1)
  }
}
