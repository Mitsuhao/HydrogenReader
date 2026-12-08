import { image } from '@kit.ImageKit';
import { makeCoverBackdrop } from '../core/book/BookCoverBackdrop';
import { Book } from '../core/book/Book';
import { BookSource } from '../core/source/BookSource';
import { BookSourceHttpClient } from '../core/source/BookSourceHttpClient';
import { parseSourceNetworkRequest, parseSourceNetworkRequestAt, sourceRequestAddress } from '../core/source/BookSourceNetwork';
import { decodeShelfCover, SHELF_COVER_DOWNLOAD_LIMIT, ShelfCoverCache } from '../core/book/ShelfCoverCache';
import { SourceRequestCancellation } from '../core/source/SourceRequestCancellation';
import { decodeVisualImage } from '../core/media/VisualChapter';
import { resolveBookSourceUrl } from '../core/source/BookSourceUrl';

@Component
export struct BookArtwork {
  @Prop @Watch('resetArtwork') book: Book | null = null;
  @Prop source: BookSource | null = null;
  @Prop artworkWidth: number = 66;
  @Prop artworkHeight: number = 94;
  @Prop paper: string = '#FFF4F6FA';
  @Prop ink: string = '#FF46556A';
  @Prop persistCover: boolean = false;
  @Prop @Watch('updateBackdrop') backdropEnabled: boolean = true;
  @State private cachedArtwork: string = '';
  private diskCache: ShelfCoverCache | null = null;
  localArtwork: (book: Book) => string = () => '';
  onBackdrop: ((next: image.PixelMap | null, previous: image.PixelMap | null) => void) | null = null;
  private backdrop: image.PixelMap | null = null;
  private backdropRevision: number = 0;
  @State private nativeArtwork: string = '';
  private currentArtwork: string = '';
  @State private coverBitmap: image.PixelMap | null = null;
  private coverRequest: SourceRequestCancellation | null = null;
  private visible: boolean = false;
  private candidates: string[] = [];
  private artworkKey: string = '';

