import { url } from '@kit.ArkTS';
import { image } from '@kit.ImageKit';
import { http } from '@kit.NetworkKit';
import { webview } from '@kit.ArkWeb';
import { BookSourceHttpClient } from '../core/source/BookSourceHttpClient';
import { SourceHttpResponse } from '../core/source/BookSourceNetwork';
import { SourceRequestCancellation } from '../core/source/SourceRequestCancellation';

const MAX_INLINE_BYTES: number = 12 * 1024 * 1024;
const INLINE_TIMEOUT: number = 15000;

function imageAddress(value: string, base?: string): url.URL {
  const target: url.URL = new url.URL(value, base);
  if ((target.protocol !== 'https:' && target.protocol !== 'http:') || target.username || target.password) {
    throw new Error('图片地址无效');
  }
  target.hash = '';
  return target;
}

function imageCookie(address: string): string {
  try {
    const cookie: string = webview.WebCookieManager.fetchCookieSync(address).trim();
    return /[\r\n]/.test(cookie) ? '' : cookie;
  } catch (_) {
    return '';
  }
}

function imageUserAgent(): string {
  try {
    return webview.WebviewController.getDefaultUserAgent();
  } catch (_) {
    return '';
  }
}

async function fetchPublicImage(target: url.URL, agent: string,
  cancellation: SourceRequestCancellation, cookie: string = ''): Promise<ArrayBuffer> {
  const request: http.HttpRequest = http.createHttp();
  let open: boolean = true;
  const close = (): void => {
    if (!open) return;
    open = false;
    request.destroy();
  };
  cancellation.bind(close);
  try {
    cancellation.check();
    const headers: Record<string, string> = { 'Referer': `${target.origin}/` };
    if (agent) headers['User-Agent'] = agent;
    if (cookie) headers['Cookie'] = cookie;
    const result: http.HttpResponse = await request.request(target.href, {
      method: http.RequestMethod.GET, header: headers, expectDataType: http.HttpDataType.ARRAY_BUFFER,
      usingCache: false, connectTimeout: INLINE_TIMEOUT, readTimeout: INLINE_TIMEOUT, maxLimit: MAX_INLINE_BYTES
    });
    cancellation.check();
    if (result.responseCode !== 200 || !(result.result instanceof ArrayBuffer)) {
      throw new Error('图片请求失败');
    }
    return result.result as ArrayBuffer;
  } finally {
    cancellation.bind(null);
    close();
  }
}

async function fetchPrivateImage(start: url.URL, agent: string, firstCookie: string,
  cancellation: SourceRequestCancellation): Promise<ArrayBuffer> {
  const visited: Set<string> = new Set<string>();
  const deadline: number = Date.now() + INLINE_TIMEOUT;
  const origin: string = start.origin;
  let target: url.URL = start;
  let allowCookie: boolean = true;
  let cookie: string = firstCookie;
  while (visited.size < 6) {
    cancellation.check();
    const remaining: number = deadline - Date.now();
    if (remaining <= 0 || visited.has(target.href)) throw new Error('图片重定向失败');
    visited.add(target.href);
    const headers: Record<string, string> = { 'Referer': `${target.origin}/` };
    if (agent) headers['User-Agent'] = agent;
    if (cookie) headers['Cookie'] = cookie;
    // API 19 的 NetworkKit 会自动跟随重定向。含会话的请求走现有手动重定向通道。
    const response: SourceHttpResponse = await BookSourceHttpClient.request(undefined, {
      url: target.href, method: 'GET', sourceHeader: '', direct: true, headers: headers,
      timeout: remaining, binary: true, maxBinaryBytes: MAX_INLINE_BYTES, followRedirects: false,
      cancellation: cancellation
    });
    cancellation.check();
    if (response.code === 200 && response.bytes !== undefined) return new Uint8Array(response.bytes).buffer;
    if (response.code !== 301 && response.code !== 302 && response.code !== 303 &&
      response.code !== 307 && response.code !== 308) break;
    const name: string | undefined = Object.keys(response.headers).find((key: string): boolean =>
      key.toLowerCase() === 'location');
    const location: string = name === undefined ? '' : (response.headers[name][0] ?? '').trim();
    if (!location) break;
    target = imageAddress(location, target.href);
    allowCookie = allowCookie && target.origin === origin;
    cookie = allowCookie ? imageCookie(target.href) : '';
  }
  throw new Error('图片请求失败');
}

