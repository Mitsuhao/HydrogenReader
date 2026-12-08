import { colorOn } from '../core/book/AppAppearance';
import { APP_SCROLL_BAR_GUTTER, AppScrollBar } from './AppScrollBar';
import { READER_TAP_SIDE_DEFAULT, readerGridTapAction, READER_TAP_MENU, READER_TAP_NEXT, READER_TAP_PREVIOUS } from '../core/book/ReaderConfigStore';
import { GlassButtonStyle } from './ImmersiveControls';
import { IMMERSIVE_LEVEL_KEY } from '../core/book/AppAppearance';
import { common } from '@kit.AbilityKit';
import { image } from '@kit.ImageKit';
import { SourceRequestCancellation } from '../core/source/SourceRequestCancellation';
import { GallerySaveDestination, saveVisualOriginal } from '../core/media/ChapterMediaAccess';
import { VisualChapter, VisualPage, VisualProgress } from '../core/media/VisualChapter';
import { ReaderPalette, mediaPalette, readerPalette } from '../core/book/ReaderPalette';

interface GalleryFeedItem {
  key: string;
  chapter: VisualChapter;
  page: number;
  entry: VisualPage;
}

interface GalleryImageLoad {
  cancellation: SourceRequestCancellation;
  result: Promise<image.PixelMap>;
}

class GalleryFeedSource implements IDataSource {
  items: GalleryFeedItem[] = [];
  private readonly listeners = new Set<DataChangeListener>();

  totalCount(): number {
    return this.items.length;
  }

  getData(index: number): GalleryFeedItem {
    return this.items[index];
  }

  registerDataChangeListener(listener: DataChangeListener): void {
    this.listeners.add(listener);
  }

  unregisterDataChangeListener(listener: DataChangeListener): void {
    this.listeners.delete(listener);
  }

  append(items: GalleryFeedItem[], dropFromStart: number): void {
    const operations: DataOperation[] = [{ type: DataOperationType.ADD, index: this.items.length, count: items.length }];
    if (dropFromStart > 0) operations.push({ type: DataOperationType.DELETE, index: 0, count: dropFromStart });
    this.items = this.items.slice(dropFromStart).concat(items);
    this.listeners.forEach((listener: DataChangeListener) => listener.onDatasetChange(operations));
  }
}

const GALLERY_BUFFER_BYTES: number = 24 * 1024 * 1024;

export class GalleryActions {
  turn: (direction: number) => void = () => {};
  zoom: () => void = () => {};
}

@Component
export struct ChapterGallery {
  actions: GalleryActions = new GalleryActions();
  onPage: (index: number, count: number, chapter: VisualChapter) => void = () => {};
  onCenter: () => void = () => {};
  onChapter: (direction: number) => void = () => {};
  loadNextChapter: (chapter: VisualChapter, cancellation: SourceRequestCancellation) => Promise<VisualChapter | null> =
    async () => null;
  onFeedChapter: (chapter: VisualChapter) => void = () => {};
  onScrollActivity: (delta: number, state: ScrollState) => void = () => {};
  @Prop @Watch('changePrefetch') prefetchImages: boolean = true;
  sharedControls: boolean = false;
  startAtEnd: boolean = false;
  @Prop @Watch('changeMode') pageMode: number = 1;
  @Prop tapZoneLeft: number = READER_TAP_SIDE_DEFAULT;
  @Prop tapZoneRight: number = READER_TAP_SIDE_DEFAULT;
  @Prop tapZoneActions: number[] = [];
  @StorageProp(IMMERSIVE_LEVEL_KEY) private immersiveLevel: number = 0;
  chapter!: VisualChapter;
  @Prop themeIndex: number = -1;
  @Prop paletteOverride: ReaderPalette | null = null;
  @State private page: number = 0;
  @State private ready: boolean = false;
  @State private bitmap: image.PixelMap | null = null;
  @State private loading: boolean = true;
  @State private error: string = '';
  @State private zoom: number = 1;
  private readonly feedSource = new GalleryFeedSource();
  private feedLastVisible: number = -1;
  @State private feedPreloadKey: string = '';
  @State private feedLoadingNext: boolean = false;
  @State private feedHasNext: boolean = false;
  private feedChapter: VisualChapter | null = null;
  private feedIndex: number = 0;
  private feedRequest: SourceRequestCancellation | null = null;
  private feedAttempt: string = '';
  private readonly scroller: Scroller = new Scroller();
  private readonly feedScroller: Scroller = new Scroller();
  private feedTracking: boolean = false;
  private progress: VisualProgress | null = null;
  private revision: number = 0;
  private readonly pageImages = new Map<number, image.PixelMap>();
  private readonly pageLoads = new Map<number, GalleryImageLoad>();
  private preloadTimer: number = -1;
  private progressTimer: number = -1;
  private tapWidth: number = 0;
  private tapHeight: number = 0;
  private lastSavedPage: number = -1;
  private lastSavedChapter: string = '';
  private visiblePage: number = -1;
  private originalRequest: SourceRequestCancellation | null = null;
  private active: boolean = false;

