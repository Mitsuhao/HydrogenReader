import { image } from '@kit.ImageKit';
import { util } from '@kit.ArkTS';
import { Book } from '../core/book/Book';
import { BookSource } from '../core/source/BookSource';
import { BookSourceHttpClient } from '../core/source/BookSourceHttpClient';
import { parseSourceNetworkRequest, SourceNetworkRequest, sourceRequestAddress } from '../core/source/BookSourceNetwork';
import { resolveBookSourceUrl } from '../core/source/BookSourceUrl';
import { SourceRequestCancellation } from '../core/source/SourceRequestCancellation';

@Component
export struct MediaArtworkBackdrop {
  book!: Book;
  source: BookSource | null = null;
  @Prop dark: boolean = false;
  @Prop baseColor: ResourceColor = Color.Black;
  localArtwork: (entry: Book) => string = () => '';
  onCover: (cover: image.PixelMap | null) => void = () => {};
  @State private backdrop: image.PixelMap | null = null;
  private cover: image.PixelMap | null = null;
  private request: SourceRequestCancellation = new SourceRequestCancellation();

  aboutToAppear(): void {
    this.load();
  }

  aboutToDisappear(): void {
    this.request.cancel();
    this.onCover(null);
    const cover = this.cover;
    const backdrop = this.backdrop;
    this.cover = null;
    this.backdrop = null;
    cover?.release().catch(() => {});
    backdrop?.release().catch(() => {});
  }

  private async openImage(value: string): Promise<image.ImageSource> {
    if (value.startsWith('file://') && value === this.localArtwork(this.book)) return image.createImageSource(value);
    const address = sourceRequestAddress(value.trim());
    if (address.length <= 1024 * 1024 && /^data:image\/(?:jpeg|png|webp|gif);base64,/i.test(address)) {
      const bytes = new util.Base64Helper().decodeSync(address.substring(address.indexOf(',') + 1));
      return image.createImageSource(bytes.buffer);
    }
    const base = /^https?:\/\//i.test(this.book.bookUrl) ? sourceRequestAddress(this.book.bookUrl) : this.book.origin;
    const resolved = resolveBookSourceUrl(address, base, true);
    const optionStart = value.search(/,\s*(?=\{)/);
    const input = optionStart < 0 ? resolved : resolved + value.substring(optionStart);
    const source = this.source;
    const request: SourceNetworkRequest = source === null ? {
      url: resolved, method: 'GET', headers: {}, sourceHeader: '', timeout: 10000, binary: true
    } : parseSourceNetworkRequest(input, source, '', undefined, 10000, true);
    if (request.method !== 'GET' || !/^https?:\/\//i.test(request.url)) throw new Error('无效封面地址');
    request.cancellation = this.request;
    request.trackRedirects = true;
    request.maxBinaryBytes = 4 * 1024 * 1024;
    const response = await BookSourceHttpClient.request(undefined, request);
    if (!response.successful || response.bytes === undefined || response.bytes.length === 0) {
      throw new Error('封面无法读取');
    }
    return image.createImageSource(new Uint8Array(response.bytes).buffer);
  }

  private async load(): Promise<void> {
    const covers = [this.book.customCoverUrl ?? '', this.book.coverUrl ?? '', this.localArtwork(this.book)];
    for (const value of covers.filter((item, index) => item.length > 0 && covers.indexOf(item) === index)) {
      let original: image.ImageSource | null = null;
      let cover: image.PixelMap | null = null;
      let backdrop: image.PixelMap | null = null;
      try {
        this.request.check();
        original = await this.openImage(value);
        this.request.check();
        const size = (await original.getImageInfo()).size;
        if (size.width < 1 || size.height < 1 || size.width * size.height > 32000000) continue;
        const longEdge = Math.max(size.width, size.height);
        const scale = Math.min(1, 384 / longEdge);
        cover = await original.createPixelMap({ desiredSize: {
          width: Math.max(1, Math.round(size.width * scale)), height: Math.max(1, Math.round(size.height * scale))
        } });
        this.request.check();
        // 极小的静态缩略图放大后自然柔化。播放界面不使用逐帧模糊滤镜。
        const blurScale = Math.min(1, 14 / longEdge);
        backdrop = await original.createPixelMap({ desiredSize: {
          width: Math.max(1, Math.round(size.width * blurScale)), height: Math.max(1, Math.round(size.height * blurScale))
        } });
        this.request.check();
        this.cover = cover;
        this.backdrop = backdrop;
        this.onCover(cover);
        cover = null;
        backdrop = null;
        return;
      } catch (_) {
        // 缺图时沿用阅读主题背景，替代来源仍可继续尝试。
      } finally {
        await cover?.release().catch(() => {});
        await backdrop?.release().catch(() => {});
        await original?.release().catch(() => {});
      }
    }
  }

  build() {
    Stack({ alignContent: Alignment.Top }) {
      if (this.backdrop !== null) {
        Image(this.backdrop).width('100%').height('72%').objectFit(ImageFit.Cover)
          .interpolation(ImageInterpolation.High)
        Column().width('100%').height('100%').linearGradient({ direction: GradientDirection.Bottom,
          colors: [[this.dark ? '#5C000000' : '#60FFFFFF', 0],
            [this.dark ? '#83000000' : '#9FFFFFFF', 0.26], [this.baseColor, 0.71], [this.baseColor, 1]] })
      }
    }.width('100%').height('100%').backgroundColor(this.baseColor)
      .hitTestBehavior(HitTestMode.None).accessibilityLevel('no-hide-descendants')
  }
}
