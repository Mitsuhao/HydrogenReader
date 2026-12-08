import { common } from '@kit.AbilityKit';
import { util } from '@kit.ArkTS';
import { webview } from '@kit.ArkWeb';
import { EpubPage, EpubPublication, EPUB_ORIGIN, EPUB_READER } from '../core/book/EpubPublication';

export interface EpubReaderJob {
  id: number;
  page: EpubPage;
  publication: EpubPublication;
  location: string;
  fontSize: number;
  lineHeight: number;
  background: string;
  textColor: string;
}

interface EpubReaderEvent {
  type: string;
  value: string;
}

const READER_SCRIPT = `${EPUB_READER}reader.js`;
const DRAIN_FAST_MS = 120;
const DRAIN_IDLE_MS = 400;
const DRAIN_PORT_MESSAGE = 'legado-epub-drain-port';
const DRAIN_PORT_READY = 'drain-port-ready';
const DRAIN_WAKE_MESSAGE = 'queue-ready';

// Keep the wake signal inside the bundled reader shell. Publication frames receive no port.
export function withEpubDrainWake(script: string): string {
  const marker = 'if (pending.length < 32) pending.push({type, value});';
  if (!script.includes('const pending = [];') || !script.includes(marker)) return script;
  return script.replace('const pending = [];', `const pending = [];
    let drainWake = null;
    window.addEventListener('message', (event) => {
      if (event.data !== ${JSON.stringify(DRAIN_PORT_MESSAGE)} || event.ports.length !== 1 || drainWake) return;
      drainWake = event.ports[0];
      drainWake.postMessage(${JSON.stringify(DRAIN_PORT_READY)});
    });`).replace(marker, `if (pending.length < 32) {
      pending.push({type, value});
      if (pending.length === 1 && drainWake) {
        try { drainWake.postMessage(${JSON.stringify(DRAIN_WAKE_MESSAGE)}); } catch (_) { /* native polling remains */ }
      }
    }`);
}
const BOOK_ORIGIN = `${EPUB_ORIGIN}/book/`;
const SHELL_CSP = `default-src 'none'; script-src ${READER_SCRIPT}; style-src 'unsafe-inline'; ` +
  `frame-src ${BOOK_ORIGIN}; base-uri 'none'; form-action 'none'; object-src 'none'`;
const PUBLICATION_CSP = `default-src 'none'; script-src 'none'; style-src 'unsafe-inline' ${BOOK_ORIGIN}; ` +
  `img-src data: ${BOOK_ORIGIN}; font-src data: ${BOOK_ORIGIN}; connect-src 'none'; frame-src 'none'; ` +
  `base-uri 'none'; form-action 'none'; object-src 'none'; sandbox allow-same-origin`;

@Component
export struct EpubReaderHost {
  @Require @Prop job: EpubReaderJob;
  @Prop @Watch('syncReaderInteraction') selectText: boolean = true;
  @Prop @Watch('syncReaderInteraction') tapZoneLeft: number = 0.4;
  @Prop @Watch('syncReaderInteraction') tapZoneRight: number = 0.4;
  @Prop @Watch('syncReaderInteraction') tapZoneActions: number[] = [];
  @Prop @Watch('syncDrainVisibility') pageVisible: boolean = true;
  emit: (id: number, type: string, value: string) => void = () => {};
  private readonly controller = new webview.WebviewController();
  private started = false;
  private configured = false;
  private ready = false;
  private alive = true;
  private viewVisible = true;
  private drainReady = false;
  private draining = false;
  private wakeConnected = false;
  private wakePending = false;
  private drainDelay = DRAIN_FAST_MS;
  private events: EpubReaderEvent[] = [];
  private timer = -1;
  private watchdog = -1;
  private wakePort: webview.WebMessagePort | null = null;
  private context: common.UIAbilityContext | null = null;

  aboutToAppear(): void {
    this.context = this.getUIContext().getHostContext() as common.UIAbilityContext;
    this.syncDrainVisibility();
  }

  aboutToDisappear(): void {
    this.dispose();
    try { this.controller.stop(); } catch (_) { /* Web may be detached. */ }
  }

  private dispose(): void {
    this.alive = false;
    this.syncDrainVisibility();
    this.events = [];
    const port = this.wakePort;
    this.wakePort = null;
    try { port?.close(); } catch (_) { /* Web may be detached. */ }
  }