  aboutToAppear(): void {
    this.active = true;
    this.feedSource.items = this.makeFeedItems(this.chapter);
    this.feedHasNext = this.chapter.hasNext;
    const context = this.getUIContext().getHostContext() as common.UIAbilityContext;
    this.progress = new VisualProgress(context);
    this.actions.turn = (direction: number): void => { this.turn(direction); };
    this.actions.zoom = (): void => {
      if (this.pageMode === 1 && this.bitmap !== null) this.zoom = this.zoom === 1 ? 1.5 : 1;
    };
    const revision: number = this.revision;
    this.progress.load(this.chapter.key).then((position: number): void => {
      if (this.revision !== revision || this.chapter.pages.length === 0) return;
      this.page = this.startAtEnd ? this.chapter.pages.length - 1 :
        this.chapter.selectedPage ?? Math.min(Math.floor(position), this.chapter.pages.length - 1);
      this.feedIndex = this.page;
      this.ready = true;
      if (this.pageMode === 1) this.show(this.page);
      else this.reportPage(this.page);
    });
  }

  aboutToDisappear(): void {
    this.active = false;
    this.originalRequest?.cancel();
    this.originalRequest = null;
    if (this.ready) this.savePage();
    this.cancelFeedWork();
    this.revision++;
    this.actions.turn = () => {};
    this.actions.zoom = () => {};
    this.clearImage();
  }

  private currentVisual(): VisualChapter {
    return this.feedChapter ?? this.chapter;
  }

  private clearImage(): void {
    clearTimeout(this.preloadTimer);
    this.preloadTimer = -1;
    for (const load of this.pageLoads.values()) load.cancellation.cancel();
    this.pageLoads.clear();
    this.bitmap = null;
    for (const bitmap of this.pageImages.values()) bitmap.release().catch(() => {});
    this.pageImages.clear();
  }

  private cancelFeedWork(): void {
    this.feedRequest?.cancel();
    this.feedRequest = null;
    this.feedLoadingNext = false;
    this.feedAttempt = '';
  }

  private changePrefetch(): void {
    if (this.prefetchImages) return;
    clearTimeout(this.preloadTimer);
    this.preloadTimer = -1;
    this.cancelPagedLoadsExcept(this.page);
    this.cancelFeedWork();
  }

  private changeMode(): void {
    if (!this.ready) return;
    this.savePage(this.pageMode === 0 ? this.visiblePage : this.page);
    if (this.pageMode === 0) {
      this.revision++;
      this.clearImage();
      const key = this.currentVisual().key;
      const at = this.feedSource.items.findIndex((entry: GalleryFeedItem): boolean => entry.chapter.key === key && entry.page === this.page);
      if (at >= 0) this.feedIndex = at;
    } else {
      this.cancelFeedWork();
      this.show(this.page);
    }
  }