@Component
export struct ReaderInlineImage {
  @Prop @Watch('reload') url: string = '';
  @Prop maxHeight: number = 480;
  @Prop cornerRadius: number = 10;
  @Prop dark: boolean = false;
  onTap?: (url: string) => void;
  @State private bitmap: image.PixelMap | null = null;
  @State private ratio: number = 1;
  @State private failed: boolean = false;
  private appeared: boolean = false;
  private active: SourceRequestCancellation | null = null;

  aboutToAppear(): void {
    this.appeared = true;
    this.load();
  }

  aboutToDisappear(): void {
    this.appeared = false;
    this.active?.cancel();
    this.active = null;
    this.clearBitmap();
  }

  private reload(): void {
    if (this.appeared) this.load();
  }

  private clearBitmap(): void {
    const previous: image.PixelMap | null = this.bitmap;
    this.bitmap = null;
    previous?.release().catch(() => {});
  }

  private async load(): Promise<void> {
    if (!this.appeared) return;
    this.active?.cancel();
    this.clearBitmap();
    this.failed = false;
    const cancellation: SourceRequestCancellation = new SourceRequestCancellation();
    this.active = cancellation;
    let source: image.ImageSource | null = null;
    let decoded: image.PixelMap | null = null;
    try {
      const target: url.URL = imageAddress(this.url.trim());
      const cookie: string = imageCookie(target.href);
      const agent: string = imageUserAgent();
      let buffer: ArrayBuffer;
      try {
        buffer = await fetchPublicImage(target, agent, cancellation, cookie);
      } catch (error) {
        if (cookie.length === 0) throw error instanceof Error ? error : new Error('图片请求失败');
        buffer = await fetchPrivateImage(target, agent, cookie, cancellation);
      }
      cancellation.check();
      if (buffer.byteLength === 0 || buffer.byteLength > MAX_INLINE_BYTES) throw new Error('图片大小超出范围');
      source = image.createImageSource(buffer);
      const info: image.ImageInfo = await source.getImageInfo();
      cancellation.check();
      const width: number = info.size.width;
      const height: number = info.size.height;
      if (width < 1 || height < 1 || width * height > 64 * 1024 * 1024) throw new Error('图片尺寸超出范围');
      const scale: number = Math.min(1, 1600 / width, 2400 / height);
      decoded = await source.createPixelMap({ desiredSize: {
        width: Math.max(1, Math.round(width * scale)), height: Math.max(1, Math.round(height * scale))
      } });
      cancellation.check();
      if (!this.appeared || this.active !== cancellation) return;
      this.ratio = width / height;
      this.bitmap = decoded;
      decoded = null;
    } catch (_) {
      if (this.appeared && this.active === cancellation) this.failed = true;
    } finally {
      decoded?.release().catch(() => {});
      source?.release().catch(() => {});
      if (this.active === cancellation) this.active = null;
    }
  }

  build() {
    if (this.bitmap !== null) {
      Image(this.bitmap).width('100%').aspectRatio(this.ratio).constraintSize({ maxHeight: this.maxHeight })
        .objectFit(ImageFit.Contain).borderRadius(this.cornerRadius).clip(true).draggable(false)
        .accessibilityText('章节插图').hitTestBehavior(this.onTap === undefined ? HitTestMode.None : HitTestMode.Default)
        .onClick(() => { this.onTap?.(this.url); })
    } else if (this.failed) {
      Button('图片加载失败，点按重试', { buttonStyle: ButtonStyleMode.NORMAL })
        .width('100%').height(Math.min(120, this.maxHeight)).borderRadius(this.cornerRadius)
        .fontColor(Color.White).backgroundColor(this.dark ? '#FF232326' : '#FF404047')
        .onClick(() => { this.load(); })
    } else {
      Column().width('100%').height(Math.min(120, this.maxHeight)).borderRadius(this.cornerRadius)
        .backgroundColor(this.dark ? '#FF242428' : '#FFE9E9EE').accessibilityText('正在加载章节插图')
    }
  }
}
