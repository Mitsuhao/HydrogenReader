import { webview } from '@kit.ArkWeb';
import { ChapterWebJob, ChapterWebQueue, chapterReviewDiscoveryScript, chapterWebProbe, decodeChapterWebProbe } from '../core/source/ChapterWebRenderer';
import { legacyReviewAddress } from '../core/source/LegacyReviewMarkers';

@Component
struct ChapterWebPage {
  @Require @Prop job: ChapterWebJob = { id: -1, url: '', html: '', script: '', resourcePattern: '', policies: [] };
  queue: ChapterWebQueue = new ChapterWebQueue();
  private readonly controller: webview.WebviewController = new webview.WebviewController();
  private readonly resources: string[] = [];
  private probeTimer: number = -1;
  private probing: boolean = false;
  private ranScript: boolean = false;
  private started: boolean = false;
  private servedDocument: boolean = false;

  aboutToDisappear(): void {
    clearTimeout(this.probeTimer);
    try { this.controller.stop(); } catch (_) { /* Controller already detached. */ }
    this.queue.finish(this.job.id, '', '正文网页已关闭');
  }

  private start(): void {
    if (this.started || !this.queue.isCurrent(this.job.id)) return;
    this.started = true;
    try {
      this.controller.loadUrl(this.job.url);
      this.scheduleProbe();
    } catch (_) {
      this.queue.finish(this.job.id, '', '无法载入正文网页');
    }
  }

  private record(address: string): void {
    if (this.started && this.job.resourcePattern && this.resources.length < 256 && address.length <= 8192 &&
      /^https?:\/\//i.test(address) && address !== this.job.url && !this.resources.includes(address)) {
      this.resources.push(address);
    }
  }

  private scheduleProbe(): void {
    if (!this.queue.isCurrent(this.job.id)) return;
    clearTimeout(this.probeTimer);
    this.probeTimer = setTimeout(() => { this.probe(); }, 180);
  }

  private async probe(): Promise<void> {
    if (!this.started || this.probing || !this.queue.isCurrent(this.job.id)) return;
    this.probing = true;
    try {
      const raw: string = await this.controller.runJavaScript(chapterWebProbe(this.job.script,
        this.job.resourcePattern, this.resources, !this.ranScript, this.job.discoverReview === true));
      if (!this.queue.isCurrent(this.job.id)) return;
      const result: string[] = decodeChapterWebProbe(raw);
      if (result.length > 0) this.ranScript = true;
      if (result[0] === 'ok' && typeof result[1] === 'string') {
        this.queue.finish(this.job.id, result[1]);
      } else if (result[0] === 'error' || result[0] === 'large') {
        this.queue.finish(this.job.id, '', result[0] === 'large' ? '正文网页结果过大' : '正文网页脚本执行失败');
      }
    } catch (_) {
      // The controller may be transitioning to the chapter document.
    } finally {
      this.probing = false;
      this.scheduleProbe();
    }
  }

  build() {
    Web({ src: $rawfile('chapter_web_bootstrap.html'), controller: this.controller, incognitoMode: true })
      .javaScriptAccess(true)
      .javaScriptOnDocumentStart(this.job.discoverReview ?
        [{ script: chapterReviewDiscoveryScript(), scriptRules: ['*'] }] : [])
      .domStorageAccess(false)
      .fileAccess(false)
      .mixedMode(MixedMode.None)
      .multiWindowAccess(false)
      .allowWindowOpenMethod(false)
      .geolocationAccess(false)
      .onPermissionRequest((event) => { event.request.deny(); })
      // The parser has no interactive surface. Resolve web dialogs without interrupting the reader.
      .onAlert((event) => { event.result.handleConfirm(); return true; })
      .onConfirm((event) => { event.result.handleCancel(); return true; })
      .onPrompt((event) => { event.result.handleCancel(); return true; })
      .onBeforeUnload((event) => { event.result.handleConfirm(); return true; })
      .onShowFileSelector((event) => {
        event.result.handleFileList([]);
        return true;
      })
      .onLoadIntercept((event) => {
        const address: string = event.data.getRequestUrl();
        return event.data.isMainFrame() && this.started && (this.servedDocument || address !== this.job.url);
      })
      .onResourceLoad((event) => { if (!this.job.discoverReview) this.record(event.url); })
      .onInterceptRequest((event) => {
        if (!this.started) return null;
        if (!event.request.isMainFrame()) {
          if (!this.job.discoverReview) return null;
          const address = legacyReviewAddress(event.request.getRequestUrl(), this.job.url);
          if (address && event.request.getRequestMethod() === 'GET') {
            if (new RegExp(`^(?:${this.job.resourcePattern})$`).test(address)) {
              // The native HTTP client reads the captured URL using the book source session.
              this.queue.finish(this.job.id, address);
            } else if (/\.(?:js|mjs|css)(?:[?#]|$)/i.test(address)) {
              return null;
            }
          }
          const blocked = new WebResourceResponse();
          blocked.setResponseCode(403);
          blocked.setReasonMessage('Forbidden');
          blocked.setResponseData('');
          blocked.setResponseIsReady(true);
          return blocked;
        }
        const serveChapter = !this.servedDocument && this.queue.isCurrent(this.job.id) &&
          event.request.getRequestUrl() === this.job.url;
        // Never repeat a native chapter request in ArkWeb or pass its authentication headers to the browser.
        const response = new WebResourceResponse();
        if (serveChapter) {
          this.servedDocument = true;
          response.setResponseCode(200);
          response.setReasonMessage('OK');
          const policies: Header[] = this.job.policies.map((policy): Header => {
            return { headerKey: policy.headerKey, headerValue: policy.headerValue };
          });
          response.setResponseHeader(policies);
          response.setResponseData(this.job.html);
        } else {
          response.setResponseCode(403);
          response.setReasonMessage('Forbidden');
          response.setResponseData('');
        }
        response.setResponseMimeType('text/html');
        response.setResponseEncoding('UTF-8');
        response.setResponseIsReady(true);
        return response;
      })
      .onPageEnd(() => { if (!this.started) this.start(); })
      .onErrorReceive((event) => {
        if (this.started && event.request.isMainFrame()) this.queue.finish(this.job.id, '', '正文网页加载失败');
      })
      .onRenderExited(() => { this.queue.finish(this.job.id, '', '正文网页已停止运行'); })
      .width(1).height(1).opacity(0).hitTestBehavior(HitTestMode.None).accessibilityLevel('no')
  }
}

@Component
export struct ChapterWebHost {
  queue: ChapterWebQueue = new ChapterWebQueue();
  @State private jobs: ChapterWebJob[] = [];

  aboutToAppear(): void {
    this.queue.attach((job: ChapterWebJob | null) => {
      this.jobs = job === null ? [] : [job];
    });
  }

  aboutToDisappear(): void { this.queue.detach(); }

  build() {
    Stack() {
      ForEach(this.jobs, (job: ChapterWebJob) => {
        ChapterWebPage({ job: job, queue: this.queue })
      }, (job: ChapterWebJob) => `${job.id}`)
    }.width(1).height(1).hitTestBehavior(HitTestMode.None).accessibilityLevel('no')
  }
}