  private reportPage(index: number): void {
    this.page = index;
    const chapter = this.currentVisual();
    this.onPage(index, chapter.pages.length, chapter);
  }

  private savePage(index: number = this.pageMode === 1 ? this.visiblePage : this.page): void {
    clearTimeout(this.progressTimer);
    this.progressTimer = -1;
    const key = this.currentVisual().key;
    if (index < 0 || (this.lastSavedChapter === key && this.lastSavedPage === index)) return;
    this.lastSavedChapter = key;
    this.lastSavedPage = index;
    this.progress?.save(key, index);
  }

  private queueSavePage(): void {
    clearTimeout(this.progressTimer);
    this.progressTimer = setTimeout(() => this.savePage(), 350);
  }

  private restoreFeedPage(): void {
    this.feedTracking = false;
    this.feedScroller.scrollToIndex(this.feedIndex, false, ScrollAlign.CENTER);
  }

  private makeFeedItems(chapter: VisualChapter): GalleryFeedItem[] {
    return chapter.pages.map((entry: VisualPage, index: number): GalleryFeedItem => ({
      key: `${chapter.key}:${index}`, chapter: chapter, page: index, entry: entry
    }));
  }

  private setFeedLastVisible(index: number): void {
    this.feedLastVisible = Math.min(index, this.feedSource.items.length - 1);
    this.feedPreloadKey = this.feedSource.items[this.feedLastVisible + 1]?.key ?? '';
  }

  private followScroll(center: number): void {
    if (!this.feedTracking || center < 0 || this.feedSource.items.length === 0) return;
    const index = Math.min(center, this.feedSource.items.length - 1);
    const item = this.feedSource.items[index];
    const changedChapter = item.chapter.key !== this.currentVisual().key;
    if (changedChapter) {
      this.savePage();
      this.feedChapter = item.chapter;
      this.onFeedChapter(item.chapter);
    }
    this.feedIndex = index;
    if (changedChapter || item.page !== this.page) this.reportPage(item.page);
  }

  private async extendFeed(explicit: boolean): Promise<void> {
    const current = this.currentVisual();
    const tail = this.feedSource.items[this.feedSource.items.length - 1];
    if (!this.active || this.pageMode !== 0 || !current.hasNext || this.feedRequest !== null ||
      tail?.chapter.key !== current.key || (!explicit && (!this.prefetchImages || this.feedAttempt === current.key))) return;
    this.feedAttempt = current.key;
    const request = new SourceRequestCancellation();
    this.feedRequest = request;
    this.feedLoadingNext = true;
    try {
      const next = await this.loadNextChapter(current, request);
      request.check();
      if (this.feedRequest !== request || this.currentVisual().key !== current.key) return;
      if (next === null || next.pages.length === 0 || next.key === current.key) {
        if (explicit) this.onChapter(1);
        return;
      }
      const start = this.feedSource.items.findIndex((item: GalleryFeedItem): boolean => item.chapter.key === current.key);
      const previousKey = start > 0 ? this.feedSource.items[start - 1].chapter.key : current.key;
      const keepFrom = Math.max(0, this.feedSource.items.findIndex((item: GalleryFeedItem): boolean => item.chapter.key === previousKey));
      this.feedIndex = Math.max(0, this.feedIndex - keepFrom);
      const lastVisible = Math.max(-1, this.feedLastVisible - keepFrom);
      this.feedSource.append(this.makeFeedItems(next), keepFrom);
      this.setFeedLastVisible(lastVisible);
      this.feedHasNext = next.hasNext;
    } catch (_) {
      if (explicit && this.feedRequest === request) this.onChapter(1);
    } finally {
      if (this.feedRequest === request) {
        this.feedRequest = null;
        this.feedLoadingNext = false;
      }
    }
  }

  private turn(direction: number): void {
    if (!this.ready || this.pageMode !== 1 || direction === 0) return;
    const chapter = this.currentVisual();
    const target = this.page + (direction > 0 ? 1 : -1);
    if (target >= 0 && target < chapter.pages.length) this.show(target);
    else if ((direction > 0 && chapter.hasNext) || (direction < 0 && chapter.hasPrevious)) {
      this.savePage();
      this.onChapter(direction);
    }
  }

