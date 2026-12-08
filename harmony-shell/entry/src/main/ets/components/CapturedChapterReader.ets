import { webview } from '@kit.ArkWeb';
import { ChapterBlock } from '../core/source/ChapterMedia';
import { parseWebBookUrl } from '../core/book/WebBook';

function htmlText(value: string): string {
  return value.replace(/&/g, '&amp;').replace(/</g, '&lt;').replace(/>/g, '&gt;')
    .replace(/"/g, '&quot;').replace(/'/g, '&#39;');
}

export function capturedChapterHtml(blocks: ChapterBlock[], fontSize: number, selectText: boolean = true): string {
  const body: string[] = [];
  for (const block of blocks) {
    if (block.kind === 'text') {
      for (const paragraph of (block.text ?? '').split(/\n+/)) {
        if (paragraph.trim()) body.push(`<p>${htmlText(paragraph)}</p>`);
      }
      continue;
    }
    const address = parseWebBookUrl(block.url ?? '');
    if (!address) continue;
    const src = htmlText(address);
    if (block.kind === 'image') body.push(`<img src="${src}" alt="章节图片">`);
    if (block.kind === 'audio') body.push(`<audio controls preload="none" src="${src}"></audio>`);
    if (block.kind === 'video') body.push(`<video controls playsinline preload="none" src="${src}"></video>`);
  }
  const size = Math.min(48, Math.max(12, Math.round(fontSize) || 18));
  return `<!doctype html><html lang="zh-CN"><head><meta charset="UTF-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<meta name="referrer" content="no-referrer">
<meta http-equiv="Content-Security-Policy" content="default-src 'none'; img-src https: http:; media-src https: http:; style-src 'unsafe-inline'; base-uri 'none'; form-action 'none'">
<style>${selectText ? '' : 'p{-webkit-user-select:none;user-select:none}'}:root{color-scheme:light dark}body{margin:0 auto;padding:4px 4px 20px;max-width:48em;font: ${size}px/1.7 system-ui,sans-serif;background:transparent;overflow-wrap:anywhere}p{margin:0 0 .85em;white-space:pre-wrap}img,video,audio{display:block;max-width:100%;margin:0 auto .85em}video,audio{width:100%}video{aspect-ratio:16/9;background:#000}</style>
</head><body>${body.join('')}</body></html>`;
}

/** Only app-generated markup is displayed. ArkWeb handles media and normal cookie scoping. */
@Component
export struct CapturedChapterReader {
  blocks: ChapterBlock[] = [];
  address: string = '';
  @Prop dark: boolean = false;
  @Prop fontSize: number = 18;
  @Prop @Watch('selectionChanged') selectText: boolean = true;
  restoreY: number = 0;
  onPosition: (position: number) => void = () => {};
  private readonly web: webview.WebviewController = new webview.WebviewController();
  private restorePending: boolean = true;
  private documentLoaded: boolean = false;
  private lastPosition: number = 0;

  aboutToAppear(): void { this.lastPosition = this.restoreY; }

  private selectionChanged(): void {
    if (!this.documentLoaded) return;
    this.restorePending = true;
    this.load();
  }
  @State private error: boolean = false;

  private load(): void {
    const base = parseWebBookUrl(this.address);
    if (!base) {
      this.error = true;
      return;
    }
    try {
      this.web.loadData(capturedChapterHtml(this.blocks, this.fontSize, this.selectText), 'text/html', 'UTF-8', base);
      this.documentLoaded = true;
    } catch (_) {
      this.error = true;
    }
  }

  build() {
    Stack() {
      Web({ src: '', controller: this.web })
        .verticalScrollBarAccess(false)
        .javaScriptAccess(false).fileAccess(false).domStorageAccess(false).geolocationAccess(false)
        .mixedMode(MixedMode.None).multiWindowAccess(false).allowWindowOpenMethod(false).mediaPlayGestureAccess(true)
        .darkMode(this.dark ? WebDarkMode.On : WebDarkMode.Off).forceDarkAccess(this.dark)
        .onPermissionRequest((event) => { event.request.deny(); })
        .onShowFileSelector((event) => { event.result.handleFileList([]); return true; })
        .onLoadIntercept((event) => {
          if (!event.data.isMainFrame()) return false;
          const target = event.data.getRequestUrl();
          return target !== 'about:blank' && target !== parseWebBookUrl(this.address) && !target.startsWith('data:text/html');
        })
        .onControllerAttached(() => { this.load(); })
        .onPageEnd((event) => {
          if (!this.documentLoaded || !this.restorePending || event.url === 'about:blank') return;
          this.restorePending = false;
          if (this.lastPosition > 0) {
            try { this.web.scrollTo(0, this.lastPosition); } catch (_) {}
          }
        })
        .onScroll((event) => {
          if (!this.restorePending && Number.isFinite(event.yOffset)) {
             this.lastPosition = Math.max(0, event.yOffset);
             this.onPosition(this.lastPosition);
           }
        })
        .width('100%').height('100%').backgroundColor(Color.Transparent)
      if (this.error) Text('无法显示网页书正文').padding(12)
    }.width('100%').layoutWeight(1)
  }
}