  private coverAddress(value: string, book: Book): string {
    const address = sourceRequestAddress(value.trim());
    if (address.length === 0) return '';
    if (address.length <= 1024 * 1024 && /^data:image\/(?:jpeg|png|gif|webp);base64,/i.test(address)) return address;
    const base = /^https?:\/\//i.test(book.bookUrl) ? sourceRequestAddress(book.bookUrl) : book.origin;
    try {
      const resolved: string = resolveBookSourceUrl(address, base, true);
      const options: number = value.search(/,\s*(?=\{)/);
      return options < 0 ? resolved : resolved + value.substring(options);
    } catch (_) {
      return '';
    }
  }

  private resetArtwork(): void {
    const book = this.book;
    if (!this.visible) return;
    if (book === null) {
      this.artworkKey = '';
      this.candidates = [];
      this.showArtwork('');
      return;
    }
    const key = JSON.stringify([book.origin, book.bookUrl, book.tocUrl, book.customCoverUrl, book.coverUrl]);
    if (key === this.artworkKey) return;
    this.artworkKey = key;
    this.candidates = [this.coverAddress(book.customCoverUrl ?? '', book),
      this.coverAddress(book.coverUrl ?? '', book), this.localArtwork(book)]
      .filter((value, index, values) => value.length > 0 && values.indexOf(value) === index);
    this.showArtwork(this.candidates[0] ?? '');
  }

  private nextArtwork(): void {
    const previousIndex = this.candidates.indexOf(this.currentArtwork);
    if (previousIndex >= 0) this.showArtwork(this.candidates[previousIndex + 1] ?? '');
  }

  private clearCoverRequest(): void {
    this.coverRequest?.cancel();
    this.coverRequest = null;
    if (this.onBackdrop) {
      this.backdropRevision++;
      this.publishBackdrop(null);
    }
    const previous = this.coverBitmap;
    this.coverBitmap = null;
    if (previous !== null) previous.release().catch(() => {});
  }

  private publishBackdrop(next: image.PixelMap | null): void {
    const previous = this.backdrop;
    if (previous === next) return;
    this.backdrop = next;
    this.onBackdrop?.(next, previous);
    previous?.release().catch(() => {});
  }

  private updateBackdrop(): void {
    if (this.onBackdrop === null) return;
    if (!this.backdropEnabled) {
      this.backdropRevision++;
      this.publishBackdrop(null);
    } else if (this.cachedArtwork) {
      void this.prepareBackdrop(null, this.cachedArtwork);
    } else if (this.coverBitmap !== null) {
      void this.prepareBackdrop(this.coverBitmap);
    } else if (/^(?:file:\/\/|data:image\/)/i.test(this.nativeArtwork)) {
      void this.prepareBackdrop(null, this.nativeArtwork);
    }
  }

  private async prepareBackdrop(bitmap: image.PixelMap | null, path: string = ''): Promise<void> {
    if (this.onBackdrop === null || this.backdropEnabled === false) return;
    const revision = ++this.backdropRevision;
    const next = await makeCoverBackdrop(bitmap, path).catch((): image.PixelMap | null => null);
    if (revision !== this.backdropRevision) {
      next?.release().catch(() => {});
      return;
    }
    this.publishBackdrop(next);
  }

  aboutToDisappear(): void {
    this.visible = false;
    this.artworkKey = '';
    this.currentArtwork = '';
    this.nativeArtwork = '';
    this.cachedArtwork = '';
    this.clearCoverRequest();
  }

  private showArtwork(address: string): void {
    this.clearCoverRequest();
    this.cachedArtwork = '';
    this.nativeArtwork = '';
    this.currentArtwork = address;
    const url = sourceRequestAddress(address);
    const hasOptions = url !== address;
    if (this.persistCover && /^https?:\/\//i.test(url)) {
      let path: string = '';
      try {
        const cacheDir = this.getUIContext().getHostContext()?.cacheDir ?? '';
        if (cacheDir.length > 0) {
          this.diskCache = ShelfCoverCache.shared(cacheDir);
          path = this.diskCache.pathFor(this.book?.origin ?? '', address);
          if (this.diskCache.hit(path)) {
            this.cachedArtwork = path;
            if (this.onBackdrop) void this.prepareBackdrop(null, path);
            return;
          }
        }
      } catch (_) { /* If disk access is unavailable, still show the cover. */ }
      this.startCoverRequest(address, path);
    } else if (this.source && hasOptions) {
      this.startCoverRequest(address, '');
    } else {
      this.nativeArtwork = url;
      if (this.onBackdrop && /^(?:file:\/\/|data:image\/)/i.test(url)) void this.prepareBackdrop(null, url);
    }
  }

  private retryCachedArtwork(path: string): void {
    if (path !== this.cachedArtwork) return;
    this.cachedArtwork = '';
    if (this.onBackdrop) {
      this.backdropRevision++;
      this.publishBackdrop(null);
    }
    const writablePath = this.diskCache?.discard(path) === true ? path : '';
    if (this.visible) this.startCoverRequest(this.currentArtwork, writablePath);
    else this.artworkKey = '';
  }

  private startCoverRequest(address: string, path: string): void {
    const cancellation = new SourceRequestCancellation();
    this.coverRequest = cancellation;
    void this.loadCover(address, this.source, cancellation, path);
  }

  private async loadCover(address: string, source: BookSource | null,
    cancellation: SourceRequestCancellation, path: string): Promise<void> {
    try {
      const request = source ? parseSourceNetworkRequest(address, source, '', undefined, 10000, true) :
        parseSourceNetworkRequestAt(address, sourceRequestAddress(address), '', undefined, 10000, true);
      if (request.method !== 'GET' || !/^https?:\/\//i.test(request.url)) throw new Error('封面需要 HTTP GET');
      request.cancellation = cancellation;
      request.trackRedirects = true;
      request.maxBinaryBytes = this.persistCover ? SHELF_COVER_DOWNLOAD_LIMIT : 4 * 1024 * 1024;
      // Covers may point at a CDN: do not attach the source's stored login session.
      const response = await BookSourceHttpClient.request(undefined, request);
      if (!response.successful || response.bytes === undefined) throw new Error('封面加载失败');
      let bitmap: image.PixelMap;
      try {
        bitmap = this.persistCover ? await decodeShelfCover(response.bytes, cancellation) :
          await decodeVisualImage(response.bytes, cancellation);
      } catch (_) {
        if (this.coverRequest === cancellation && this.persistCover && sourceRequestAddress(address) === address) {
          // Keep the system Image fallback for formats not supported by the thumbnail decoder.
          this.coverRequest = null;
          this.nativeArtwork = address;
          return;
        }
        throw new Error('封面解码失败');
      }
      if (path.length > 0 && this.diskCache !== null) await this.diskCache.save(path, bitmap);
      if (this.coverRequest !== cancellation) {
        bitmap.release().catch(() => {});
        return;
      }
      this.coverRequest = null;
      this.coverBitmap = bitmap;
      if (this.onBackdrop) void this.prepareBackdrop(bitmap);
    } catch (_) {
      if (this.coverRequest === cancellation) this.nextArtwork();
    }
  }

  build() {
    Stack() {
      Text(this.book?.name || '书籍')
        .width('100%').maxLines(3).textOverflow({ overflow: TextOverflow.Ellipsis })
        .fontSize(this.artworkWidth < 80 ? 11 : 14).fontWeight(FontWeight.Medium)
        .textAlign(TextAlign.Center).fontColor(this.ink).padding(5)
        .accessibilityLevel('no')
      if (this.cachedArtwork.length > 0) {
        ForEach([this.cachedArtwork], (path: string) => {
          Image(`file://${path}`).syncLoad(true)
            .width(this.artworkWidth).height(this.artworkHeight).fitOriginalSize(false).objectFit(ImageFit.Cover)
            .accessibilityLevel('no').onError(() => this.retryCachedArtwork(path))
        }, (path: string): string => path)
      } else if (this.coverBitmap !== null || this.nativeArtwork.length > 0) {
        Image(this.coverBitmap ?? this.nativeArtwork)
          .width(this.artworkWidth).height(this.artworkHeight).fitOriginalSize(false).objectFit(ImageFit.Cover)
          .accessibilityLevel('no')
          .onError(() => this.nextArtwork())
      }
    }
    .width(this.artworkWidth).height(this.artworkHeight)
    .backgroundColor(this.paper).borderRadius(8).clip(true)
    .onVisibleAreaChange([0], (visible: boolean) => {
      this.visible = visible;
      if (visible) {
        this.resetArtwork();
      } else if (this.coverRequest !== null) {
        this.artworkKey = '';
        this.currentArtwork = '';
        this.clearCoverRequest();
      }
    })
  }
}