  private tapPage(x: number, y: number, scrolling: boolean): void {
    if (!this.ready || this.tapWidth <= 0 || this.tapHeight <= 0) return;
    const fraction = x / this.tapWidth;
    if (!this.sharedControls || (scrolling && this.tapZoneActions.length === 0)) {
      this.onCenter();
      return;
    }
    const action = this.tapZoneActions.length === 9 ? readerGridTapAction(this.tapZoneActions, fraction, y / this.tapHeight) :
      fraction < this.tapZoneLeft ? READER_TAP_PREVIOUS : fraction >= 1 - this.tapZoneRight ? READER_TAP_NEXT : READER_TAP_MENU;
    if (action === READER_TAP_MENU) this.onCenter();
    else if (action === READER_TAP_NEXT || action === READER_TAP_PREVIOUS) {
      if (scrolling) this.feedScroller.scrollPage({ next: action === READER_TAP_NEXT });
      else this.turn(action === READER_TAP_NEXT ? 1 : -1);
    }
  }

  private measureTapArea(area: Area): void {
    this.tapWidth = Number(area.width);
    this.tapHeight = Number(area.height);
  }

  private confirmSaveImage(page: number, chapter: VisualChapter = this.currentVisual()): void {
    if (!this.active || this.originalRequest !== null || chapter.pages[page]?.kind !== 'image' ||
      chapter.loadOriginalImage === undefined) return;
    this.getUIContext().showAlertDialog({ title: '保存原图', message: `是否保存第 ${page + 1} 页的原图？`,
      buttonDirection: DialogButtonDirection.VERTICAL,
      buttons: [
        { value: '保存到系统图库', action: (): void => { void this.saveOriginalImage(chapter, page, 'gallery'); } },
        { value: '保存到文件夹', action: (): void => { void this.saveOriginalImage(chapter, page, 'file'); } },
        { value: '取消', action: (): void => {} }
      ] });
  }

  private async saveOriginalImage(chapter: VisualChapter, page: number, destination: GallerySaveDestination): Promise<void> {
    const load = chapter.loadOriginalImage;
    if (!this.active || (this.currentVisual().key !== chapter.key &&
      !this.feedSource.items.some((item: GalleryFeedItem): boolean => item.chapter.key === chapter.key)) || this.originalRequest !== null || load === undefined) return;
    const cancellation = new SourceRequestCancellation();
    this.originalRequest = cancellation;
    try {
      const context = this.getUIContext().getHostContext() as common.UIAbilityContext;
      const bytes = await load(page, cancellation);
      cancellation.check();
      const saved = await saveVisualOriginal(context, chapter.title, page, bytes, cancellation, destination);
      if (this.originalRequest === cancellation) {
        const message = !saved ? '已取消保存' : destination === 'gallery' ? '原图已保存到系统图库' : '已保存原图';
        this.getUIContext().getPromptAction().showToast({ message: message });
      }
    } catch (error) {
      if (this.originalRequest === cancellation) this.getUIContext().getPromptAction().showToast({
        message: error instanceof Error ? error.message : '原图保存失败'
      });
    } finally {
      if (this.originalRequest === cancellation) this.originalRequest = null;
    }
  }

  private trimPageImages(index: number): void {
    let budget = GALLERY_BUFFER_BYTES - (this.pageImages.get(index)?.getPixelBytesNumber() ?? 0);
    this.pageImages.forEach((bitmap: image.PixelMap, page: number) => {
      if (page === index) return;
      const bytes = bitmap.getPixelBytesNumber();
      if (Math.abs(page - index) > 1 || bytes > budget) {
        this.pageImages.delete(page);
        bitmap.release().catch(() => {});
      } else {
        budget -= bytes;
      }
    });
  }