  private fail(): void {
    if (!this.alive) return;
    this.dispose();
    this.emit(this.job.id, 'error', '');
  }

  private visible(): boolean {
    return this.alive && this.pageVisible && this.viewVisible;
  }

  private syncDrainVisibility(): void {
    if (!this.visible()) {
      this.cancelDrainTimer();
      clearTimeout(this.watchdog);
      this.watchdog = -1;
      this.wakePending = false;
      this.drainDelay = DRAIN_FAST_MS;
      return;
    }
    if (!this.ready && this.watchdog === -1) {
      this.watchdog = setTimeout(() => { if (this.visible() && !this.ready) this.fail(); }, 12000);
    }
    this.scheduleDrain(0);
  }

  private cancelDrainTimer(): void {
    clearTimeout(this.timer);
    this.timer = -1;
  }

  private scheduleDrain(delay: number): void {
    if (!this.visible() || !this.drainReady || this.draining || this.timer !== -1) return;
    this.timer = setTimeout((): void => {
      this.timer = -1;
      this.drain();
    }, delay);
  }

  private wakeDrain(): void {
    if (!this.visible() || !this.drainReady) return;
    if (this.draining) {
      this.wakePending = true;
      return;
    }
    if (this.wakeConnected) {
      this.cancelDrainTimer();
      this.scheduleDrain(0);
      return;
    }
    if (this.drainDelay <= DRAIN_FAST_MS) return;
    this.drainDelay = DRAIN_FAST_MS;
    this.cancelDrainTimer();
    this.scheduleDrain(DRAIN_FAST_MS);
  }

  private attachWakePort(): void {
    let ports: webview.WebMessagePort[] = [];
    try {
      ports = this.controller.createWebMessagePorts();
      ports[0].onMessageEvent((message: webview.WebMessage): void => {
        if (message === DRAIN_PORT_READY) this.wakeConnected = true;
        if (message === DRAIN_WAKE_MESSAGE || message === DRAIN_PORT_READY) this.wakeDrain();
      });
      this.controller.postMessage(DRAIN_PORT_MESSAGE, [ports[1]], EPUB_ORIGIN);
      this.wakePort = ports[0];
    } catch (_) {
      for (const port of ports) {
        try { port.close(); } catch (_) { /* Keep polling if the port is unavailable. */ }
      }
    }
  }

  private response(data: ArrayBuffer | string, mime: string, code: number, policy: string): WebResourceResponse {
    const response = new WebResourceResponse();
    response.setResponseCode(code);
    response.setReasonMessage(code === 200 ? 'OK' : 'Not Found');
    response.setResponseMimeType(mime);
    response.setResponseHeader([
      { headerKey: 'Content-Security-Policy', headerValue: policy },
      { headerKey: 'X-Content-Type-Options', headerValue: 'nosniff' },
      { headerKey: 'Referrer-Policy', headerValue: 'no-referrer' },
      { headerKey: 'Cache-Control', headerValue: 'no-store' }
    ]);
    response.setResponseData(data);
    response.setResponseIsReady(true);
    return response;
  }

  private intercept(request: WebResourceRequest): WebResourceResponse {
    const url = request.getRequestUrl();
    if (this.alive && request.getRequestMethod() === 'GET') {
      if ((url === EPUB_READER && request.isMainFrame()) || (url === READER_SCRIPT && !request.isMainFrame())) {
        try {
          const asset = this.context?.resourceManager.getRawFileContentSync(url === EPUB_READER ?
            'epub_reader.html' : 'epub_reader.js');
          if (asset !== undefined && asset.length > 0) {
            if (url === EPUB_READER) return this.response(asset.slice().buffer as ArrayBuffer, 'text/html', 200, SHELL_CSP);
            const script = util.TextDecoder.create('utf-8').decodeToString(asset);
            const bytes = new util.TextEncoder().encodeInto(withEpubDrainWake(script));
            return this.response(bytes.buffer as ArrayBuffer, 'application/javascript', 200, SHELL_CSP);
          }
        } catch (_) { /* Never fall through to real transport. */ }
      } else if (!request.isMainFrame() && url.startsWith(BOOK_ORIGIN)) {
        const asset = this.job.publication.resource(url);
        if (asset !== null) return this.response(asset.data, asset.mime, 200, PUBLICATION_CSP);
      }
    }
    return this.response('', 'text/plain', 404, PUBLICATION_CSP);
  }