  private cancelPagedLoadsExcept(index: number): void {
    this.pageLoads.forEach((load: GalleryImageLoad, page: number) => {
      if (page === index) return;
      this.pageLoads.delete(page);
      load.cancellation.cancel();
    });
  }

  private loadPagedImage(chapter: VisualChapter, page: number): Promise<image.PixelMap> {
    const cached = this.pageImages.get(page);
    if (cached !== undefined) return Promise.resolve(cached);
    const pending = this.pageLoads.get(page);
    if (pending !== undefined) return pending.result;
    const cancellation = new SourceRequestCancellation();
    const result = chapter.loadImage(page, cancellation, true).then(async (bitmap: image.PixelMap) => {
      if (this.pageLoads.get(page)?.cancellation !== cancellation) {
        await bitmap.release();
        throw new Error('图片请求已取消');
      }
      this.pageImages.set(page, bitmap);
      return bitmap;
    }).finally(() => {
      if (this.pageLoads.get(page)?.cancellation === cancellation) this.pageLoads.delete(page);
    });
    this.pageLoads.set(page, { cancellation: cancellation, result: result });
    return result;
  }

  private queueNextImage(index: number, direction: number): void {
    if (!this.prefetchImages || !this.active) return;
    const chapter = this.currentVisual();
    const target = index + direction;
    if (chapter.pages[target]?.kind !== 'image' || this.pageImages.has(target) ||
      (this.bitmap?.getPixelBytesNumber() ?? 0) >= GALLERY_BUFFER_BYTES) return;
    this.preloadTimer = setTimeout(() => {
      this.preloadTimer = -1;
      if (!this.active || !this.prefetchImages || this.pageMode !== 1 || this.page !== index) return;
      void this.loadPagedImage(chapter, target).then(() => this.trimPageImages(this.page)).catch(() => {});
    }, 180);
  }

  /** A pending adjacent image becomes the visible request without another download or decode. */
  private async show(index: number): Promise<void> {
    const chapter = this.currentVisual();
    if (index < 0 || index >= chapter.pages.length) return;
    const revision = ++this.revision;
    const direction = index < this.page ? -1 : 1;
    clearTimeout(this.preloadTimer);
    this.preloadTimer = -1;
    this.cancelPagedLoadsExcept(index);
    this.bitmap = this.pageImages.get(index) ?? null;
    this.trimPageImages(index);
    this.reportPage(index);
    this.zoom = 1;
    this.error = '';
    this.scroller.scrollEdge(Edge.Top);
    const isImage = chapter.pages[index].kind === 'image';
    this.loading = isImage && this.bitmap === null;
    try {
      if (isImage && this.bitmap === null) {
        const next = await this.loadPagedImage(chapter, index);
        if (revision !== this.revision) return;
        this.bitmap = next;
      }
      this.visiblePage = index;
      this.queueSavePage();
      this.trimPageImages(index);
      this.queueNextImage(index, direction);
    } catch (_) {
      if (revision === this.revision) this.error = chapter.offlineOnly ? '此页尚未缓存，联网后可继续阅读' :
        '图片加载失败，请检查书源或网络后重试';
    } finally {
      if (revision === this.revision) this.loading = false;
    }
  }

  build() {
    Column() {
      if (!this.ready) {
        LoadingProgress().width(38).height(38).margin({ top: 40 })
        Blank()
      } else if (this.pageMode === 0) {
        this.buildFeed()
      } else {
        this.buildPage()
      }
      if (!this.sharedControls && this.ready) {
        Row({ space: 8 }) {
          Button('上一页', { type: ButtonType.Capsule }).constraintSize({ minHeight: 44 })
            .enabled(this.page > 0).onClick(() => this.turn(-1))
          Text(`${this.page + 1} / ${this.currentVisual().pages.length}`).layoutWeight(1)
            .fontColor(mediaPalette(this.themeIndex, this.paletteOverride).text)
          Button('缩放', { type: ButtonType.Capsule }).constraintSize({ minHeight: 44 })
            .onClick(() => this.actions.zoom())
          Button('下一页', { type: ButtonType.Capsule }).constraintSize({ minHeight: 44 })
            .enabled(this.page + 1 < this.currentVisual().pages.length).onClick(() => this.turn(1))
        }.width('100%').padding(8)
      }
    }.width('100%').layoutWeight(1)
  }

  @Builder
  private buildPage() {
    Scroll(this.scroller) {
      if (this.loading) {
        LoadingProgress().width(38).height(38).color(mediaPalette(this.themeIndex, this.paletteOverride).accent)
          .margin({ top: 40 })
      } else if (this.error.length > 0) {
        Column({ space: 12 }) {
          Text(this.error).fontColor(mediaPalette(this.themeIndex, this.paletteOverride).text)
          Button('重试').attributeModifier(new GlassButtonStyle(this.immersiveLevel)).onClick(() => this.show(this.page))
        }.padding(20)
      } else if (this.bitmap !== null) {
        Image(this.bitmap).width('100%').objectFit(ImageFit.Contain)
          .scale({ x: this.zoom, y: this.zoom })
          .draggable(false)
          .accessibilityText(`漫画图片，第 ${this.page + 1} 页，长按保存原图`)
          .gesture(LongPressGesture({ repeat: false, duration: 500 }).onAction(() => this.confirmSaveImage(this.page)))
      } else {
        Text(this.currentVisual().pages[this.page]?.text ?? '').fontSize(18).lineHeight(30).width('100%').padding(20)
          .fontColor(mediaPalette(this.themeIndex, this.paletteOverride).text)
      }
    }.align(Alignment.Top).width('100%').layoutWeight(1).scrollBar(BarState.Off)
      .onDidScroll((_x: number, y: number, state: ScrollState) => this.onScrollActivity(y, state))
      .onAreaChange((_: Area, area: Area) => { this.measureTapArea(area); })
      .gesture(GestureGroup(GestureMode.Exclusive,
        PanGesture({ direction: PanDirection.Horizontal }).onActionEnd((event: GestureEvent) => {
          if (Math.abs(event.offsetX) > 50 && this.zoom === 1) this.turn(event.offsetX < 0 ? 1 : -1);
        }),
        TapGesture().onAction((event: GestureEvent) => {
          const finger = event.fingerList[0];
          if (finger !== undefined) this.tapPage(finger.localX, finger.localY, false);
        })))
  }

  @Builder
  private buildFeed() {
    List({ scroller: this.feedScroller, initialIndex: this.feedIndex }) {
      LazyForEach(this.feedSource, (item: GalleryFeedItem) => {
        ListItem() {
          GalleryFeedPage({ chapter: item.chapter, page: item.page, entry: item.entry,
            preload: this.prefetchImages && this.feedPreloadKey === item.key,
            textColor: mediaPalette(this.themeIndex, this.paletteOverride).text,
            accent: mediaPalette(this.themeIndex, this.paletteOverride).accent,
            onSaveImage: (page: number): void => this.confirmSaveImage(page, item.chapter) })
        }.width('100%')
      }, (item: GalleryFeedItem): string => item.key)
      if (this.feedHasNext) {
        ListItem() {
          if (this.feedLoadingNext) LoadingProgress().width(28).height(28).margin(16)
          else Button('下一章', { type: ButtonType.Capsule }).constraintSize({ minHeight: 44 }).margin(16)
            .onClick(() => void this.extendFeed(true))
        }.width('100%')
      }
    }.width('100%').layoutWeight(1).cachedCount(1)
      .attributeModifier(new AppScrollBar<ListAttribute>(colorOn(this.paletteOverride?.background ?? readerPalette(this.themeIndex).background) === '#FFFFFFFF')).padding({ right: APP_SCROLL_BAR_GUTTER })
      .maintainVisibleContentPosition(true)
      .onAttach(() => this.restoreFeedPage())
      .onDidScroll((delta: number, state: ScrollState) => this.onScrollActivity(delta, state))
      .onScrollStart(() => { this.feedTracking = true; })
      .onScrollIndex((_first: number, last: number, center: number) => {
        if (last >= 0) this.setFeedLastVisible(last);
        this.followScroll(center);
        if (last >= 0 && last + 2 >= this.feedSource.items.length) void this.extendFeed(false);
      })
      .onReachEnd(() => { void this.extendFeed(false); })
      .onScrollStop(() => {
        this.feedTracking = false;
        this.savePage();
      })
      .onAreaChange((_: Area, area: Area) => { this.measureTapArea(area); })
      .parallelGesture(TapGesture().onAction((event: GestureEvent) => {
        const finger = event.fingerList[0];
        if (finger !== undefined) this.tapPage(finger.localX, finger.localY, true);
      }))
  }
}