  private async pageEnd(url: string): Promise<void> {
    if (!this.alive) return;
    if (!this.started) {
      this.started = true;
      try { this.controller.loadUrl(EPUB_READER); } catch (_) { this.fail(); }
    } else if (!this.configured && url === EPUB_READER) {
      this.configured = true;
      const page = this.job.page;
      try {
        this.attachWakePort();
        // Location is persisted data, never source code; parse it as a string in the shell.
        await this.controller.runJavaScript(`window.epubOpen && window.epubOpen({url:${JSON.stringify(page.url)},` +
          `fixed:${page.fixed},direction:${JSON.stringify(page.direction)},` +
          `fontSize:${this.job.fontSize},lineHeight:${this.job.lineHeight},` +
          `background:${JSON.stringify(this.job.background)},textColor:${JSON.stringify(this.job.textColor)},` +
          `position:JSON.parse(${JSON.stringify(this.job.location || 'null')})})`);
        this.syncReaderInteraction();
        this.drainReady = true;
        this.scheduleDrain(0);
      } catch (_) { this.fail(); }
    }
  }

  private syncReaderInteraction(): void {
    if (!this.configured || !this.alive) return;
    this.controller.runJavaScript(`window.epubInteraction && window.epubInteraction(` +
      `${this.selectText},${this.tapZoneLeft},${this.tapZoneRight},${JSON.stringify(this.tapZoneActions)})`).catch(() => {});
  }

  private async drain(): Promise<void> {
    if (!this.visible() || this.draining) return;
    this.draining = true;
    let hadEvents = this.events.length > 0;
    let failed = false;
    try {
      if (!hadEvents) {
        const raw = await this.controller.runJavaScript('window.epubDrain && window.epubDrain()');
        if (!this.alive) return;
        const payload = JSON.parse(raw) as string;
        const batch = JSON.parse(payload) as EpubReaderEvent[];
        if (Array.isArray(batch)) this.events = batch;
        hadEvents = this.events.length > 0;
      }
      while (this.visible() && this.events.length > 0) {
        const event = this.events.shift();
        if (event === undefined) break;
        if (event.type === 'error') { this.fail(); return; }
        if (event.type === 'ready') {
          this.ready = true;
          clearTimeout(this.watchdog);
          this.watchdog = -1;
        }
        this.emit(this.job.id, event.type, event.value);
      }
    } catch (_) {
      failed = true;
    }
    finally {
      this.draining = false;
      if (this.visible()) {
        const wakePending = this.wakePending;
        this.wakePending = false;
        if (this.wakeConnected && !failed) {
          if (wakePending) this.scheduleDrain(0);
        } else {
          this.drainDelay = hadEvents || wakePending ? DRAIN_FAST_MS : Math.min(DRAIN_IDLE_MS, this.drainDelay * 2);
          this.scheduleDrain(this.drainDelay);
        }
      }
    }
  }

  build() {
    Web({ src: $rawfile('chapter_web_bootstrap.html'), controller: this.controller, incognitoMode: true })
      .verticalScrollBarAccess(false)
      .javaScriptAccess(true) // Only the trusted top-level shell runs script.
      .domStorageAccess(false).fileAccess(false).mixedMode(MixedMode.None)
      .multiWindowAccess(false).allowWindowOpenMethod(false).geolocationAccess(false)
      .onPermissionRequest((event) => { event.request.deny(); })
      .onShowFileSelector((event) => { event.result.handleFileList([]); return true; })
      .onLoadIntercept((event) => {
        const url = event.data.getRequestUrl();
        return this.started && (event.data.isMainFrame() ? this.configured || url !== EPUB_READER :
          url.split('#')[0] !== this.job.page.url.split('#')[0]);
      })
      .onInterceptRequest((event) => {
        // Some ArkWeb builds also report the initial app-bundled rawfile through interception.
        if (!this.started && event.request.isMainFrame() &&
          /^(file:\/\/\/|resource:\/\/)[^?#]*\/chapter_web_bootstrap\.html$/.test(event.request.getRequestUrl())) return null;
        return this.intercept(event.request);
      })
      .onPageEnd((event) => { this.pageEnd(event.url); })
      .onErrorReceive((event) => {
        if (this.started && event.request.isMainFrame()) this.fail();
      })
      .onRenderExited(() => { this.fail(); })
      .onVisibleAreaChange([0], (visible: boolean) => {
        this.viewVisible = visible;
        this.syncDrainVisibility();
      })
      .width('100%').height('100%')
  }
}