@Component
struct GalleryFeedPage {
  chapter!: VisualChapter;
  entry!: VisualPage;
  onSaveImage: (page: number) => void = () => {};
  page: number = 0;
  @Prop @Watch('updateDemand') preload: boolean = false;
  @Prop textColor: ResourceColor = Color.Black;
  @Prop accent: ResourceColor = Color.Blue;
  @State private bitmap: image.PixelMap | null = null;
  @State private ratio: number = 0.72;
  @State private error: boolean = false;
  private request: SourceRequestCancellation | null = null;
  private visible: boolean = false;

  private onVisibilityChange(isVisible: boolean): void {
    this.visible = isVisible;
    this.updateDemand();
  }

  aboutToAppear(): void {
    this.updateDemand();
  }

  private updateDemand(): void {
    if (!this.visible && !this.preload) {
      this.request?.cancel();
      this.request = null;
    } else if (this.entry.kind === 'image' && this.bitmap === null && this.request === null && !this.error) {
      void this.load();
    }
  }

  aboutToDisappear(): void {
    this.visible = false;
    this.request?.cancel();
    this.request = null;
    const bitmap = this.bitmap;
    this.bitmap = null;
    bitmap?.release().catch(() => {});
  }

  private async load(): Promise<void> {
    if ((!this.visible && !this.preload) || this.request !== null) return;
    const request = new SourceRequestCancellation();
    this.request = request;
    this.error = false;
    let next: image.PixelMap | null = null;
    try {
      next = await this.chapter.loadImage(this.page, request, true);
      request.check();
      const size = (await next.getImageInfo()).size;
      request.check();
      this.ratio = size.width / size.height;
      this.bitmap = next;
      next = null;
    } catch (_) {
      if (this.request === request) this.error = true;
    } finally {
      next?.release().catch(() => {});
      if (this.request === request) this.request = null;
    }
  }

  @Builder
  private buildEntry() {
    if (this.entry.kind === 'text') {
      Text(this.entry.text ?? '').fontSize(18).lineHeight(30).width('100%').padding(20).fontColor(this.textColor)
    } else if (this.bitmap !== null) {
      Image(this.bitmap).width('100%').aspectRatio(this.ratio).objectFit(ImageFit.Contain)
        .draggable(false)
        .accessibilityText(`漫画图片，第 ${this.page + 1} 页，长按保存原图`)
        .gesture(LongPressGesture({ repeat: false, duration: 500 }).onAction(() => this.onSaveImage(this.page)))
    } else {
      Column({ space: 12 }) {
        if (this.error) {
          Text(this.chapter.offlineOnly ? '此页尚未缓存，联网后可继续阅读' : '图片加载失败').fontColor(this.textColor)
          Button('重试').constraintSize({ minHeight: 44 }).onClick(() => this.load())
        } else {
          LoadingProgress().width(32).height(32).color(this.accent)
        }
      }.width('100%').aspectRatio(this.ratio).justifyContent(FlexAlign.Center)
    }
  }

  build() {
    Column() { this.buildEntry() }
      .width('100%').onVisibleAreaChange([0, 0.01], (_increasing: boolean, ratio: number): void => {
        this.onVisibilityChange(ratio > 0);
      })
  }
}
