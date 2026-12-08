import { APP_SCROLL_BAR_GUTTER, AppScrollBar } from '../components/AppScrollBar';
import { ShelfStartup, ShelfStartupData } from '../core/book/ShelfStartup';
import { AppSymbol, appActionSymbol } from '../components/AppSymbol';
import { preferences } from '@kit.ArkData';
import { image } from '@kit.ImageKit';
import { LengthMetrics } from '@kit.ArkUI';
import { text } from '@kit.ArkGraphics2D';
import { ReaderSystemLines } from '../core/book/ReaderSystemLines';
import { PathShape } from '@ohos.arkui.shape';
import { APP_MAIN_PAGES, appMainIndex, appMotionCurve, appLayoutAnimation, appNavSlideAnimation, appNavFadeAnimation, appOverlayTransition, appRouteTransition, appDragReleaseCurve, backDragOffset, commitsBackDrag, mainNavLabelOpacity,
  mainNavScrollPosition, touchAnchor, appRevealTransition, appNoticeTransition, APP_PAGE_ENTER_MS, APP_PAGE_EXIT_MS, APP_REVEAL_MS } from '../components/AppPageMotion';
import { AppActionGlass, AppActionRow, AppControlGlass, AppNavigationGlass, AppNavigationMaterial, AppOptionGlass, LiquidGlassRim,
  AppQueryButtonGlass, appMenuOptions, supportsAppClearGlass } from '../components/AppNavigationGlass';
import { AppAbout } from '../components/AppAbout';
import { AppWallpaperBackground, AppWallpaperEditor } from '../components/AppWallpaper';
import { AppWallpaperConfig, AppWallpaperStore, emptyAppWallpaper } from '../core/book/AppWallpaperStore';
import { AppBackdropLayout, MainPageEdgeLayout, SettingsOverlayEdgeLayout, mainPageExtendsBottom } from '../components/MainPageEdgeLayout';
import { AppFoldPosture, appDialogMaxWidth, appFoldPosture, appHoverMode, appPanelMaxWidth, appSheetMaxHeight } from '../core/book/AppResponsive';
import { appPageMaxWidth, compactLandscape, MAIN_NAV_HEIGHT, MAIN_NAV_SCALE, MAIN_NAV_MAX_WIDTH, MAIN_NAV_BOTTOM_GAP, mainNavHorizontalInset,
  mainRailWidth, mainScrollTail, readerSidePanelWidth, shelfCardWidth, shelfContentWidth, shelfGridColumns,
  contentGutter, contentInset, readerBottomPanelHeight, useMainRail, useReaderSidePanel } from '../components/AdaptiveLayout';
import { BookArtwork } from '../components/BookArtwork';
import { SHELF_CAROUSEL_LIMIT, ShelfRecentCarousel, shelfCarouselHeight } from '../components/ShelfRecentCarousel';
import { bookTags, sourceBookRating, sourceBookTags } from '../core/book/BookDisplayMetadata';
import { requestShelfSmartReach, SHELF_FOREGROUND, supportsShelfSmartReach } from '../core/book/ShelfSmartReach';
import { normalizeShelfDisplay, SHELF_COLUMN_OPTIONS, SHELF_COVER_GAP, ShelfDisplay, ShelfDisplayStore,
  shelfCoverWidth } from '../core/book/ShelfDisplay';
import { ReaderChapterHeading } from '../components/ReaderChapterHeading';
import { ReaderLayoutEditor } from '../components/ReaderLayoutEditor';
import { ReaderPageBand } from '../components/ReaderPageBand';
import { ReaderWindowSettings } from '../core/book/ReaderWindowSettings';
import { BrowserBookmarkMerge, BrowserEntry } from '../core/browser/BrowserStore';
import { ReaderActionButton, ReaderToolbarGlass, readerControlInk } from '../components/ReaderActionButton';
import { readerBookProgress, readerProgressPercent } from '../core/book/ReaderControlProgress';
import { ChapterGallery, GalleryActions } from '../components/ChapterGallery';
import { ReaderInlineImage } from '../components/ReaderInlineImage';
import { ChapterVideo } from '../components/ChapterVideo';
import { MediaArtworkBackdrop } from '../components/MediaArtworkBackdrop';
import { PlaybackBar } from '../components/PlaybackBar';
import { ChapterBlock, ChapterMedia, declaredChapterMedia } from '../core/source/ChapterMedia';
import { VisualChapter, VisualPage } from '../core/media/VisualChapter';
import { VideoFileCache, videoCacheKey } from '../core/media/VideoFileCache';
import { GallerySaveDestination, prepareCachedVisualChapter, prepareVisualChapter, resolveChapterStream, saveVisualOriginal } from '../core/media/ChapterMediaAccess';
import { audioBookmarkKey } from '../core/media/AudioParts';
import { AudioPresentation, AudioState, AudioStream, AudioStreamNavigation, downloadSpeechVoice, emptyAudioState, NativeAudioService, SpeechChapter, SpeechSettings, SPEECH_RATES, SPEECH_TIMER_OPTIONS, SPEECH_VOICE_LABELS } from '../core/media/NativeAudioService';
import { SpeechSource, SpeechSourceStore, speechSourceUnsupported } from '../core/media/SpeechSourceStore';
import { webview } from '@kit.ArkWeb';
import { common } from '@kit.AbilityKit';
import { deviceInfo, settings } from '@kit.BasicServicesKit';
import { url, util } from '@kit.ArkTS';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { Book, BookChapter, MixedChapterPosition, copyBook, createBookFromSearch } from '../core/book/Book';
import { chapterPrefetchTargets } from '../core/book/ChapterPrefetch';
import { ReaderBookmark, bookmarkChapter, bookmarkExcerpt, bookmarkOffset, bookmarksForBook, paragraphForReaderOffset } from '../core/book/ReaderBookmark';
import { ChapterSearchHit, ChapterSearchResult, chapterSearchHighlight, searchReaderChapter } from '../core/book/ReaderChapterSearch';
import { ReaderBookmarkStore } from '../core/book/ReaderBookmarkStore';
import { findSavedChapterIndex, sourceSwitchMatches, stageSourceSwitch, suggestSourceSwitchChapter } from '../core/book/BookSourceSwitch';
import { BookShelfStore, isSameBook } from '../core/book/BookShelfStore';
import { RecentReadingEntry, RecentReadingStore, RECENT_READING_LIMIT } from '../core/book/RecentReadingStore';
import { mergeShelfCatalog, refreshShelfCatalogs, ShelfCatalogRefreshSummary } from '../core/book/RefreshCoordinator';
import { SHELF_SORT_LABELS, SHELF_SORT_MANUAL, SHELF_SORT_VALUES, ShelfGroup, ShelfLayoutData, addShelfBooksToGroup,
  autoShelfGroupName, cloneShelfLayout, createShelfGroup, emptyShelfLayout, ensureShelfAddedAt, markShelfBookAdded,
  parseShelfBookList, removeShelfBooksFromLayout, removeShelfGroup, sanitizeShelfFileName, serializeShelfBookList,
  shelfBookKey, shelfBookListEntry, shelfBooksInGroup, shelfBooksSorted, shelfSortLabel, syncShelfManualOrder }
  from '../core/book/ShelfLayoutService';
import { ShelfLayoutStore } from '../core/book/ShelfLayoutStore';
import { picker, fileIo } from '@kit.CoreFileKit';
import { BookDownloadBackground } from '../core/book/BookDownloadBackground';
import { BookDownloadProgress, BookDownloadQueue, BookDownloadRow, BookDownloadSnapshot, BookDownloadWork } from '../core/book/BookDownloadQueue';
import { SourceRequestCancellation } from '../core/source/SourceRequestCancellation';
import { LocalBookService } from '../core/book/LocalBookService';
import { LocalEpubService } from '../core/book/LocalEpubService';
import { EpubPublication, EpubTocEntry, epubResourceKey } from '../core/book/EpubPublication';
import { EpubReaderHost, EpubReaderJob } from '../components/EpubReaderHost';
import { CachedImageChapter, CacheStats, ChapterCacheService, cacheStatsTotalBytes, emptyCacheStats,
  formatCacheSize } from '../core/book/ChapterCacheService';
import { ImportedReaderColors, ReaderConfig, ReaderConfigStore, ThemeColors, READER_PAGE_TURN_MODES, READER_PAGE_TURN_LABELS, READER_PREFETCH_COUNTS, readerPrefetchCount, copyReaderConfig, defaultReaderConfig, readerBodyLineHeight, readerChapterTitleSize, readerFooterOffset, readerGridTapAction, READER_TAP_PREVIOUS, READER_TAP_NEXT, READER_TAP_MENU } from '../core/book/ReaderConfigStore';
import { ReaderThemeImport, ReaderThemeImportService } from '../core/book/ReaderThemeImportService';
import { ReaderAssetStore } from '../core/book/ReaderAssetStore';
import { BackupPreview, BackupSection, BackupSectionRow, backupSections } from '../core/book/LocalBackup';
import { BackupMergeResult, LocalBackupService } from '../core/book/LocalBackupService';
import { ReplaceRule } from '../core/book/ReplaceRule';
import { ReplaceRuleService } from '../core/book/ReplaceRuleService';
import { readSubscriptionStartup, SubscriptionPage, SubscriptionStartupData } from '../components/SubscriptionPage';
import { RssStore } from '../core/source/RssStore';
import { DEFAULT_SUBSCRIPTION_COLUMNS, SUBSCRIPTION_COLUMN_OPTIONS, SubscriptionDisplayStore }
  from '../core/source/SubscriptionDisplayStore';
import { ChapterWebHost } from '../components/ChapterWebHost';
import { ChapterWebQueue } from '../core/source/ChapterWebRenderer';
import { AppIconGlass } from '../components/AppIconGlass';
import { RoundBackButton } from '../components/RoundBackButton';
import { ThemeColorEditor } from '../components/ThemeColorEditor';
import { AppAppearance, AppAppearanceStore, APP_CARD_RADIUS, SavedTheme, normalizeSavedThemes, NIGHT_APP_COLORS, APPEARANCE_LABELS, APP_ICON_BLUR_LABELS, APP_CLEAR_GLASS, APP_LIQUID_GLASS, APP_NAV_BLUR_LABELS, APP_MOTION_DAMPING_LABELS, APP_MOTION_DAMPING_KEY, normalizeAppMotionDamping, normalizeAppIconBlur, normalizeAppNavBlur, IMMERSIVE_LABELS, IMMERSIVE_LEVEL_KEY, normalizeImmersiveLevel, appColors, appearanceIsDark, applyNativeAppearance, normalizeAppAppearance, accentForeground, colorOn, colorWithAlpha, defaultAppAppearance, nativeControlTheme } from '../core/book/AppAppearance';
import { AdaptiveScrollFrameRate, APP_WINDOW_DISPLAY_ID } from '../core/AdaptiveScrollFrameRate';
import { initialWindowOrientationEvent, WindowOrientationEvent } from '../core/WindowOrientationMotion';
import { BrowserSettings } from '../components/BrowserSettings';
import { BrowserPreferences, BrowserPreferencesStore, defaultBrowserPreferences } from '../core/browser/BrowserPreferences';
import { WebBookBrowser } from '../components/WebBookBrowser';
import { CapturedChapterReader } from '../components/CapturedChapterReader';
import { WebBookChapter, WebBookPage, parseWebBookUrl } from '../core/book/WebBook';
import { BrowserPage, BrowserSession } from '../components/BrowserPage';
import { WebBookStore } from '../core/book/WebBookStore';
import { ReplaceRuleManager } from '../components/ReplaceRuleManager';
import { DEFAULT_READER_BRIGHTNESS, READER_NIGHT_THEME_ID, READER_SCREEN_TIMEOUT_LABELS, READER_SCREEN_TIMEOUTS,
  READER_TAP_ACTION_LABELS, defaultReaderTapZones, readerScreenTimeout } from '../core/book/ReaderConfigStore';
import { READER_PALETTES, ReaderPalette, readerThemeIndex, readerVariantPalette, SYSTEM_DARK_MODE_KEY } from '../core/book/ReaderPalette';
import { formatReaderChapterTitle, readerChapterGap, splitReaderParagraphs } from '../core/book/ReaderText';
import { createReaderPagination, readerPageForOffset, ReaderPage, ReaderPaginationCursor } from '../core/book/ReaderPagination';
import { BookSource, copyBookSource, SearchBook } from '../core/source/BookSource';
import { replaceEditedBookSource } from '../core/source/BookSourceEdit';
import { BookSourceEditor } from '../components/BookSourceEditor';
import { applyBookSourceBatch, BOOK_SOURCE_CATEGORIES, bookSourceCategory, bookSourceHasExplore,
  bookSourceGroupNames, bookSourceInGroup, changeBookSourceSelection, editBookSourceGroups,
  filterBookSources, mergeBookSources, removeBookSource,
  setBookSourceEnabled, setBookSourceExploreEnabled } from '../core/source/BookSourceCollection';
import { BookSourceCheckRecord, BookSourceCheckReport, BookSourceCheckRow, classifyBookSourceCheck,
  emptyBookSourceCheckReport, groupBookSourceChecks, isConfirmedBrokenBookSource,
  isRemovableSourceCheck } from '../core/source/BookSourceHealthCheck';
import { BookSourceContentService, ChapterContent } from '../core/source/BookSourceContentService';
import { BookSourceImportService } from '../core/source/BookSourceImportService';
import { BookSourceStore } from '../core/source/BookSourceStore';
import { BookSourceAuthStore } from '../core/source/BookSourceAuthStore';
import { selectWebCookieDirectives, SourceLoginRow } from '../core/source/BookSourceAuth';
import { BookSourceLoginService, SourceLoginSession } from '../core/source/BookSourceLoginService';
import { BookSourceHttpClient } from '../core/source/BookSourceHttpClient';
import { sourceRequestAddress } from '../core/source/BookSourceNetwork';
import { fetchSourceEpub, fetchSourceTxt, isSourceEpubDownload, isSourceTxtDownload } from '../core/source/BookSourceFileDownload';
import { resolveBookSourceUrl } from '../core/source/BookSourceUrl';
import { BookSourceInfoService } from '../core/source/BookSourceInfoService';
import { BookSourceExploreService, ExploreKind } from '../core/source/BookSourceExploreService';
import { ExploreInfoStore } from '../core/source/ExploreInfoStore';
import { ALL_SOURCE_TYPES, normalizeSourcePicker, sourceOrderAfterDrag, sourcePickerIsQuick, sourcePickerMatches,
  sourcePickerScope, SourcePickerFilter, SourcePickerStore } from '../core/source/SourcePickerStore';
import { ExploreFirstPage, ExploreSelection, ExploreSelectionStore, exploreFirstPageRule,
  matchingExploreFirstPage, restoredExploreKind } from '../core/source/ExploreSelectionStore';
import { BookSourceSearchService, SourceBookCursor } from '../core/source/BookSourceSearchService';
import { bookViewportBatch, collectNewSearchResults, filterLoadedExploreBooks, searchResultIdentity, searchUrlSupportsPaging } from '../core/source/SearchResultCollection';
import { availableSearchSources, runSequentialSearch, scopedSearchSources, SearchSourcePage,
  searchSourcePages } from '../core/source/MultiSourceSearch';
import { BookSourceReviewError, BookSourceReviewItem, BookSourceReviewPage, BookSourceReviewService, BookSourceReviewTarget, hasBookSourceReviews,
  MAX_BOOK_SOURCE_REVIEW_PAGES } from '../core/source/BookSourceReviewService';
import { remapLegacyReviewMarkers } from '../core/source/LegacyReviewMarkers';
import { BookSourceTocService } from '../core/source/BookSourceTocService';
import { RuleEvaluator } from '../core/source/RuleEvaluator';
import { inlineSourceHtmlBase64, isInlineSourceHtmlUrl, sourceInlinePrompt, SourceVerificationRequest, SourceVerificationResult } from '../core/source/BookSourceVerification';
import { ReaderVerificationRoute } from '../core/source/ReaderVerificationRoute';

const LOG_DOMAIN: number = 0x0000;
const LOG_TAG: string = 'LegadoESearch';
const EXPLORE_PAGE_SIZE: number = 20;
const EXPLORE_CATEGORY_CACHE_SIZE: number = 6;
const EXPLORE_CATEGORY_CACHE_BOOKS: number = 120;
const EXPLORE_CATEGORY_CACHE_AGE_MS: number = 5 * 60 * 1000;
const EXPLORE_MAX_REPEATED_PAGES: number = 2;
const MAIN_PAGER_ID: string = 'main-page-swiper';
const MAIN_TAB_ICON_SIZE: number = 30;
const MAIN_TAB_LABEL_SIZE: number = 14.4;
const SOURCE_PAGE_SPACING: number = 8;
const SOURCE_STATUS_LABELS: string[] = ['全部状态', '搜索已启用', '搜索已禁用', '有登录规则', '探索已启用', '探索已禁用', '已收藏'];
const SOURCE_STATUS_OPTIONS: SelectOption[] = SOURCE_STATUS_LABELS.map((label: string): SelectOption => ({ value: label }));
const ONLINE_BOOK_SEARCH_DELAY: number = 600;
const SOURCE_CHIP_HEIGHT: number = 44;
const SOURCE_CHIP_RADIUS: number = SOURCE_CHIP_HEIGHT / 2;
const SOURCE_CHIP_WIDTH: number = 132;
const SOURCE_PICKER_COLUMNS: number = 3;
const SEARCH_PICKER_COLUMNS: number = 2;
const SOURCE_PICKER_MAX_ROWS: number = 4;
const SOURCE_BROWSE_BATCH_SIZE: number = 20;
const SOURCE_TEXT_FONT_FAMILY: string = 'HarmonyOS Sans';
const READER_TAP_ZONE_POSITIONS: string[] = ['左上', '上中', '右上', '左中', '中央', '右中', '左下', '下中', '右下'];
const READER_PAGE_BUFFER: number = 2;
const READER_PAGE_BUFFER_DELAY: number = 24;
const READER_PAGINATION_SLICE_MS: number = 8;
const READER_NEIGHBOR_IDLE_DELAY: number = 250;
const SEARCH_ACTION_BLUE: string = '#FF0A59F7';
const REVIEW_BUBBLE_STYLES: string[] = ['圆角胶囊', '圆角方牌', '轻量括号'];
const REVIEW_BUBBLE_SIZES: string[] = ['小', '中', '大'];
const REVIEW_BUBBLE_FONT_SIZES: number[] = [11, 13, 16];

/** @Builder 使用单个对象参数按引用更新，避免首次详情页捕获旧书籍对象。 */
interface ReaderPaginationHeading {
  headingHeight: number;
  gap: number;
}

class ListDataSource<T> implements IDataSource {
  private items: T[] = [];
  private readonly listeners: Set<DataChangeListener> = new Set<DataChangeListener>();

  totalCount(): number { return this.items.length; }
  getData(index: number): T { return this.items[index]; }
  registerDataChangeListener(listener: DataChangeListener): void { this.listeners.add(listener); }
  unregisterDataChangeListener(listener: DataChangeListener): void { this.listeners.delete(listener); }

  replace(items: T[]): void {
    this.items = items;
    this.listeners.forEach((listener: DataChangeListener) => listener.onDataReloaded());
  }

  append(items: T[]): void {
    const start = this.items.length;
    this.items = this.items.concat(items);
    for (let index = start; index < this.items.length; index++) {
      this.listeners.forEach((listener: DataChangeListener) => listener.onDataAdd(index));
    }
  }
}

interface ExploreCategoryCacheEntry {
  books: SearchBook[];
  remotePage: number;
  hasMore: boolean;
  savedAt: number;
}

interface ReaderPreparedPages {
  layout: string;
  text: string;
  heading: string;
  cursor: ReaderPaginationCursor;
  headingGap: number;
}

interface ReaderGalleryFeedChapter {
  chapter: BookChapter;
  media: ChapterMedia;
}

interface ReaderPageFragment {
  text: string;
  offset: number;
  reviewParagraph: number;
}

interface ReaderPageFaceData {
  index: number;
  revision: number;
  fragments: ReaderPageFragment[];
}

interface ReaderSearchSpansArgs {
  parts: string[];
}

interface ReaderReviewBubbleArgs {
  paragraph: number;
}

interface ReaderChapterOpeningArgs {
  gap: number;
}

const EMPTY_READER_FACE: ReaderPageFaceData = { index: -1, revision: -1, fragments: [] };
const EMPTY_READER_FRAGMENT: ReaderPageFragment = { text: '', offset: 0, reviewParagraph: 0 };

interface EpubReadPosition {
  location: Object | null;
  progress: number;
}

interface ReaderReviewEntry {
  legacyUrl?: string;
  target: BookSourceReviewTarget;
  countLabel: string;
  available: boolean;
}

interface BookDetailParams {
  book: Book;
}

/** 设置页单书缓存条目；book 保存身份，stats 只保存实际磁盘统计。 */
interface BookCacheView {
  book: Book;
  stats: CacheStats;
}

/** 图文混排章节在小说阅读器内保留的媒体入口。 */
interface ReaderMixedItem {
  key: string;
  kind: string;
  text: string;
  url: string;
  index: number;
  paragraph: number;
}

interface ReaderMixedBlockLayout {
  top: number;
  height: number;
}

interface ReaderTextPosition {
  position: number;
  textOffset: number;
}

interface ReaderMediaEntry {
  index: number;
  label: string;
  key: string;
}

/**
 * 阶段 2E：原生搜索、详情、目录、正文阅读与 Preferences 书架。
 * ArkWeb 只承担书源 JS 求值，页面、网络、数据、存储和导航均为 ArkUI／ArkTS。
 */
interface BookDownloadJobArgs {
  job: BookDownloadSnapshot;
  reader: boolean;
}

interface SavedBookDownload {
  bookKey: string;
  chapterKey: string;
  chapterKeys?: string[];
  book?: Book;
}

@Entry
@Component
struct Index {
  @State private keyword: string = '';
  @State private status: string = '请先导入可用书源';
  @State private statusIsError: boolean = false;
  /** 结果身份集合与书源索引只服务于增量计算，不参与渲染，故不入 @State。 */
  private searchResultIdentities: Set<string> = new Set<string>();
  private exploreResultIdentities: Set<string> = new Set<string>();
  private sourceIndex: Map<string, BookSource> = new Map<string, BookSource>();
  private sourceIndexLength: number = -1;
  private sourcePickerTimer: number = -1;
  /** 应用级可见性：传给 EPUB 宿主，退到后台时停止跨 ArkWeb 轮询以省电。 */
  @State private appPageVisible: boolean = true;
  @State private scrollingFrostPage: string = '';
  private scrollingFrostTimer: number = -1;
  private scrollingFrostDeadline: number = 0;
  @State private searching: boolean = false;
  @State private searchingMore: boolean = false;
  @State private jsReady: boolean = false;
  private readonly searchBookRows = new ListDataSource<SearchBook>();
  private searchViewportHeight: number = 0;
  private searchLastVisible: number = -1;
  private searchForwardScroll: boolean = false;
  @State private searchLockedSource: string = '';
  private searchReturnPage: string = 'shelf';
  @State private searchHasMore: boolean = false;
  @State private searchGlobalMode: boolean = true;
  @State private searchSelectedSourceUrls: string[] = [];
  @State private searchPicker: SourcePickerFilter = normalizeSourcePicker();
  @State private explorePicker: SourcePickerFilter = normalizeSourcePicker();
  @State private searchPickerRows: BookSource[] = [];
  @State private explorePickerRows: BookSource[] = [];
  @State private searchPickerScope: BookSource[] = [];
  @State private exploreSourceFilter: string = '';
  @State private cachedSearchSources: BookSource[] = [];
  @State private cachedExploreSources: BookSource[] = [];
  private sourcePickerStore: SourcePickerStore | null = null;
  @State private favoriteSourceUrls: string[] = [];
  @State private sourceFavoritesSaving: boolean = false;
  @State private sourceFavoritesReady: boolean = false;
  @State private searchSourceFilter: string = '';
  @State private searchPickerGridRowCount: number = 0;
  @State private explorePickerGridRowCount: number = 0;
  private readonly searchPickerGridRows = new ListDataSource<BookSource[]>();
  private readonly explorePickerGridRows = new ListDataSource<BookSource[]>();
  private readonly searchPickerScroller: Scroller = new Scroller();
  private readonly explorePickerScroller: Scroller = new Scroller();
  @State private searchSourcesExpanded: boolean | null = null;
  @State private searchCurrentSourceName: string = '';
  @State private searchFailureCount: number = 0;
  @State private searchStopRequested: boolean = false;
  @State private searchFailedSourceUrl: string = '';
  private searchResultKeyword: string = '';
  private searchPendingKeyword: string = '';
  private searchQueryTimer: number = -1;
  @State private searchSuperseded: boolean = false;
  private readonly searchCursors: Map<string, number> = new Map<string, number>();
  private readonly searchBookCursors = new Map<string, SourceBookCursor>();
  private readonly searchPagesWithNewBooks = new Set<string>();
  @State private mainFrameError: string = '';
  @StorageProp('legadoWindowOrientationEvent') @Watch('onWindowOrientationEvent')
  private windowOrientationEvent: WindowOrientationEvent = initialWindowOrientationEvent();
  @State private navRotationOpacity: number = 1;
  @StorageProp(APP_WINDOW_DISPLAY_ID) @Watch('onScrollDisplayChanged') private scrollDisplayId: number = -1;
  @StorageProp(SHELF_FOREGROUND) @Watch('onScrollForegroundChanged') private scrollForeground: boolean = true;
  private readonly scrollFrameRate = new AdaptiveScrollFrameRate(() => this.getUIContext());
  @StorageProp('legadoPageTopInset') private pageTopInset: number = 15;
  @StorageProp('legadoReaderTopInset') private systemTopInset: number = 39;
  @StorageProp('legadoPageBottomInset') private pageBottomInset: number = 0;
  @StorageProp('legadoReaderNavigationInset') private readerNavigationInset: number = 0;
  @State @Watch('resetMainNavigationScroll') private settingsSection: string = '';
  @State private availableWidth: number = 0;
  @State private availableHeight: number = 0;
  // 折叠屏姿态（展开/折叠/悬停）由 EntryAbility 采样后写入，宽度断点仍以实测可用宽度为准。
  @StorageProp('legadoFoldStatus') private foldStatus: number = 0;
  @StorageProp('legadoWindowWidth') private windowWidth: number = 0;
  @StorageProp('legadoWindowHeight') private windowHeight: number = 0;
  @State private backdropWidth: number = 0;
  @State private backdropHeight: number = 0;
  @StorageProp('legadoKeyboardVisible') @Watch('resetMainNavigationScroll') private keyboardVisible: boolean = false;
  @State private mainPlaybackHeight: number = 0;
  @State @Watch('onCurrentPageChanged') private currentPage: string = 'shelf';
  @State @Watch('resetMainNavigationScroll') private subscriptionSection: string = 'sources';
  @State private mainChildSwipe: boolean = false;
  @State private mainNavProgress: number = -1;
  @State private mainNavTrackWidth: number = 0;
  @State private mainNavHiddenByScroll: boolean = false;
  private mainNavSwipeStart: TouchObject | null = null;
  @State private backDragX: number = 0;
  private readonly mainSwiper: SwiperController = new SwiperController();
  private backDragRoute: string = '';
  private tapX: number = -1;
  private tapY: number = -1;
  private tapAt: number = 0;
  @State private webBookPreview: boolean = false;
  @State private webBookBrowserAddress: string = '';
  @State private webBookBrowserPage: WebBookPage | null = null;
  @State @Watch('resetMainNavigationScroll') private browserSection: string = 'main';
  @State private browserCanGoBack: boolean = false;
  @State private browserHome: boolean = true;
  @State private browserDesktopMode: boolean = false;
  @State private browserToolsPanel: string = '';
  @State private browserPreferences: BrowserPreferences = defaultBrowserPreferences();
  @State private browserPreferencesError: string = '';
  private browserPreferencesStore: BrowserPreferencesStore | null = null;
  @State private lastMainPage: string = 'shelf';
  private mainSwipeTarget: string = '';
  private readonly browserSession: BrowserSession = new BrowserSession();
  @State private browserReturnPage: string = 'shelf';
  private webBookStore: WebBookStore | null = null;
  private savingWebBook: boolean = false;
  private readerSection: string = '';
  @State private detailReturnPage: string = 'search';
  @State private detailBook: Book | null = null;
  @State private detailLoading: boolean = false;
  @State private bookCatalogRefreshing: boolean = false;
  private bookCatalogRequest: SourceRequestCancellation | null = null;
  @State private bookCatalogRefreshError: string = '';
  @State private readerDetailOpen: boolean = false;
  @State private detailBackdrop: image.PixelMap | null = null;
  @State private bookTagsEditing: boolean = false;
  @State private bookTagsDraft: string = '';
  @State private switchSourceIndex: number = 0;
  @State private switchBusy: boolean = false;
  @State private switchMessage: string = '';
  @State private switchResults: SearchBook[] = [];
  @State private switchBook: Book | null = null;
  @State private switchChapters: BookChapter[] = [];
  @State private switchChapter: BookChapter | null = null;
  @State private switchPreview: ChapterContent | null = null;
  @State private switchChapterFilter: string = '';
  @State private switchChapterLimit: number = 20;
  private switchSequence: number = 0;
  private switchCommitting: boolean = false;
  @State private detailError: string = '';
  @State @Watch('syncReaderCatalog') private chapters: BookChapter[] = [];
  private readonly readerCatalog = new ListDataSource<BookChapter>();
  @State private tocLoading: boolean = false;
  @State private readerOpeningBook: boolean = false;
  @State private tocError: string = '';
  @State private tocAttempted: boolean = false;
  @State private currentChapter: BookChapter | null = null;
  @State private contentTitle: string = '';
  @State private chapterContent: string = '';
  private originalChapterContent: ChapterContent | null = null;
  @State private replaceRules: ReplaceRule[] = [];
  @State private replaceRulesReady: boolean = false;
  @State private replaceLoadError: string = '';
  @State private replaceChapterError: string = '';
  private replaceLoading: Promise<void> | null = null;
  @State private contentLoading: boolean = false;
  @State private contentError: string = '';
  private readerLoadRequest: number = -1;
  private readerLoadTimer: number = -1;
  private readerSpinnerTimer: number = -1;
  @State private readerSpinnerReady: boolean = false;
  @State private contentParagraphs: string[] = [];
  private readerBodyRequest: number = -1;
  private readerPages: ReaderPage[] = [];
  @State private readerPageTotal: number = 0;
  @State private readerPageFace0: ReaderPageFaceData = EMPTY_READER_FACE;
  @State private readerPageFace1: ReaderPageFaceData = EMPTY_READER_FACE;
  @State private readerPageFace2: ReaderPageFaceData = EMPTY_READER_FACE;
  @State private readerPageIndex: number = 0;
  @State private readerTurnFrom: number = -1;
  @State private readerTurnMode: string = 'none';
  @State private readerTurnDirection: number = 1;
  @State private readerTurnProgress: number = 1;
  private readerTurnRevision: number = 0;
  private lastPagedTurnAt: number = 0;
  private pagedProgressTimer: number = -1;
  private readerSwipeRequest: number = -1;
  private readerSwipeStartX: number = 0;
  private readerSwipeStartY: number = 0;
  private readerTouchMoved: boolean = false;
  private readerFingerDown: boolean = false;
  @State private readerPageError: string = '';
  @State private readerLayoutRoute: string = '';
  @State private readerLayoutError: string = '';
  @State private readerTapZoneDraft: number[] | null = null;
  @State private readerSettingsVisible: boolean = false;
  @State private reviewTargets: Map<number, ReaderReviewEntry> = new Map<number, ReaderReviewEntry>();
  @State private reviewTarget: ReaderReviewEntry | null = null;
  @State private openReviewDisplayParagraph: number = 0;
  @State private reviewItems: BookSourceReviewItem[] = [];
  @State private reviewBusy: boolean = false;
  @State private reviewError: string = '';
  @State private reviewNext: string = '';
  @State private chapterReviewPreview: BookSourceReviewItem[] = [];
  @State private chapterReviewPreviewStatus: string = '';
  private chapterReviewFirstPage: BookSourceReviewPage | null = null;
  private chapterReviewPreviewRequest: Promise<BookSourceReviewPage | null> | null = null;
  private chapterReviewPreviewCancellation: SourceRequestCancellation | null = null;
  private reviewSummaryCancellation: SourceRequestCancellation | null = null;
  private reviewDetailRequest: number = 0;
  private reviewCancellation: SourceRequestCancellation | null = null;
  private reviewPage: number = 0;
  private readonly reviewCursors: Set<string> = new Set<string>();
  @State private readerRulesVisible: boolean = false;
  @State private readerRuleSelection: string = '';
  private readerRulesAtOpen: ReplaceRule[] = [];
  private readerTextSelection: boolean = false;
  private readerTapWidth: number = 0;
  private readerTapHeight: number = 0;
  private readerRefreshArea: Area | null = null;
  @State private chapterSearchVisible: boolean = false;
  @State private chapterSearchQuery: string = '';
  @State private chapterSearchResult: ChapterSearchResult | null = null;
  @State private chapterSearchHit: ChapterSearchHit | null = null;
  @State private bookmarksVisible: boolean = false;
  @State private bookmarksBusy: boolean = false;
  @State private bookmarksReady: boolean = false;
  @State private bookmarkError: string = '';
  @State private readerBookmarks: ReaderBookmark[] = [];
  @State private bookmarkDraft: ReaderBookmark | null = null;
  @State private bookmarkNote: string = '';
  private readonly paragraphTops: Map<number, number> = new Map<number, number>();
  private bookmarkSequence: number = 0;
  // 沉浸分页的控制栏默认隐藏；readerImmersivePanel 可取 ''、'toc'、'settings'。
  @State @Watch('syncReaderWindow') private readerControlsVisible: boolean = false;
  @State @Watch('syncReaderWindow') private videoFullscreen: boolean = false;
  @State @Watch('syncReaderWindow') private videoFollowRotation: boolean = true;
  @State @Watch('syncReaderWindow') private videoControlsLocked: boolean = false;
  private readonly readerWindow = new ReaderWindowSettings();
  private readerScreenMinutes: number = 0;
  private readerScreenActivity: number = 0;
  private readerScreenTimer: number = -1;
  @State private readerSystemBrightness: number | undefined = undefined;
  @State private readerBrightnessPreview: number | undefined = undefined;
  private readerBrightnessTimer: number = -1;
  private readonly readerTocScroller: Scroller = new Scroller();
  private readonly mediaTocScroller: Scroller = new Scroller();
  @State private systemReduceMotion: boolean = false;
  @StorageProp(SYSTEM_DARK_MODE_KEY) @Watch('syncReaderWindow') private systemDark: boolean = false;
  private systemMotionRequest: number = 0;
  @State private readerImmersivePanel: string = '';
  private readerTocFirstVisible: number = 0;
  private readerTocLayoutFirstVisible: number = 0;
  @State private appAppearance: AppAppearance = defaultAppAppearance();
  @State private appWallpaper: AppWallpaperConfig = emptyAppWallpaper();
  @State private appWallpaperReady: boolean = false;
  @State private initialPresentationReady: boolean = false;
  @State private browserPreferencesLoading: boolean = true;
  @State private appAppearanceReady: boolean = false;
  @State private appAppearanceSaving: boolean = false;
  @State private appAppearanceError: string = '';
  @State private editThemeDark: boolean = false;
  @State private editReaderTheme: boolean = false;
  @State private readerConfig: ReaderConfig = defaultReaderConfig();
  @State private readerAssetBusy: boolean = false;
  @State private readerFontAlias: string = '';
  @State private readerBackgroundUri: string = '';
  @State private importedDayUri: string = '';
  @State private importedNightUri: string = '';
  @State private readerConfigReady: boolean = false;
  @State private readerConfigSaving: boolean = false;
  @State private backupBusy: boolean = false;
  @State private backupPreview: BackupPreview | null = null;
  @State private backupRows: BackupSectionRow[] = [];
  @State private backupSelection: BackupSection[] = [];
  @State private backupMessage: string = '';
  @State private readerConfigMessage: string = '';
  @State private readerConfigMessageIsError: boolean = false;
  // 探索状态与搜索状态完全分开，从详情返回时仍能保留原分类和已加载页。
  @State private exploreSourceUrl: string = '';
  @State private exploreSourceName: string = '尚未选择书源';
  @State private exploreKinds: ExploreKind[] = [];
  @State private exploreKindsLoading: boolean = false;
  @State private activeExploreKindIndex: number = -1;
  private exploreResults: SearchBook[] = [];
  @State private explorePage: number = 0;
  @State private exploreHasMore: boolean = false;
  @State private exploring: boolean = false;
  @State private exploreSourcesExpanded: boolean = true;
  @State private exploreKindsExpanded: boolean = true;
  @State private exploreBookSearchOpen: boolean = false;
  @State private exploreBookQuery: string = '';
  @State private exploreVisibleBookCount: number = 0;
  private readonly exploreCategoryCache = new Map<string, ExploreCategoryCacheEntry>();
  private exploreRemotePage: number = 0;
  private exploreBookCursor: SourceBookCursor | null = null;
  private explorePageHasBooks: boolean = false;
  private explorePageHasNewBooks: boolean = false;
  private exploreRepeatedPages: number = 0;
  private exploreViewportHeight: number = 0;
  @State private exploreActionRunning: boolean = false;
  // infoMap 存于独立 store；版本号只负责让 ArkUI 刷新控件显示，不复制敏感认证状态。
  @State private exploreInfoVersion: number = 0;
  private exploreTextTimers: Map<string, number> = new Map<string, number>();
  // 控件 action 中的多次刷新合并为一次；动作完成并保存认证及 infoMap 后再重解析分类。
  private pendingExploreRefreshUrl: string = '';
  // 动态分类是异步求值；序号使旧书源的迟到结果无法覆盖新选择。
  private exploreKindsRequestId: number = 0;
  private exploreSelectionStore: ExploreSelectionStore | null = null;
  @State private exploreSelectionRead: boolean = false;
  private exploreSelectionLoading: boolean = false;
  private exploreSavedSelection: Promise<ExploreSelection | null> | null = null;
  private exploreSavedFirstPage: Promise<ExploreFirstPage | null> | null = null;
  @State private exploreShowingSavedPage: boolean = false;
  @State private exploreMessage: string = '请选择支持探索的书源和分类';
  @State private exploreMessageIsError: boolean = false;
  @State private fullTextSourceName: string = '';
  @State private shelfBooks: Book[] = [];
  @State private shelfListRevision: number = 0;
  @State private shelfDisplay: ShelfDisplay = normalizeShelfDisplay();
  @State private shelfDisplayLoading: boolean = true;
  private subscriptionStartup: Promise<SubscriptionStartupData | null> | null = null;
  @State private subscriptionColumns: number = DEFAULT_SUBSCRIPTION_COLUMNS;
  @State private subscriptionDisplayLoading: boolean = true;
  @State private subscriptionDisplayBusy: boolean = true;
  @State private subscriptionDisplayError: string = '';
  @State private shelfDisplaySaving: boolean = false;
  @State private shelfDisplayError: string = '';
  @State private shelfSearchInput: string = '';
  @State private shelfFilter: number = 0;
  @State private shelfLayout: ShelfLayoutData = emptyShelfLayout();
  private filteredShelfInput: Book[] | null = null;
  private filteredShelfLayout: ShelfLayoutData | null = null;
  private filteredShelfCategory: number = -1;
  private filteredShelfQuery: string = '';
  private filteredShelfBooks: Book[] = [];
  private shelfRowInput: Book[] | null = null;
  private shelfRowColumns: number = 0;
  private shelfRows: Book[][] = [];
  @State private shelfLayoutReady: boolean = false;
  @State private shelfLayoutSaving: boolean = false;
  @State private shelfActionBook: Book | null = null;
  @State private shelfSelectingBooks: boolean = false;
  @State private shelfSelectedBooks: Set<string> = new Set<string>();
  @State private shelfSelectionGroupsOpen: boolean = false;
  @State private shelfSelectionGroupName: string = '';
  @State private shelfSelectionDeleting: boolean = false;
  @State private shelfLayoutMessage: string = '';
  @State private shelfLayoutMessageIsError: boolean = false;
  @State private shelfGroupPickerOpen: boolean = false;
  @State private shelfManageOpen: boolean = false;
  @State private shelfManageScope: number = 0;
  @State private shelfManageSelected: string[] = [];
  @State private shelfManageMessage: string = '';
  @State private shelfManageMessageIsError: boolean = false;
  @State private shelfNewGroupOpen: boolean = false;
  @State private shelfNewGroupName: string = '';
  @State private shelfMoveGroupOpen: boolean = false;
  @State private shelfExportingKey: string = '';
  @State private shelfDragIndex: number = -1;
  private shelfLayoutStore: ShelfLayoutStore | null = null;
  /** 书架下拉刷新：只有下拉超过阈值才启动，支持中途取消。 */
  @State private shelfRefreshing: boolean = false;
  @State private shelfRefreshProgress: string = '';
  private shelfRefreshRun: number = 0;
  private readonly importedDetailsQueue: Map<string, Book> = new Map<string, Book>();
  private importingDetails: boolean = false;
  @State private shelfRefreshNotice: string = '';
  private shelfRefreshNoticeTimer: number = -1;
  /** 最近阅读独立于书架保存，最多 15 条。 */
  @State private recentReading: RecentReadingEntry[] = [];
  /** 未入架书籍返回时只询问一次是否加入书架。 */
  private readerOpenedFromDetail: boolean = false;
  private recentStoreRef: RecentReadingStore | null = null;
  @State private shelfReady: boolean = false;
  private startupWorkTimer: number = -1;
  @State private shelfSaving: boolean = false;
  private shelfWrite: Promise<void> = Promise.resolve();
  private readerProgressWrite: Promise<void> = Promise.resolve();
  private readonly pendingReaderProgress: Map<string, Book> = new Map<string, Book>();
  @State private shelfMessage: string = '';
  @State private shelfMessageIsError: boolean = false;
  @State private localImporting: boolean = false;
  @State private epubImporting: boolean = false;
  @State private downloading: boolean = false;
  @State private readerDownloadOpen: boolean = false;
  @State private readerDownloadQuantityOpen: boolean = false;
  @State private downloadManagerCurrentBook: boolean = false;
  @State private downloadManagerJob: string = '';
  @State private downloadManagerFailures: boolean = false;
  @State private downloadManagerRevision: number = 0;
  @State private downloadManagerMessage: string = '';
  @State private downloadManagerExporting: boolean = false;
  private savedBookDownloads: SavedBookDownload[] = [];
  private bookDownloadStore: Promise<preferences.Preferences> | null = null;
  private bookDownloadsLoad: Promise<void> | null = null;
  private bookDownloadsRestored: boolean = false;
  private bookDownloadsWrite: Promise<void> = Promise.resolve();
  private readonly bookDownloadBackground: BookDownloadBackground = new BookDownloadBackground();
  private readonly bookDownloads: BookDownloadQueue = new BookDownloadQueue((): void => {
    if (this.bookDownloadManagerVisible() || this.readerDownloadOpen) this.downloadManagerRevision++;
    if (!this.bookDownloadBackground.supported()) return;
    const job = this.bookDownloads.snapshot('').find((entry: BookDownloadSnapshot): boolean => entry.active > 0 && !entry.paused);
    this.bookDownloadBackground.update(this.appearanceContext(), job !== undefined,
      this.appPageVisible, job?.title ?? '', job?.fraction ?? 0);
  });
  @State private tocDownloadCustomOpen: boolean = false;
  @State private downloadMessage: string = '';
  @State private downloadMessageIsError: boolean = false;
  @State private customDownloadCount: string = '20';
  @State private chapterMedia: ChapterMedia | null = null;
  @State private readerMediaKind: string = '';
  @State private readerAudioKey: string = '';
  @State private audioCacheBusy: boolean = false;
  @State private audioCacheRevision: number = 0;
  @State private activeMediaBlock: number = -1;
  @State private mediaCover: image.PixelMap | null = null;
  @State private galleryPage: number = 0;
  @State private galleryCount: number = 0;
  @State private galleryHasPrevious: boolean = false;
  @State private galleryHasNext: boolean = false;
  private readonly galleryFeedChapters = new Map<string, ReaderGalleryFeedChapter>();
  private galleryAtEnd: boolean = false;
  private readonly galleryActions: GalleryActions = new GalleryActions();
  @State private visualChapter: VisualChapter | null = null;
  @State private videoCacheId: string = '';
  private capturedRestoreY: number = 0;
  private capturedPosition: number = 0;
  @State private mediaBusy: boolean = false;
  @State private playback: AudioState = emptyAudioState();
  private speechReaderBook: Book | null = null;
  private speechReaderKey: string = '';
  private speechFollowChapter: number = -1;
  private speechReaderRevision: number = 0;
  private paragraphOffsets: number[] = [];
  private speechNextContent: ChapterContent | null = null;
  @State private speechSettings: SpeechSettings = { voice: 0, timerMinutes: 0 };
  @State private speechSettingsBusy: boolean = false;
  @State private speechSettingsMessage: string = '';
  @State private speechSources: SpeechSource[] = [];
  @State private speechSourceBusy: boolean = false;
  @State private speechSourceMessage: string = '';
  @State private speechSourceError: boolean = false;
  @State private speechSourceInputMode: string = '';
  @State private speechSourceInput: string = '';
  @State private contentFromCache: boolean = false;
  // 只记录已完整写入且通过书籍、章节身份校验的网络正文缓存。
  @State private cachedChapterIndexes: number[] = [];
  @State private manualCachedChapterIndexes: number[] = [];
  @State private cacheSummary: CacheStats = emptyCacheStats();
  @State private cacheBookStats: BookCacheView[] = [];
  @State private cacheLoading: boolean = false;
  @State private cacheClearing: boolean = false;
  @State private cacheMessage: string = '';
  @State private cacheMessageIsError: boolean = false;
  @State private importedSources: BookSource[] = [];
  @State private expandedSourceUrl: string = '';
  @State private editingSourceId: string = '';
  @State private editingSourceJson: string = '';
  private sourceEditDirty: boolean = false;
  @State private sourceReady: boolean = false;
  @State private sourceSaving: boolean = false;
  @State private sourceImporting: boolean = false;
  @State private sourceLinkOpen: boolean = false;
  @State private sourceLink: string = '';
  @State private sourceImportPreview: BookSource[] = [];
  @State private sourceImportSelected: string[] = [];
  private readonly sourceImportScroller: Scroller = new Scroller();
  @State private sourceImportPage: number = 0;
  @State private sourceImportOpen: boolean = false;
  private sourceImportDuplicates: Set<string> = new Set<string>();
  @State private sourceFiltersOpen: boolean = false;
  @State private sourceManaging: boolean = false;
  @State private sourceCategory: number = 0;
  @State private sourceGroups: string[] = [];
  @State private sourceGroupFilter: string | null = null;
  @State private sourceGroupOpen: boolean = false;
  @State private sourceGroupInput: string = '';
  @State private sourceStatusFilter: number = 0;
  @State private sourceCheckUseFilter: boolean = false;
  @State private sourceCheckOpen: boolean = false;
  @State private sourceChecking: boolean = false;
  @State private sourceCheckKeyword: string = '';
  @State private sourceCheckRepeatKeyword: string = '';
  @State private sourceCheckProgress: number = 0;
  @State private sourceCheckReport: BookSourceCheckReport = emptyBookSourceCheckReport();
  @State private sourceCheckTab: number = 0;
  @State private sourceCheckPage: number = 0;
  @State private sourceCheckStop: boolean = false;
  @State private sourceCheckPaused: boolean = false;
  @State private sourceCheckTotal: number = 0;
  private readonly sourceCheckResults: Map<string, BookSourceCheckRecord> = new Map<string, BookSourceCheckRecord>();
  @State private sourceExporting: boolean = false;
  @State @Watch('refreshSourceCheckSelection') private selectedSourceUrls: string[] = [];
  @State private sourceMessage: string = '';
  @State private sourceMessageIsError: boolean = false;
  @State private sourceKeyword: string = '';
  @State private filteredManagerSources: BookSource[] = [];
  @State private pickerGroupOptions: SelectOption[] = [];
  private sourceAuthLabelVersion: number = 0;
  @State private sourcesReturnPage: string = 'shelf';
  // 登录页与状态标签只保存界面需要的数据；敏感值不会进入日志或审查记录。
  @State private sourceAuthLabels: Record<string, string> = {};
  @State private sourceLoginSource: BookSource | null = null;
  @State private sourceLoginRows: SourceLoginRow[] = [];
  @State private sourceLoginValues: Record<string, string> = {};
  @State private sourceLoginVariable: string = '';
  @State private sourceLoginSavedVariable: string = '';
  @State private sourceLoginStatus: string = '未配置登录与源变量';
  @State private sourceRefreshingUrl: string = '';
  @State private sourceLoginMessage: string = '';
  @State private sourceLoginMessageIsError: boolean = false;
  @State private sourceLoginBusy: boolean = false;
  @State private sourceWebLoginUrl: string = '';
  @State private sourceWebLoading: boolean = false;
  @State private sourceWebError: string = '';
  @State private sourceVerificationActive: boolean = false;
  @State private sourceVerificationAwaiting: boolean = false;
  @State private sourceVerificationCode: boolean = false;
  @State private sourceVerificationPrompt: string = '';
  @State private sourceVerificationHasHtml: boolean = false;
  @State private sourceVerificationTitle: string = '';
  @State private sourceVerificationValue: string = '';
  private sourceVerificationHtml: string = '';
  private sourceVerificationPreloadJs: string = '';
  private sourceVerificationResolve: ((result: SourceVerificationResult) => void) | null = null;
  private sourceVerificationReject: ((error: Error) => void) | null = null;
  private sourceWebLoadTimer: number = -1;
  private sourceWebSession: number = 0;
  private readonly shelfScroller: Scroller = new Scroller();
  /** 工具栏自己消费点击后仍要能拖动列表，记录上一次手势位移用来算增量。 */
  private shelfHeaderPanY: number = 0;
  private shelfOffset: number = 0;
  @State private shelfCarouselScroll: number = 0;
  @State private shelfCarouselBackdrop: image.PixelMap | null = null;
  @State private shelfHeaderCollapsed: boolean = false;
  @State private shelfPullState: RefreshStatus = RefreshStatus.Inactive;
  private readonly settingsScroller: Scroller = new Scroller();
  private settingsOffset: number = 0;
  @State private subscriptionOffset: number = 0;
  private readonly sourcesScroller: Scroller = new Scroller();
  private readonly sourceManagementScroller: Scroller = new Scroller();
  private readonly sourceManagementRows = new ListDataSource<BookSource>();
  private readonly sourceBrowseRows = new ListDataSource<BookSource>();
  private sourcesOffset: number = 0;
  private readonly searchScroller: Scroller = new Scroller();
  private readonly bookQueryInput: TextInputController = new TextInputController();
  private searchOffset: number = 0;
  private readonly exploreScroller: Scroller = new Scroller();
  private readonly exploreBookRows = new ListDataSource<SearchBook>();
  private readonly exploreBookQueryInput = new TextInputController();
  private exploreLastVisible: number = 0;
  private exploreOffset: number = 0;
  private readonly sourceLoginScroller: Scroller = new Scroller();
  private sourceAuthStore: BookSourceAuthStore | null = null;
  private readonly webLoginController: webview.WebviewController = new webview.WebviewController();
  private readingSource: BookSource | null = null;
  private shelfStore: BookShelfStore | null = null;
  private sourceStore: BookSourceStore | null = null;
  private localBookService: LocalBookService | null = null;
  private localEpubService: LocalEpubService | null = null;
  private epubPublication: EpubPublication | null = null;
  @State @Watch('syncReaderEpubCatalog') private epubToc: EpubTocEntry[] = [];
  private readonly readerEpubCatalog = new ListDataSource<EpubTocEntry>();
  @State private epubJobs: EpubReaderJob[] = [];
  @State private epubPercent: number = 0;
  @State private epubCustomTypography: boolean = false;
  private readonly epubTypographyBooks = new Set<string>();
  private epubLocation = '';
  private epubAddress = '';
  private epubSaveTimer = -1;
  private epubNavigationRequest = 0;
  private chapterCacheService: ChapterCacheService | null = null;
  private readerConfigStore: ReaderConfigStore | null = null;
  private contentRequestId: number = 0;
  private readonly pendingPrefetch = new Map<string, Promise<ChapterContent>>();
  private chapterPrefetchRequest: SourceRequestCancellation | null = null;
  private prefetchWork: Promise<void> = Promise.resolve();
  private prefetchGeneration: number = 0;
  private readerLastInteraction: number = 0;
  @State private readerScrollOffset: number = 0;
  @State private readerRefreshing: boolean = false;
  private sourceLoginFromReader: boolean = false;
  private sourceLoginReturnPage: string = 'sources';
  private switchFromReader: boolean = false;
  private restoringReaderPosition: boolean = true;
  private readerRestoreTimer: number = -1;
  private readerRestoreRequestId: number = -1;
  private readerRestorePosition: number = 0;
  private readerRestoreFraction: number = -1;
  private readerRestoreTextOffset: number = -1;
  private readerContentHeight: number = 0;
  @State readerScrollPercent: number = 0;
  private readerViewportHeight: number = 0;
  private readerViewportWidth: number = 0;
  private readerPagerWidth: number = 0;
  private readerPagerHeight: number = 0;
  private readonly preparedReaderPages: Map<string, ReaderPreparedPages> = new Map();
  private readerPrepared: ReaderPreparedPages | null = null;
  private readerFaceRevision: number = 0;
  private readerSystemLines: ReaderSystemLines | null = null;
  private readerLineLayoutKey: string = '';
  private readerPageBufferTimer: number = -1;
  private readerPageCountTimer: number = -1;
  private readerPageCountStartedAt: number = 0;
  @State private readerPageCountWaiting: boolean = false;
  private readerPaginationWarmup: number = 0;
  private readerPaginationAttempt: string = '';
  private readerPaginationTimer: number = -1;
  // Keep the exact character position when temporary page boundaries move.
  private readerPagedAnchor: number = -1;
  @State private pagedChapterGap: number = 0;
  private readonly readerScroller: Scroller = new Scroller();
  private readonly controller: webview.WebviewController = new webview.WebviewController();
  private readonly evaluator: RuleEvaluator = new RuleEvaluator(this.controller);
  private readonly searchService: BookSourceSearchService = new BookSourceSearchService(this.evaluator);
  private readonly exploreService: BookSourceExploreService = new BookSourceExploreService(this.searchService);
  private readonly infoService: BookSourceInfoService = new BookSourceInfoService(this.evaluator);
  private readonly tocService: BookSourceTocService = new BookSourceTocService(this.evaluator);
  private readonly chapterWeb: ChapterWebQueue = new ChapterWebQueue();
  private readonly contentService: BookSourceContentService = new BookSourceContentService(this.evaluator);
  private readonly loginService: BookSourceLoginService = new BookSourceLoginService(this.evaluator);
  private readonly reviewService: BookSourceReviewService = new BookSourceReviewService(this.evaluator, this.chapterWeb);

  aboutToAppear(): void {
    this.contentService.setChapterWeb(this.chapterWeb);
    this.searchService.setPageWeb(this.chapterWeb);
    this.infoService.setPageWeb(this.chapterWeb);
    this.tocService.setPageWeb(this.chapterWeb);
    NativeAudioService.shared.addListener(this.onPlayback);

    const params = this.getUIContext().getRouter().getParams() as Record<string, string> | undefined;
    const section: string = params?.readerSection ?? '';
    if (section === 'sources' || section === 'settings' || section === 'explore') {
      this.readerSection = section;
      this.currentPage = section;
      if (section === 'settings') this.openSettingsPage();
    }
    if (section === 'verification') {
      this.readerSection = section;
      this.currentPage = 'sourceLogin';
    }
    // 书源提示只交给当前 ArkUI 页面，不写入系统日志，避免意外记录登录或响应内容。
    this.evaluator.setToastHandler((source: BookSource, message: string, longDuration: boolean): void => {
      const sourceTag: string = source.bookSourceName.trim().length > 0 ? source.bookSourceName : source.bookSourceUrl;
      this.getUIContext().getPromptAction().showToast({
        message: `${sourceTag}: ${message}`,
        duration: longDuration ? 5000 : 2000
      });
    });
    this.evaluator.setExploreRefreshHandler((source: BookSource): void => {
      if (!this.enteringExplore() || this.exploreSourceUrl !== source.bookSourceUrl) {
        throw new Error('只能刷新当前正在显示的探索书源');
      }
      // 不在 JSProxy 同步调用里立即重入 ArkWeb；由 executeExploreAction 在完成后消费。
      this.pendingExploreRefreshUrl = source.bookSourceUrl;
    });
    this.evaluator.setVerificationHandler((source: BookSource, _context,
      request: SourceVerificationRequest): Promise<SourceVerificationResult> => {
      return this.openSourceVerification(source, request);
    }, (): void => {
      this.cancelSourceVerification('规则环境已卸载，书源验证已取消');
    });
    const startup = ShelfStartup.take();
    if (startup !== null) {
      this.applyShelfStartup(startup);
    } else {
      if (this.readerSection.length === 0) void this.loadShelfDisplay();
      void this.loadShelf();
      void Promise.all([this.loadAppAppearance(), this.loadAppWallpaper()]).then(() => {
        this.initialPresentationReady = true;
      });
    }
    if (this.readerSection.length === 0) {
      const context = this.appearanceContext();
      this.subscriptionStartup = readSubscriptionStartup(new RssStore(context)).catch((): SubscriptionStartupData | null => null);
      this.browserSession.prepareStartup(context);
      void this.loadSubscriptionDisplay();
    }
    void this.loadBrowserPreferences();
    const loadRemaining = (): void => {
      if (startup !== null) void this.loadRecentReading();
      void this.loadImportedSources().then(() => {
        if (section === 'verification') this.presentReaderVerification();
      });
      void this.loadReaderConfig();
    };
    if (startup === null) loadRemaining();
    else this.startupWorkTimer = setTimeout(() => {
      this.startupWorkTimer = -1;
      loadRemaining();
    }, 80);
    if (this.readerSection.length === 0) {
      setTimeout(() => {
        try { new VideoFileCache(this.appearanceContext()).purgeIncomplete(); } catch (_) {}
      }, 1500);
    }
  }

  private readonly onPlayback = (state: AudioState): void => {
    const previous = this.playback;
    this.playback = state;
    if (previous.speechChapter !== state.speechChapter || previous.speechOffset !== state.speechOffset ||
      previous.phase !== state.phase) this.followSpeech();
  };

  onPageShow(): void {
    this.appPageVisible = true;
    if (this.currentPage === 'reader') {
      this.syncReaderWindow();
      if (this.readerImmersivePanel === 'settings') this.refreshReaderSystemBrightness();
    }
    void this.restoreExploreSelection();
    this.refreshSystemMotion();
    if (this.readerPrepared?.cursor.complete === false) this.rebuildReaderPages();
    this.queueReaderPageBuffer();
    void this.fillImportedBookDetails();
  }

  onPageHide(): void {
    this.clearScrollingFrost();
    this.appPageVisible = false;
    this.pauseSearchForPower();
    this.scrollFrameRate.stop();
    this.readerFingerDown = false;
    this.cancelReaderPageWork();
    this.cancelChapterPrefetch();
    if (this.currentPage === 'reader') {
      void this.saveCurrentReadingPosition();
      if (this.readerBrightnessPreview !== undefined) this.cancelReaderBrightnessPreview();
      this.syncReaderWindow();
    }
  }

  aboutToDisappear(): void {
    this.scrollFrameRate.stop();
    this.clearReaderLoadTimers();
    this.cancelBookCatalogRefresh();
    this.clearScrollingFrost();
    if (this.startupWorkTimer >= 0) clearTimeout(this.startupWorkTimer);
    this.clearShelfRefreshNotice();
    this.appPageVisible = false;
    this.cancelReaderPageWork();
    this.importedDetailsQueue.clear();
    this.pauseSearchForPower();
    if (this.sourcePickerTimer >= 0) {
      clearTimeout(this.sourcePickerTimer);
      this.sourcePickerTimer = -1;
    }
    if (this.currentPage === 'reader') void this.saveCurrentReadingPosition();
    this.cancelChapterPrefetch();
    this.cancelReaderBrightnessPreview();
    this.syncReaderWindow(false);
    this.systemMotionRequest++;
    NativeAudioService.shared.removeListener(this.onPlayback);
  }

  private async refreshSystemMotion(): Promise<void> {
    const request: number = ++this.systemMotionRequest;
    try {
      const context = this.getUIContext().getHostContext() as common.UIAbilityContext;
      const scale: string = await settings.getValue(context, settings.display.ANIMATOR_DURATION_SCALE);
      if (request === this.systemMotionRequest && typeof scale === 'string' && scale.trim().length > 0) {
        const durationScale: number = Number(scale);
        if (Number.isFinite(durationScale) && durationScale >= 0) {
          this.systemReduceMotion = durationScale === 0;
        }
      }
    } catch (_) {
      // Some devices do not expose this system setting. The app switch remains available.
    }
  }

  private async presentReaderVerification(): Promise<void> {
    const session = ReaderVerificationRoute.pending();
    if (session === null) {
      this.returnToReaderAfterVerification();
      return;
    }
    session.cancel = (message: string): void => this.cancelSourceVerification(message);
    try {
      const result: SourceVerificationResult = await this.openSourceVerification(session.source, session.request);
      ReaderVerificationRoute.complete(session, result);
    } catch (error) {
      ReaderVerificationRoute.fail(session, new Error(error instanceof Error ? error.message : String(error)));
      this.returnToReaderAfterVerification();
    }
  }

  private returnToReaderAfterVerification(): void {
    if (this.readerSection !== 'verification') return;
    this.readerSection = '';
    this.getUIContext().getRouter().back();
  }

  /** 系统返回先处理当前弹层，再按阅读入口返回上一页。 */
  onBackPress(): boolean {
    this.tapAt = 0;
    this.backDragRoute = '';
    this.backDragX = 0;
    if (this.currentPage === 'shelf' && (this.shelfManageOpen || this.shelfGroupPickerOpen || this.shelfActionBook ||
      this.shelfSelectingBooks)) {
      this.goBack();
      return true;
    }
    if (this.currentPage !== 'shelf') {
      this.goBack();
      return true;
    }
    return false;
  }

  private readerBackTarget(): string {
    if (this.readerOpenedFromDetail || (this.detailBook !== null && !this.isOnShelf(this.detailBook))) return 'detail';
    return this.detailBook !== null && WebBookStore.isWebBook(this.detailBook) && this.detailReturnPage === 'browser' ?
      'browser' : 'shelf';
  }

  /** 离开正文统一保存进度并取消恢复任务；目标页面由“返回”或“目录”入口明确指定。 */
  private leaveReaderPage(targetPage: string): void {
    if (this.currentPage !== 'reader') {
      return;
    }
    this.cancelChapterPrefetch();
    const saving = this.saveCurrentReadingPosition();
    this.contentRequestId++;
    this.contentLoading = false;
    this.tocLoading = false;
    this.readerOpeningBook = false;
    this.resetChapterReviews();
    this.clearChapterSearch();
    this.cancelReaderRestore();
    this.mixedResumePosition = null;
    this.readerControlsVisible = false;
    this.readerImmersivePanel = '';
    this.readerTapZoneDraft = null;
    this.videoFullscreen = false;
    this.videoControlsLocked = false;
    this.readerMediaKind = '';
    this.readerAudioKey = '';
    this.visualChapter = null;
    this.webBookStore?.clearCache();
    const finished = this.detailBook;
    this.currentPage = targetPage;
    if (targetPage !== 'toc') {
      this.readerOpenedFromDetail = false;
      if (finished !== null && !this.isOnShelf(finished) && finished.durChapterTime > 0) {
        void saving.then(() => this.promptFirstShelfAddition(finished, targetPage));
      }
    }
  }

  private goBack(): void {
    if (this.tocDownloadCustomOpen) {
      this.tocDownloadCustomOpen = false;
      return;
    }
    if (this.currentPage === 'explore' && this.exploreBookSearchOpen) {
      this.closeExploreBookSearch();
      return;
    }
    if (this.currentPage === 'shelf') {
      if (this.shelfActionBook) {
        this.shelfActionBook = null;
        return;
      }
      if (this.shelfSelectionGroupsOpen) {
        this.shelfSelectionGroupsOpen = false;
        return;
      }
      if (this.shelfSelectingBooks) {
        this.closeShelfSelection();
        return;
      }
      if (this.shelfManageOpen) {
        if (this.shelfMoveGroupOpen) this.shelfMoveGroupOpen = false;
        else if (this.shelfNewGroupOpen) this.shelfNewGroupOpen = false;
        else this.closeShelfManagement();
      } else if (this.shelfGroupPickerOpen) {
        this.shelfGroupPickerOpen = false;
        this.shelfNewGroupOpen = false;
      }
      return;
    }
    if (this.currentPage === 'reader' && this.readerDetailOpen) {
      this.closeReaderBookDetail();
      return;
    }
    if (this.readerDownloadOpen) {
      this.backReaderDownloads();
      return;
    }
    if (this.bookDownloadManagerVisible()) {
      if (this.downloadManagerJob) {
        this.downloadManagerJob = '';
        this.downloadManagerFailures = false;
      } else {
        this.currentPage = this.downloadManagerCurrentBook ? 'toc' : 'settings';
      }
      return;
    }
    if (this.currentPage === 'reader' && this.videoControlsLocked) return;
    if (this.currentPage === 'reader' && this.videoFullscreen) {
      this.videoFullscreen = false;
      return;
    }
    if (this.currentPage === 'browser' && this.browserToolsPanel) {
      this.browserToolsPanel = this.browserToolsPanel === 'web' ? 'browser' : '';
      return;
    }
    if (this.currentPage === 'reader' && this.reviewTarget !== null) {
      this.closeSourceReviews();
      return;
    }
    if (this.readerRulesVisible) {
      this.closeReaderRules();
      return;
    }
    if (this.readerTapZoneDraft !== null) {
      this.closeReaderTapZoneEditor();
      return;
    }
    if (this.readerLayoutRoute) {
      this.backReaderLayout();
      return;
    }
    if (this.chapterSearchVisible) {
      this.chapterSearchVisible = false;
      return;
    }
    if (this.bookmarksVisible) {
      this.closeBookmarks();
      return;
    }
    if (this.currentPage === 'sourceSwitch') {
      if (this.switchCommitting) return;
      this.switchSequence++;
      this.resetSourceSwitch();
      if (this.switchFromReader) this.resumeReaderFromPanel();
      else this.currentPage = 'detail';
      this.switchFromReader = false;
      return;
    }
    if (this.currentPage === 'theme') {
      this.currentPage = 'settings';
      return;
    }
    if (this.currentPage === 'localBackup') {
      if (this.backupBusy) return;
      this.clearBackupPreview();
      this.currentPage = 'settings';
      return;
    }
    if (this.currentPage === 'webBook') {
      if (this.savingWebBook) return;
      if (this.webBookBrowserPage !== null) {
        this.webBookBrowserPage = null;
        this.webBookBrowserAddress = '';
        this.webBookPreview = false;
        this.currentPage = 'browser';
      } else if (this.webBookPreview) this.webBookPreview = false;
      else this.currentPage = 'shelf';
      return;
    }
    if (this.currentPage === 'browser') {
      if (this.browserSection !== 'main') this.closeBrowserSection();
      else if (!this.browserSession.back()) this.returnFromBrowser();
      return;
    }
    if (this.currentPage === 'subscriptions') {
      if (this.subscriptionSection === 'sources') this.currentPage = 'shelf';
      else if (this.subscriptionSection === 'article') this.subscriptionSection = 'articles';
      else if (this.subscriptionSection === 'favoriteArticle') this.subscriptionSection = 'favorites';
      else this.subscriptionSection = 'sources';
      return;
    }
    if (this.currentPage === 'sourceEdit') {
      this.cancelSourceEdit();
      return;
    }
    if (this.readerSection === 'verification' && !this.sourceVerificationActive) {
      ReaderVerificationRoute.cancel('用户取消了书源验证');
      this.returnToReaderAfterVerification();
      return;
    }
    if (this.currentPage === 'settings' && this.settingsSection) {
      if (this.settingsSection === 'speechSources') {
        if (this.speechSourceBusy) return;
        this.settingsSection = 'speech';
        return;
      }
      this.settingsSection = '';
      return;
    }
    if (this.readerSection.length > 0 && this.currentPage === this.readerSection) {
      this.getUIContext().getRouter().back();
      return;
    }
    if (this.currentPage === 'explore') this.cancelExploreTextTimers();
    if (this.currentPage === 'sourceLogin' && this.sourceVerificationActive) {
      if (this.sourceVerificationAwaiting) {
        this.cancelSourceVerification('用户取消了书源验证');
      } else {
        this.closeSourceVerification();
      }
      return;
    }
    if (this.currentPage === 'replaceRules') {
      this.currentPage = 'settings';
      return;
    }
    if (this.currentPage === 'reader') {
      if (this.readerControlsVisible || this.readerImmersivePanel.length > 0) {
        this.readerImmersivePanel = '';
        this.readerControlsVisible = false;
      } else if (this.isMixedChapterGallery()) this.returnToMixedChapter();
      else this.leaveReaderPage(this.readerBackTarget());
    } else if (this.currentPage === 'toc') {
      this.contentRequestId++;
      this.tocLoading = false;
      this.currentPage = 'detail';
    } else if (this.currentPage === 'detail') {
      this.currentPage = this.detailReturnPage;
    } else if (this.currentPage === 'sourceLogin') {
      if (!this.sourceLoginBusy) {
        if (this.sourceLoginFromReader) {
          this.finishReaderSourceLogin();
        } else {
          this.syncWebLoginCookie();
          this.resetSourceVerification();
          this.currentPage = this.sourceLoginReturnPage;
          this.sourceLoginReturnPage = 'sources';
        }
      }
    } else if (this.currentPage === 'sources') {
      if (this.sourceExporting || this.sourceImporting || this.sourceSaving || this.sourceChecking) return;
      if (this.sourceImportOpen) this.sourceImportOpen = false;
      else if (this.sourceLinkOpen) this.closeSourceLink();
      else if (this.sourceGroupOpen) this.sourceGroupOpen = false;
      else if (this.sourceCheckOpen) this.sourceCheckOpen = false;
      else if (this.sourceManaging) this.finishSourceSelection();
      else this.currentPage = this.sourcesReturnPage;
    } else if (this.currentPage === 'search') {
      this.currentPage = this.searchReturnPage;
    } else {
      this.currentPage = 'shelf';
    }
  }

  /** 启动时读取原生书架，失败时显示错误且不覆盖原数据。 */
  private applyShelfStartup(data: ShelfStartupData): void {
    const context = this.appearanceContext();
    this.shelfStore = new BookShelfStore(context);
    this.shelfLayoutStore = new ShelfLayoutStore(context);
    this.shelfBooks = data.books;
    this.shelfLayout = ensureShelfAddedAt(data.layout ?? this.shelfLayout, data.books, Date.now());
    this.shelfLayoutReady = data.layout !== null;
    this.shelfDisplay = data.display ?? this.shelfDisplay;
    this.shelfDisplayLoading = false;
    this.shelfReady = true;
    this.availableWidth = this.windowWidth;
    this.availableHeight = this.windowHeight;
    if (data.appearance !== null) {
      this.appAppearance = data.appearance;
      try {
        applyNativeAppearance(context, this.appAppearance.mode);
        AppStorage.setOrCreate(IMMERSIVE_LEVEL_KEY, this.immersiveLevel());
        AppStorage.setOrCreate(APP_MOTION_DAMPING_KEY, this.appMotionDamping());
        this.appAppearanceReady = true;
      } catch (_) {
        this.appAppearanceError = '应用外观设置失败';
      }
    } else {
      this.appAppearanceError = '应用外观读取失败';
    }
    this.appWallpaper = data.wallpaper ?? emptyAppWallpaper();
    this.appWallpaperReady = true;
    this.initialPresentationReady = true;
  }

  private async loadShelf(committedBooks: Book[] | null = null): Promise<void> {
    this.shelfMessage = '正在读取本机书架…';
    this.shelfMessageIsError = false;
    try {
      const context: common.UIAbilityContext = this.getUIContext().getHostContext() as common.UIAbilityContext;
      this.shelfStore = new BookShelfStore(context);
      this.shelfLayoutStore = new ShelfLayoutStore(context);
      this.shelfLayoutReady = false;
      const shelfData = await Promise.all([committedBooks === null ? this.shelfStore.loadBooks() :
        Promise.resolve(committedBooks), this.readShelfLayout()]);
      const books = shelfData[0];
      const layout = shelfData[1];
      this.shelfBooks = [...books];
      if (layout !== null) {
        this.shelfLayout = ensureShelfAddedAt(layout, books, Date.now());
        this.shelfLayoutReady = true;
      }
      this.shelfMessage = '';
      this.shelfReady = true;
      if (layout !== null && (layout.manualOrder.length !== this.shelfLayout.manualOrder.length ||
        layout.manualOrder.some((key: string, index: number) => key !== this.shelfLayout.manualOrder[index]) ||
        Object.keys(layout.addedAt).length !== Object.keys(this.shelfLayout.addedAt).length ||
        this.shelfLayout.manualOrder.some((key: string) => layout.addedAt[key] !== this.shelfLayout.addedAt[key]))) {
        await this.persistShelfLayout(this.shelfLayout);
      }
      await this.loadRecentReading();
      if (this.bookDownloadManagerVisible() || this.readerDownloadOpen) void this.restoreBookDownloads();
    } catch (error) {
      const message: string = error instanceof Error ? error.message : JSON.stringify(error);
      this.shelfMessage = `书架读取失败：${message}`;
      this.shelfMessageIsError = true;
      // 读取失败时禁止新增或移除，避免用空书架覆盖无法解析的原数据。
      this.shelfReady = false;
    }
  }

  /** 启动时读取用户书源；读取失败时禁止写入，避免覆盖已有数据。 */
  private async loadImportedSources(): Promise<void> {
    this.sourceMessage = '正在读取已导入书源…';
    this.sourceMessageIsError = false;
    try {
      const context: common.UIAbilityContext = this.getUIContext().getHostContext() as common.UIAbilityContext;
      this.sourceAuthStore = new BookSourceAuthStore(context);
      this.evaluator.setAuthStore(this.sourceAuthStore);
      BookSourceHttpClient.setAuthStore(this.sourceAuthStore);
      this.exploreService.setInfoStore(new ExploreInfoStore(context));
      this.exploreSelectionStore = new ExploreSelectionStore(context);
      this.exploreSavedSelection = this.exploreSelectionStore.load().catch((): ExploreSelection | null => null);
      this.exploreSavedFirstPage = this.exploreSelectionStore.loadFirstPage().catch((): ExploreFirstPage | null => null);
      this.sourceStore = new BookSourceStore(context);
      this.sourcePickerStore = new SourcePickerStore(context);
      this.searchPicker = await this.sourcePickerStore.load('search');
      this.explorePicker = await this.sourcePickerStore.load('explore');
      try {
        this.favoriteSourceUrls = await this.sourcePickerStore.loadFavorites();
        this.sourceFavoritesReady = true;
      } catch (_) {
        this.sourceFavoritesReady = false;
        hilog.warn(LOG_DOMAIN, LOG_TAG, 'Could not load source favorites.');
      }
      this.importedSources = await this.sourceStore.loadSources();
      this.rebuildSourceIndex();
      this.syncSearchSources();
      this.refreshSourceGroups();
      await this.refreshSourceAuthLabels();
      this.sourceMessage = '';
      this.sourceReady = true;
      void this.fillImportedBookDetails();
      this.tryRunPendingSearch();
      this.restoreExploreSelection();
    } catch (error) {
      const message: string = error instanceof Error ? error.message : String(error);
      this.sourceMessage = `书源读取失败：${message}`;
      this.sourceMessageIsError = true;
      this.sourceReady = false;
    }
  }

  /** 书源地址索引：搜索结果、书架封面与换源都会按地址查找，线性扫描在几百个书源时非常昂贵。 */
  private rebuildSourceIndex(): void {
    const index: Map<string, BookSource> = new Map<string, BookSource>();
    for (const source of this.importedSources) {
      index.set(source.bookSourceUrl, source);
    }
    this.sourceIndex = index;
    this.sourceIndexLength = this.importedSources.length;
  }

  private findImportedSource(origin: string, enabledOnly: boolean = false): BookSource | null {
    // 长度变化（导入、删除、还原）时重建；同长度的替换由写入路径显式调用 rebuildSourceIndex。
    if (this.sourceIndexLength !== this.importedSources.length) this.rebuildSourceIndex();
    const found: BookSource | undefined = this.sourceIndex.get(origin);
    return found !== undefined && (!enabledOnly || found.enabled) ? found : null;
  }

  private async saveImportedSources(nextSources: BookSource[], successMessage: string): Promise<boolean> {
    if (!this.sourceReady || this.sourceStore === null || this.sourceSaving) {
      return false;
    }
    this.sourceSaving = true;
    this.sourceMessageIsError = false;
    try {
      await this.sourceStore.saveSources(nextSources);
      this.importedSources = [...nextSources];
      this.rebuildSourceIndex();
      this.refreshSourceCheckSelection();
      this.syncSearchSources();
      this.refreshSourceGroups();
      this.sourceMessage = '';
      this.showOperationNotice(successMessage);
      return true;
    } catch (error) {
      const message: string = error instanceof Error ? error.message : String(error);
      this.sourceMessage = `书源保存失败：${message}`;
      this.sourceMessageIsError = true;
      return false;
    } finally {
      this.sourceSaving = false;
    }
  }

  /** 同 URL 再导入表示更新规则，搜索和探索的本机启停状态都必须保留。 */
  private mergeImportedSources(incoming: BookSource[]): BookSource[] {
    return mergeBookSources(this.importedSources, incoming);
  }

  private getFilteredImportedSources(): BookSource[] {
    return this.filteredManagerSources;
  }

  private refreshManagerSources(): void {
    const matches = filterBookSources(this.importedSources, this.sourceKeyword);
    const favorites = new Set<string>(this.favoriteSourceUrls);
    this.filteredManagerSources = matches.filter((source: BookSource) =>
      (this.sourceCategory === 6 || bookSourceCategory(source) === this.sourceCategory) &&
      bookSourceInGroup(source, this.sourceGroupFilter) && this.matchesSourceStatus(source, favorites));
    if (this.sourceManaging) this.sourceManagementRows.replace(this.filteredManagerSources);
    this.sourceBrowseRows.replace(this.filteredManagerSources.slice(0,
      Math.max(SOURCE_BROWSE_BATCH_SIZE, this.sourceBrowseRows.totalCount())));
    this.refreshSourceCheckSelection();
  }

  private matchesSourceStatus(source: BookSource, favorites: Set<string>): boolean {
    switch (this.sourceStatusFilter) {
      case 1: return source.enabled;
      case 2: return !source.enabled;
      case 3: return !!source.loginUrl?.trim();
      case 4: return bookSourceHasExplore(source) && source.enabledExplore;
      case 5: return bookSourceHasExplore(source) && !source.enabledExplore;
      case 6: return favorites.has(source.bookSourceUrl);
      default: return true;
    }
  }

  private updateSourceManagerFilters(): void {
    this.refreshManagerSources();
    if (this.currentPage === 'sources') this.resetSourceBrowse();
  }

  private refreshSourceGroups(): void {
    this.sourceGroups = bookSourceGroupNames(this.importedSources);
    this.pickerGroupOptions = ['全部分组', '未分组'].concat(this.sourceGroups.map((group: string) => this.sourceGroupLabel(group)))
      .map((label: string): SelectOption => ({ value: label }));
    if (this.sourceGroupFilter && !this.sourceGroups.includes(this.sourceGroupFilter)) this.sourceGroupFilter = null;
    this.refreshManagerSources();
  }

  private sourceGroupIndex(): number {
    if (this.sourceGroupFilter === null) return 0;
    if (this.sourceGroupFilter === '') return 1;
    return this.sourceGroups.indexOf(this.sourceGroupFilter) + 2;
  }

  private sourceGroupLabel(group: string): string {
    return group === '全部分组' || group === '未分组' ? `分组：${group}` : group;
  }

  private resetSourceBrowse(): void {
    this.sourceBrowseRows.replace(this.filteredManagerSources.slice(0, SOURCE_BROWSE_BATCH_SIZE));
    if (this.sourceManaging) this.sourceManagementScroller.scrollEdge(Edge.Top);
    else {
      this.sourcesOffset = 0;
      this.sourcesScroller.scrollEdge(Edge.Top);
    }
    this.refreshSourceAuthLabels();
  }

  private loadNextSourceBatch(lastVisibleIndex: number): void {
    // ListItem 0 is the header. Start appending before the last cards enter the viewport.
    const loaded = this.sourceBrowseRows.totalCount();
    if (lastVisibleIndex >= loaded - 4 && loaded < this.filteredManagerSources.length) {
      this.sourceBrowseRows.append(this.filteredManagerSources.slice(loaded, loaded + SOURCE_BROWSE_BATCH_SIZE));
    }
  }

  private openSourceEditor(source: BookSource): void {
    if (!this.sourceReady || this.sourceSaving || this.sourceImporting || this.searching || this.exploring) return;
    this.editingSourceId = source.bookSourceUrl;
    this.editingSourceJson = JSON.stringify(source, null, 2);
    this.sourceEditDirty = false;
    this.currentPage = 'sourceEdit';
  }

  private closeSourceEditor(): void {
    this.currentPage = 'sources';
    this.editingSourceId = '';
    this.editingSourceJson = '';
    this.sourceEditDirty = false;
  }

  private cancelSourceEdit(): void {
    if (this.sourceSaving) return;
    if (!this.sourceEditDirty) {
      this.closeSourceEditor();
      return;
    }
    this.getUIContext().showAlertDialog({
      title: '放弃本次修改？',
      message: '尚未保存的编辑会丢弃。',
      primaryButton: { value: '继续编辑', action: () => {} },
      secondaryButton: { value: '放弃修改', fontColor: '#FFC23B30', action: () => this.closeSourceEditor() }
    });
  }

  /** 通过原生存储提交后再更新搜索和探索，否则保留编辑草稿。 */
  private async saveSourceEdit(json: string): Promise<void> {
    const originalId: string = this.editingSourceId;
    const next: BookSource[] = replaceEditedBookSource(this.importedSources, originalId, json);
    if (!await this.saveImportedSources(next, '书源修改已保存')) {
      throw new Error(this.sourceMessageIsError ? this.sourceMessage : '书源正在处理中，请重试');
    }
    const edited: BookSource | null = this.findImportedSource(originalId);
    if (edited !== null) {
      this.refreshActiveSourcesAfterImport([edited]);
      if (filterBookSources([edited], this.sourceKeyword).length === 0) {
        this.sourceKeyword = '';
        this.resetSourceBrowse();
        this.refreshManagerSources();
      }
    }
    this.closeSourceEditor();
    this.refreshSourceAuthLabels().catch(() => {});
  }

  /** 当前探索书源被禁用或删除后立即清空旧分类和结果，避免返回后继续使用失效来源。 */
  private clearActiveExplore(message: string): void {
    this.cancelExploreTextTimers();
    this.exploreKindsRequestId++;
    this.exploreKindsLoading = false;
    this.exploreSourceUrl = '';
    this.exploreSourceName = '尚未选择书源';
    this.exploreKinds = [];
    this.activeExploreKindIndex = -1;
    this.clearExploreBookSearch();
    this.exploreCategoryCache.clear();
    this.resetExploreResults();
    this.exploreMessage = message;
    this.exploreMessageIsError = true;
  }

  /** 覆盖导入后刷新对应探索分类；搜索后续页从最新书源列表取规则。 */
  private refreshActiveSourcesAfterImport(incoming: BookSource[]): void {
    if (this.exploreSourceUrl.length > 0) {
      for (const source of incoming) {
        if (source.bookSourceUrl === this.exploreSourceUrl) {
          const updated: BookSource | null = this.getActiveExploreSource();
          if (updated === null) {
            this.clearActiveExplore('当前探索书源已不可用，请重新选择');
          } else {
            this.exploreCategoryCache.clear();
            this.selectExploreSource(updated);
          }
          break;
        }
      }
    }
  }

  private async importBookSources(): Promise<void> {
    if (!this.sourceReady || this.sourceImporting || this.sourceSaving || this.searching || this.exploring) {
      return;
    }
    this.sourceImporting = true;
    this.sourceMessageIsError = false;
    try {
      const context: common.UIAbilityContext = this.getUIContext().getHostContext() as common.UIAbilityContext;
      const importer: BookSourceImportService = new BookSourceImportService(context);
      const sources: BookSource[] = await importer.selectAndRead();
      if (sources.length === 0) {
        this.sourceMessage = '未选择书源文件';
        return;
      }
      this.openSourceImportPreview(sources);
    } catch (error) {
      const message: string = error instanceof Error ? error.message : String(error);
      this.sourceMessage = `书源导入失败：${message}`;
      this.sourceMessageIsError = true;
    } finally {
      this.sourceImporting = false;
    }
  }

  private closeSourceLink(): void {
    this.sourceLinkOpen = false;
    this.sourceLink = '';
  }

  private async importSourceLink(): Promise<void> {
    if (!this.sourceLinkOpen || !this.sourceReady || this.sourceImporting || this.sourceSaving ||
      this.searching || this.exploring) return;
    this.sourceImporting = true;
    this.sourceMessage = '';
    this.sourceMessageIsError = false;
    try {
      const context = this.appearanceContext();
      this.openSourceImportPreview(await new BookSourceImportService(context).readFromUrl(this.sourceLink));
    } catch (error) {
      this.sourceMessage = error instanceof Error ? error.message : '书源链接导入失败';
      this.sourceMessageIsError = true;
    } finally {
      this.sourceImporting = false;
    }
  }

  private openSourceImportPreview(sources: BookSource[]): void {
    const unique = new Map<string, BookSource>();
    const installed = new Set<string>(this.importedSources.map((source: BookSource) => source.bookSourceUrl));
    for (const source of sources) unique.set(source.bookSourceUrl, source);
    this.sourceImportPreview = Array.from(unique.values());
    this.sourceImportDuplicates = new Set<string>(Array.from(unique.keys()).filter((url: string) => installed.has(url)));
    this.sourceImportSelected = Array.from(unique.keys()).filter((url: string) => !installed.has(url));
    this.sourceImportPage = 0;
    this.sourceImportOpen = this.sourceImportPreview.length > 0;
  }

  private selectImportSources(invert: boolean): void {
    if (this.sourceSaving) return;
    const selected = new Set<string>(this.sourceImportSelected);
    this.sourceImportSelected = this.sourceImportPreview.map((source: BookSource) => source.bookSourceUrl)
      .filter((url: string) => !invert || !selected.has(url));
  }

  private toggleImportSource(url: string, checked: boolean): void {
    if (this.sourceSaving || this.sourceImportSelected.includes(url) === checked) return;
    this.sourceImportSelected = checked ? [...this.sourceImportSelected, url] :
      this.sourceImportSelected.filter((value: string) => value !== url);
  }

  private async confirmSourceImport(): Promise<void> {
    if (!this.sourceImportOpen || !this.sourceReady || this.sourceImporting || this.sourceSaving ||
      this.searching || this.exploring) return;
    const selected = new Set<string>(this.sourceImportSelected);
    const sources = this.sourceImportPreview.filter((source: BookSource) => selected.has(source.bookSourceUrl));
    if (sources.length === 0) return;
    const saved: boolean = await this.saveImportedSources(this.mergeImportedSources(sources),
      `成功导入并保存 ${sources.length} 个书源`);
    if (saved) {
      this.refreshActiveSourcesAfterImport(sources);
      this.sourceImportOpen = false;
      this.closeSourceLink();
      void this.refreshSourceAuthLabels();
    }
  }

  private async toggleImportedSource(source: BookSource): Promise<void> {
    if (this.sourceSaving || this.sourceImporting || this.searching || this.exploring) {
      return;
    }
    const updated: BookSource = copyBookSource(source);
    updated.enabled = !source.enabled;
    const nextSources: BookSource[] = setBookSourceEnabled(this.importedSources, source.bookSourceUrl, updated.enabled);
    const saved: boolean = await this.saveImportedSources(nextSources,
      updated.enabled ? '书源搜索已启用' : '书源搜索已禁用');
    if (!saved) {
      return;
    }
    if (this.exploreSourceUrl === source.bookSourceUrl) {
      if (updated.enabled) {
        this.exploreSourceName = updated.bookSourceName;
      } else {
        this.clearActiveExplore('当前书源已禁用，探索分类和旧结果已清除');
      }
    }
  }

  /** 探索开关独立于搜索开关；没有 exploreUrl 时不允许伪启用。 */
  private async toggleImportedSourceExplore(source: BookSource): Promise<void> {
    if (this.sourceSaving || this.sourceImporting || this.searching || this.exploring) {
      return;
    }
    if (!bookSourceHasExplore(source)) {
      this.sourceMessage = '该书源没有 exploreUrl，不能启用探索';
      this.sourceMessageIsError = true;
      return;
    }
    const updated: BookSource = copyBookSource(source);
    updated.enabledExplore = !source.enabledExplore;
    const nextSources: BookSource[] = setBookSourceExploreEnabled(
      this.importedSources, source.bookSourceUrl, updated.enabledExplore);
    const saved: boolean = await this.saveImportedSources(nextSources,
      updated.enabledExplore ? '书源探索已启用' : '书源探索已禁用');
    if (saved && this.exploreSourceUrl === source.bookSourceUrl) {
      if (updated.enabled && updated.enabledExplore) {
        this.selectExploreSource(updated);
      } else {
        this.clearActiveExplore('当前书源探索已禁用，请重新选择其他书源');
      }
    }
  }

  private confirmDeleteImportedSource(source: BookSource): void {
    if (this.sourceSaving || this.sourceImporting || this.searching || this.exploring) {
      return;
    }
    this.getUIContext().showAlertDialog({
      title: '删除书源',
      message: `确定删除“${source.bookSourceName}”吗？书架书籍和已下载正文会保留。`,
      primaryButton: {
        value: '取消',
        action: () => {}
      },
      secondaryButton: {
        value: '删除',
        fontColor: '#FFC23B30',
        action: () => {
          this.deleteImportedSource(source);
        }
      }
    });
  }

  private async deleteImportedSource(source: BookSource): Promise<void> {
    if (this.sourceSaving || this.sourceImporting || this.searching || this.exploring) {
      return;
    }
    const nextSources: BookSource[] = removeBookSource(this.importedSources, source.bookSourceUrl);
    const saved: boolean = await this.saveImportedSources(nextSources, `已删除书源：${source.bookSourceName}`);
    if (!saved) {
      return;
    }
    if (this.exploreSourceUrl === source.bookSourceUrl) {
      this.clearActiveExplore('当前探索书源已删除，请重新选择');
    }
  }

  private selectImportedSource(source: BookSource): void {
    if (this.searching || !this.getSearchSources().some(item => item.bookSourceUrl === source.bookSourceUrl)) return;
    this.searchGlobalMode = false;
    this.searchLockedSource = '';
    this.searchReturnPage = 'sources';
    this.searchSelectedSourceUrls = [source.bookSourceUrl];
    this.refreshSearchScope();
    this.currentPage = 'search';
  }

  private selectImportedExploreSource(source: BookSource): void {
    if (!source.enabled || !source.enabledExplore || !bookSourceHasExplore(source) || this.exploring) {
      return;
    }
    this.exploreOffset = 0;
    this.currentPage = 'explore';
    this.selectExploreSource(source);
  }

  private finishSourceSelection(): void {
    this.sourceManaging = false;
    this.sourceGroupOpen = false;
    this.sourceCheckOpen = false;
    this.resetSourceChecks();
    this.selectedSourceUrls = [];
  }

  private toggleSourceSelection(url: string): void {
    if (this.sourceExporting || this.sourceSaving || this.sourceChecking) return;
    if (this.selectedSourceUrls.includes(url)) {
      this.selectedSourceUrls = this.selectedSourceUrls.filter((selected: string) => selected !== url);
    } else {
      this.selectedSourceUrls = [...this.selectedSourceUrls, url];
    }
  }

  private selectFilteredSources(invert: boolean = false): void {
    this.selectedSourceUrls = changeBookSourceSelection(this.selectedSourceUrls, this.getFilteredImportedSources(), invert);
  }

  private async manageSelectedSources(action: string, label: string, ids: string[] = this.selectedSourceUrls): Promise<void> {
    if (!this.sourceManaging || this.sourceSaving || this.sourceChecking || this.searching || this.exploring || ids.length === 0) return;
    const selected = new Set<string>(ids);
    try {
      const next = applyBookSourceBatch(this.importedSources, ids, action);
      if (!await this.saveImportedSources(next, `已${label} ${ids.length} 个书源`)) return;
      if (action === 'delete') this.selectedSourceUrls = this.selectedSourceUrls.filter((url: string) => !selected.has(url));
      if ((action === 'delete' || action === 'disable') && selected.has(this.exploreSourceUrl)) {
        this.clearActiveExplore('当前探索书源不可用，请重新选择');
      }
      this.resetSourceBrowse();
    } catch (_) {
      this.sourceMessage = '书源操作失败，请重试';
      this.sourceMessageIsError = true;
    }
  }

  private async updateSelectedSourceGroups(add: boolean): Promise<void> {
    if (!this.sourceManaging || this.sourceSaving || this.sourceChecking || this.backupBusy ||
      this.selectedSourceUrls.length === 0) return;
    const next = editBookSourceGroups(this.importedSources, this.selectedSourceUrls, this.sourceGroupInput, add);
    if (next === this.importedSources) {
      this.sourceMessage = '所选书源的分组没有变化';
      this.sourceMessageIsError = false;
      return;
    }
    if (await this.saveImportedSources(next, add ? '已为所选书源添加分组' : '已从所选书源移除分组')) {
      this.sourceGroupOpen = false;
      this.resetSourceBrowse();
    }
  }

  private confirmSourceBatchDelete(): void {
    const ids = this.selectedSourceUrls.slice();
    this.getUIContext().showAlertDialog({
      title: '删除所选书源？', message: `将删除 ${ids.length} 个书源。书架书籍和下载内容会保留。`,
      primaryButton: { value: '取消', action: () => {} },
      secondaryButton: { value: '删除书源', action: () => { this.manageSelectedSources('delete', '删除', ids); } }
    });
  }

  private resetSourceChecks(): void {
    this.sourceCheckResults.clear();
    this.sourceCheckProgress = 0;
    this.sourceCheckReport = emptyBookSourceCheckReport();
    this.sourceCheckTab = 0;
    this.sourceCheckPage = 0;
  }

  private protectedSourceCheck(source: BookSource): boolean {
    return !this.shelfReady || bookSourceHasExplore(source) || !!source.exploreUrl?.trim() ||
      this.shelfBooks.some((book: Book) => book.origin === source.bookSourceUrl);
  }

  private selectedSourcesForCheck(): BookSource[] {
    const selected = new Set<string>(this.selectedSourceUrls);
    return this.importedSources.filter((source: BookSource) => selected.has(source.bookSourceUrl));
  }

  private sourceCheckTargets(): BookSource[] {
    return this.sourceCheckUseFilter ? this.getFilteredImportedSources() : this.selectedSourcesForCheck();
  }

  private refreshSourceCheckSelection(): void {
    if (!this.sourceCheckOpen || this.sourceChecking || this.sourceCheckResults.size === 0) return;
    this.refreshSourceCheckReport(false);
  }

  private refreshSourceCheckReport(preferIssues: boolean): void {
    this.sourceCheckReport = groupBookSourceChecks(this.sourceCheckTargets(), this.sourceCheckResults,
      (source: BookSource): boolean => this.protectedSourceCheck(source));
    if (preferIssues || this.sourceCheckGroupRows().length === 0) {
      this.sourceCheckTab = this.sourceCheckReport.failed.length > 0 ? 1 : this.sourceCheckReport.review.length > 0 ? 2 : 0;
    }
    this.sourceCheckPage = 0;
  }

  private sourceCheckGroupRows(): BookSourceCheckRow[] {
    if (this.sourceCheckTab === 1) return this.sourceCheckReport.failed;
    if (this.sourceCheckTab === 2) return this.sourceCheckReport.review;
    return this.sourceCheckReport.passed;
  }

  private sourceCheckVisibleRows(): BookSourceCheckRow[] {
    const end = (this.sourceCheckPage + 1) * EXPLORE_PAGE_SIZE;
    return this.sourceCheckGroupRows().slice(0, end);
  }

  private async checkSelectedSource(): Promise<void> {
    if (this.sourceChecking || this.sourceSaving || !this.sourceManaging || !this.jsReady) return;
    const keyword = this.sourceCheckKeyword.trim();
    const repeatKeyword = this.sourceCheckRepeatKeyword.trim();
    if (!keyword || (repeatKeyword && repeatKeyword.toLowerCase() === keyword.toLowerCase())) return;
    const sources = this.sourceCheckTargets().slice();
    if (!sources.length) return;
    const alreadyChecked = sources.filter((source: BookSource) => this.sourceCheckResults.get(source.bookSourceUrl)?.source === source).length;
    if (alreadyChecked === sources.length) this.resetSourceChecks();
    this.sourceCheckProgress = alreadyChecked === sources.length ? 0 : alreadyChecked;
    this.sourceChecking = true;
    this.sourceCheckStop = false;
    this.sourceCheckPaused = false;
    this.sourceCheckTotal = sources.length;
    this.sourceMessage = '';
    this.sourceMessageIsError = false;
    try {
      let requests = 0;
      for (const source of sources) {
        while (this.sourceCheckPaused && !(this.sourceCheckStop || this.currentPage !== 'sources')) {
          await new Promise<void>((resolve) => { setTimeout(() => resolve(), 200); });
        }
        if (this.sourceCheckStop || this.currentPage !== 'sources') break;
        const id = source.bookSourceUrl;
        if (this.sourceCheckResults.get(id)?.source === source) continue;
        const category = classifyBookSourceCheck(source);
        if (category !== 'eligible') {
          this.sourceCheckResults.set(id, { source: source, outcome: category });
          this.sourceCheckProgress++;
          continue;
        }
        if (requests > 0) await new Promise<void>((resolve) => { setTimeout(() => resolve(), 750); });
        while (this.sourceCheckPaused && !(this.sourceCheckStop || this.currentPage !== 'sources')) {
          await new Promise<void>((resolve) => { setTimeout(() => resolve(), 200); });
        }
        if (this.sourceCheckStop || this.currentPage !== 'sources') break;
        requests++;
        let outcome = await this.searchService.checkPublicSearch(source, keyword).catch(() => 'uncertain');
        if (outcome === 'gone' && repeatKeyword && !this.sourceCheckStop && !this.protectedSourceCheck(source)) {
          await new Promise<void>((resolve) => { setTimeout(() => resolve(), 1000); });
          while (this.sourceCheckPaused && !this.sourceCheckStop && this.currentPage === 'sources') {
            await new Promise<void>((resolve) => { setTimeout(() => resolve(), 200); });
          }
          if (this.sourceCheckStop || this.currentPage !== 'sources') break;
          if (!this.sourceCheckStop && this.currentPage === 'sources') {
            requests++;
            const second = await this.searchService.checkPublicSearch(source, repeatKeyword).catch(() => 'uncertain');
            if (isConfirmedBrokenBookSource(outcome, second)) outcome = 'confirmed';
            else if (second !== 'gone') outcome = second;
          }
        }
        this.sourceCheckResults.set(id, { source: source, outcome: outcome });
        this.sourceCheckProgress++;
      }
    } finally {
      this.sourceCheckPaused = false;
      this.sourceChecking = false;
      this.refreshSourceCheckReport(true);
    }
  }

  private async manageReviewSourceGroup(): Promise<void> {
    if (!this.sourceManaging || this.sourceChecking || this.sourceSaving || this.backupBusy) return;
    this.refreshSourceCheckReport(false);
    const ids = this.sourceCheckReport.review.map((row: BookSourceCheckRow): string => row.id);
    if (ids.length === 0) return;
    const group = '待复核';
    const next = editBookSourceGroups(this.importedSources, ids, group, true);
    if (next !== this.importedSources && !await this.saveImportedSources(next, `已将 ${ids.length} 个书源归入「待复核」`)) {
      return;
    }
    if (this.currentPage !== 'sources') return;
    this.finishSourceSelection();
    this.sourceCategory = ALL_SOURCE_TYPES;
    this.sourceStatusFilter = 0;
    this.sourceKeyword = '';
    this.sourceGroupFilter = group;
    this.refreshManagerSources();
    this.resetSourceBrowse();
  }

  private editReviewSource(id: string): void {
    const source = this.findImportedSource(id);
    if (source !== null) this.openSourceEditor(source);
  }

  private checkedSourceDeleteCandidates(): BookSource[] {
    return this.sourceCheckTargets().filter((source: BookSource): boolean =>
      isRemovableSourceCheck(source, this.sourceCheckResults.get(source.bookSourceUrl),
        (item: BookSource): boolean => this.protectedSourceCheck(item)));
  }

  private confirmCheckedSourceDelete(): void {
    if (!this.sourceManaging || this.sourceChecking || this.sourceSaving) return;
    const candidates = this.checkedSourceDeleteCandidates();
    if (!candidates.length) {
      this.refreshSourceCheckReport(true);
      return;
    }
    const listed = candidates.slice(0, 5).map((source: BookSource) => source.bookSourceName.slice(0, 48)).join('、');
    this.getUIContext().showAlertDialog({
      title: '删除有问题的书源？',
      message: `将删除 ${candidates.length} 个经两次 HTTP 410 确认的书源：${listed}${candidates.length > 5 ? '等' : ''}。书架书籍和下载内容会保留。`,
      primaryButton: { value: '取消', action: () => {} },
      secondaryButton: { value: '确认删除', action: () => {
        const current = new Set<BookSource>(this.checkedSourceDeleteCandidates());
        if (!candidates.every((source: BookSource): boolean => current.has(source))) {
          this.refreshSourceCheckReport(true);
          this.sourceMessage = '校验结果或选择已变更，请重新确认删除名单。';
          return;
        }
        void this.manageSelectedSources('delete', '删除', candidates.map((source: BookSource): string => source.bookSourceUrl));
      } }
    });
  }

  private async exportSelectedSources(): Promise<void> {
    if (!this.sourceManaging || this.sourceExporting || this.sourceImporting || this.sourceSaving || this.sourceChecking) return;
    const selected = new Set<string>(this.selectedSourceUrls);
    const sources: BookSource[] = this.importedSources.filter((source: BookSource) =>
      selected.has(source.bookSourceUrl));
    if (sources.length === 0) return;
    this.sourceExporting = true;
    this.sourceMessage = '';
    this.sourceMessageIsError = false;
    try {
      const context = this.getUIContext().getHostContext() as common.UIAbilityContext;
      const exported = await new BookSourceImportService(context).selectAndWrite(sources);
      if (exported) {
        this.showOperationNotice(`已导出 ${sources.length} 个书源`);
      }
    } catch (_) {
      this.sourceMessage = '书源导出失败，请检查保存位置后重试';
      this.sourceMessageIsError = true;
    } finally {
      this.sourceExporting = false;
    }
  }

  private openSourceManager(returnPage: string): void {
    this.finishSourceSelection();
    this.sourceBrowseRows.replace(this.filteredManagerSources.slice(0, SOURCE_BROWSE_BATCH_SIZE));
    this.sourcesOffset = 0;
    this.sourceFiltersOpen = false;
    this.sourcesReturnPage = returnPage;
    this.currentPage = 'sources';
    this.refreshSourceAuthLabels();
  }

  /** 只读取状态标签，不把登录信息或 Cookie 内容放进 ArkUI 列表。 */
  private async refreshSourceAuthLabels(): Promise<void> {
    if (this.sourceAuthStore === null) {
      return;
    }
    if (this.currentPage !== 'sources') return;
    const generation = ++this.sourceAuthLabelVersion;
    const id = this.expandedSourceUrl;
    const source = this.findImportedSource(id);
    if (source === null) return;
    let label: string;
    try {
      label = await this.loginService.status(source);
    } catch (_) {
      label = '登录记录读取失败，请重试';
    }
    if (generation === this.sourceAuthLabelVersion && this.currentPage === 'sources' && this.expandedSourceUrl === id) {
      const labels: Record<string, string> = {};
      labels[id] = label;
      this.sourceAuthLabels = labels;
    }
  }

  private sourceAuthLabel(source: BookSource): string {
    return this.sourceAuthLabels[source.bookSourceUrl] || '未配置登录与源变量';
  }

  /** 重新读取单独一个书源的登录状态与源信息，不显示凭据内容。 */
  private async refreshSourceInfo(source: BookSource): Promise<void> {
    if (this.sourceRefreshingUrl.length > 0 || this.sourceSaving || this.sourceImporting) return;
    this.sourceRefreshingUrl = source.bookSourceUrl;
    const page = this.currentPage;
    const current = this.findImportedSource(source.bookSourceUrl);
    if (page === 'sources') this.expandedSourceUrl = source.bookSourceUrl;
    this.sourceMessage = '';
    try {
      const stored = await this.sourceStore?.loadSources();
      const fresh = stored?.find((item: BookSource): boolean => item.bookSourceUrl === source.bookSourceUrl) ?? source;
      const label: string = await this.loginService.status(fresh);
      if (this.findImportedSource(source.bookSourceUrl) !== current || this.sourceSaving || this.sourceImporting) return;
      if (stored !== undefined && current !== null) {
        this.importedSources = this.importedSources.map((item: BookSource): BookSource =>
          item.bookSourceUrl === fresh.bookSourceUrl ? fresh : item);
        this.rebuildSourceIndex();
        this.syncSearchSources();
        this.refreshSourceGroups();
      }
      if (this.currentPage === page && this.sourceLoginSource?.bookSourceUrl === source.bookSourceUrl) {
        this.sourceLoginSource = fresh;
      }
      const next: Record<string, string> = {};
      for (const key of Object.keys(this.sourceAuthLabels)) next[key] = this.sourceAuthLabels[key];
      next[source.bookSourceUrl] = label;
      this.sourceAuthLabelVersion += 1;
      this.sourceAuthLabels = next;
      if (this.sourceLoginSource?.bookSourceUrl === source.bookSourceUrl) this.sourceLoginStatus = label;
      this.sourceMessage = `已刷新《${source.bookSourceName}》的登录状态与书源信息`;
      if (this.currentPage === 'sourceLogin' && this.sourceLoginSource?.bookSourceUrl === source.bookSourceUrl) {
        this.sourceLoginMessage = this.sourceMessage;
        this.sourceLoginMessageIsError = false;
      } else if (this.currentPage === 'sourceEdit') this.showOperationNotice(this.sourceMessage);
      this.sourceMessageIsError = false;
    } catch (error) {
      const message: string = error instanceof Error ? error.message : String(error);
      this.sourceMessage = `刷新《${source.bookSourceName}》失败：${message}`;
      this.sourceMessageIsError = true;
      if (this.currentPage === 'sourceLogin' && this.sourceLoginSource?.bookSourceUrl === source.bookSourceUrl) {
        this.sourceLoginMessage = this.sourceMessage;
        this.sourceLoginMessageIsError = true;
      } else if (this.currentPage === 'sourceEdit') this.showOperationNotice(this.sourceMessage);
    } finally {
      this.sourceRefreshingUrl = '';
    }
  }

  private resetSourceVerification(): void {
    this.sourceWebSession++;
    this.finishSourceWebLoad();
    this.sourceVerificationActive = false;
    this.sourceVerificationAwaiting = false;
    this.sourceVerificationCode = false;
    this.sourceVerificationPrompt = '';
    this.sourceVerificationHasHtml = false;
    this.sourceVerificationTitle = '';
    this.sourceVerificationValue = '';
    this.sourceVerificationHtml = '';
    this.sourceVerificationPreloadJs = '';
    this.sourceVerificationResolve = null;
    this.sourceVerificationReject = null;
    this.sourceWebLoginUrl = '';
  }

  private finishSourceWebLoad(error: string = ''): void {
    if (this.sourceWebLoadTimer !== -1) {
      clearTimeout(this.sourceWebLoadTimer);
      this.sourceWebLoadTimer = -1;
    }
    this.sourceWebLoading = false;
    this.sourceWebError = error;
  }

  private startSourceWebLoad(): void {
    this.finishSourceWebLoad();
    this.sourceWebLoading = true;
    this.sourceWebLoadTimer = setTimeout(() => {
      this.finishSourceWebLoad('网页加载超时，请关闭后重新打开');
    }, 30000);
  }

  /** 控制器绑定后只发起一次初始导航。内嵌 HTML 保留不透明来源。 */
  private loadSourceWebPage(): void {
    const webUrl: string = this.sourceWebLoginUrl;
    if (webUrl.length === 0) {
      return;
    }
    this.startSourceWebLoad();
    try {
      this.sourceLoginScroller.scrollEdge(Edge.Top);
      if (isInlineSourceHtmlUrl(webUrl)) {
        this.webLoginController.loadData(inlineSourceHtmlBase64(webUrl), 'text/html', 'base64');
      } else if (this.sourceVerificationHasHtml) {
        this.webLoginController.loadData(this.sourceVerificationHtml, 'text/html', 'utf-8', webUrl, webUrl);
      } else {
        this.webLoginController.loadUrl(webUrl);
      }
    } catch (_) {
      this.finishSourceWebLoad('ArkWeb 无法打开书源网页');
    }
  }

  /** 只从当前 pending 规则打开验证页；网页内不注册 LegadoRuleBridge。 */
  private async openSourceVerification(source: BookSource,
    request: SourceVerificationRequest): Promise<SourceVerificationResult> {
    if (this.sourceVerificationActive) {
      throw new Error('已有书源验证正在进行，请先完成或取消');
    }
    if (this.sourceAuthStore === null) {
      throw new Error('书源登录存储尚未初始化');
    }
    // 同源按钮等待网页结果时保留正在编辑的表单；切换书源时清除旧输入。
    if (this.sourceLoginSource?.bookSourceUrl !== source.bookSourceUrl) {
      this.sourceLoginRows = [];
      this.sourceLoginValues = {};
      this.sourceLoginVariable = '';
      this.sourceLoginSavedVariable = '';
    }
    this.sourceLoginSource = source;
    this.sourceLoginStatus = '书源验证中';
    this.currentPage = 'sourceLogin';
    this.sourceVerificationActive = true;
    this.sourceVerificationAwaiting = request.awaitResult;
    this.sourceVerificationCode = request.kind === 'code';
    this.sourceVerificationPrompt = this.sourceVerificationCode ? sourceInlinePrompt(request.url) : '';
    this.sourceVerificationHasHtml = request.html !== null;
    this.sourceVerificationTitle = request.title || (request.kind === 'code' ? '输入图片验证码' : '书源网页验证');
    this.sourceVerificationHtml = request.html || '';
    this.sourceVerificationPreloadJs = request.preloadJs;
    this.sourceVerificationValue = '';
    this.sourceLoginMessage = request.awaitResult ? '网页操作完成后，点击“完成验证并继续”' : '完成网页操作后可关闭';
    this.sourceLoginMessageIsError = false;
    this.sourceWebLoginUrl = '';
    this.finishSourceWebLoad();
    const session: number = ++this.sourceWebSession;
    try {
      if (request.kind === 'browser' && !isInlineSourceHtmlUrl(request.url)) {
        // 先写入 Cookie，再挂载 Web，避免首个请求抢在 Cookie 同步前发出。
        await this.seedWebLoginCookie(source, request.url);
      }
      if (session !== this.sourceWebSession) {
        throw new Error('书源网页操作已取消');
      }
    } catch (error) {
      if (session === this.sourceWebSession) {
        this.resetSourceVerification();
      }
      throw new Error(error instanceof Error ? error.message : String(error));
    }
    this.sourceWebLoginUrl = request.url;
    if (!request.awaitResult) {
      return { url: request.url, body: '' };
    }
    return new Promise<SourceVerificationResult>((resolve: (result: SourceVerificationResult) => void,
      reject: (error: Error) => void) => {
      this.sourceVerificationResolve = resolve;
      this.sourceVerificationReject = reject;
    });
  }

  private cancelSourceVerification(message: string): void {
    if (!this.sourceVerificationActive) {
      return;
    }
    const reject: ((error: Error) => void) | null = this.sourceVerificationReject;
    this.resetSourceVerification();
    this.sourceLoginMessage = message;
    this.sourceLoginMessageIsError = true;
    if (reject !== null) {
      reject(new Error(message));
    }
    this.returnToReaderAfterVerification();
  }

  private closeSourceVerification(): void {
    if (!this.sourceVerificationActive || this.sourceVerificationAwaiting) {
      return;
    }
    this.syncWebLoginCookie();
    this.resetSourceVerification();
    this.returnToReaderAfterVerification();
  }

  /** 用户主动完成后才读取 Cookie／DOM；取消和超时不会伪造成功结果。 */
  private async completeSourceVerification(): Promise<void> {
    if (!this.sourceVerificationActive || !this.sourceVerificationAwaiting ||
      this.sourceVerificationResolve === null || this.sourceWebLoading || this.sourceWebError.length > 0) {
      return;
    }
    const resolve: (result: SourceVerificationResult) => void = this.sourceVerificationResolve;
    const session: number = this.sourceWebSession;
    try {
      if (this.sourceVerificationCode) {
        const value: string = this.sourceVerificationValue.trim();
        if (value.length === 0) {
          throw new Error('验证码不能为空');
        }
        resolve({ url: '', body: value });
        this.resetSourceVerification();
        this.returnToReaderAfterVerification();
        return;
      }
      await this.syncWebLoginCookie();
      if (session !== this.sourceWebSession || this.sourceLoginMessageIsError) {
        return;
      }
      const raw: string = await this.webLoginController.runJavaScript('document.documentElement.outerHTML');
      if (session !== this.sourceWebSession) {
        return;
      }
      let body: string = raw;
      try {
        const decoded: string = JSON.parse(raw) as string;
        if (typeof decoded === 'string') {
          body = decoded;
        }
      } catch (_) {
        // 某些 ArkWeb 版本直接返回字符串；保留原值，不把格式差异当作验证成功。
      }
      if (body.trim().length === 0 || body.trim() === 'null' || body.trim() === 'undefined') {
        throw new Error('当前网页正文为空');
      }
      const currentUrl: string = this.webLoginController.getUrl() || this.sourceWebLoginUrl;
      resolve({ url: currentUrl, body: body });
      this.resetSourceVerification();
      this.returnToReaderAfterVerification();
    } catch (error) {
      if (session !== this.sourceWebSession) {
        return;
      }
      const message: string = error instanceof Error ? error.message : String(error);
      this.sourceLoginMessage = `书源验证未完成：${message}`;
      this.sourceLoginMessageIsError = true;
    }
  }

  private async openSourceLogin(source: BookSource, returnPage: string = 'sources'): Promise<void> {
    if (this.sourceLoginBusy || this.sourceSaving || this.sourceImporting || this.sourceVerificationActive) {
      return;
    }
    this.sourceLoginReturnPage = returnPage;
    this.sourceLoginSource = source;
    this.sourceLoginBusy = true;
    this.sourceLoginRows = [];
    this.sourceLoginValues = {};
    this.sourceLoginVariable = '';
    this.sourceLoginSavedVariable = '';
    this.resetSourceVerification();
    this.sourceLoginStatus = '正在读取当前书源状态…';
    this.sourceLoginMessage = '';
    this.sourceLoginMessageIsError = false;
    this.currentPage = 'sourceLogin';
    try {
      const session = await this.loginService.open(source);
      this.applySourceLoginSession(session);
      if (session.webLoginUrl.length > 0) {
        const webUrl: string = resolveBookSourceUrl(session.webLoginUrl, source.bookSourceUrl);
        await this.seedWebLoginCookie(source, webUrl);
        this.sourceWebLoginUrl = webUrl;
        this.sourceLoginMessage = '请在网页中完成登录，再点击“保存网页登录 Cookie”；保存不代表已通过权限校验';
      } else if (session.rows.length > 0) {
        this.sourceLoginMessage = '填写表单后点击“保存并执行登录”，执行结果会显示在此页';
      } else {
        this.sourceLoginMessage = '该书源没有登录配置，仍可在下方编辑源变量';
      }
    } catch (error) {
      const message: string = error instanceof Error ? error.message : String(error);
      this.sourceLoginMessage = `登录配置读取失败：${message}`;
      this.sourceLoginMessageIsError = true;
      this.sourceLoginStatus = '状态读取失败';
    } finally {
      this.sourceLoginBusy = false;
    }
  }

  /** 按当前 URL 注入结构化 Cookie；Domain／Path／Secure／Expires 不再被拆成扁平字符串。 */
  private async seedWebLoginCookie(source: BookSource, webUrl: string): Promise<void> {
    if (this.sourceAuthStore === null) {
      return;
    }
    const auth = await this.sourceAuthStore.load(source.bookSourceUrl);
    const directives: string[] = selectWebCookieDirectives(auth.cookie, auth.cookieJar, webUrl);
    for (const directive of directives) {
      webview.WebCookieManager.configCookieSync(webUrl, directive);
    }
    if (directives.length > 0) {
      await webview.WebCookieManager.saveCookieAsync();
    }
  }

  /** 页面结束和主动保存共用此方法；合并当前实际地址的 Cookie，不清空其他 Path／Domain 元数据。 */
  private async syncWebLoginCookie(): Promise<void> {
    const source: BookSource | null = this.sourceLoginSource;
    if (source === null || this.sourceAuthStore === null || this.sourceWebLoginUrl.length === 0 ||
      this.sourceVerificationCode || isInlineSourceHtmlUrl(this.sourceWebLoginUrl)) {
      return;
    }
    try {
      const browserUrl: string = this.webLoginController.getUrl();
      const currentUrl: string = /^https?:\/\//i.test(browserUrl) ? browserUrl : this.sourceWebLoginUrl;
      const cookie: string = webview.WebCookieManager.fetchCookieSync(currentUrl);
      await webview.WebCookieManager.saveCookieAsync();
      if (cookie.trim().length > 0) {
        await this.sourceAuthStore.saveWebCookie(source.bookSourceUrl, cookie, currentUrl);
      }
      this.sourceLoginStatus = await this.loginService.status(source);
      await this.refreshSourceAuthLabels();
      this.sourceLoginMessage = cookie.trim().length > 0 ?
        '当前书源的网页登录 Cookie 已保存；请通过搜索、目录或正文验证权限' : '当前地址没有读取到 Cookie，未覆盖原有记录';
      this.sourceLoginMessageIsError = false;
    } catch (error) {
      const message: string = error instanceof Error ? error.message : String(error);
      this.sourceLoginMessage = `网页登录 Cookie 保存失败：${message}`;
      this.sourceLoginMessageIsError = true;
    }
  }

  /** 登录脚本可更新已保存的值，输入框中的草稿仍由用户决定何时保存。 */
  private applySourceLoginSession(session: SourceLoginSession): void {
    this.sourceLoginRows = session.rows;
    this.sourceLoginValues = session.values;
    if (this.sourceLoginVariable === this.sourceLoginSavedVariable) {
      this.sourceLoginVariable = session.variable;
    }
    this.sourceLoginSavedVariable = session.variable;
    this.sourceLoginStatus = session.statusLabel;
  }

  private async submitSourceLogin(): Promise<void> {
    const source: BookSource | null = this.sourceLoginSource;
    if (source === null || this.sourceLoginBusy) {
      return;
    }
    this.sourceLoginBusy = true;
    this.sourceLoginMessageIsError = false;
    try {
      const session: SourceLoginSession = await this.loginService.login(
        source, this.sourceLoginValues, this.sourceLoginRows);
      this.applySourceLoginSession(session);
      this.sourceLoginMessage = session.message;
      await this.refreshSourceAuthLabels();
    } catch (error) {
      const message: string = error instanceof Error ? error.message : String(error);
      this.sourceLoginMessage = `登录脚本执行失败：${message}`;
      this.sourceLoginMessageIsError = true;
    } finally {
      this.sourceLoginBusy = false;
    }
  }

  private async executeSourceLoginAction(action: string): Promise<void> {
    const source: BookSource | null = this.sourceLoginSource;
    if (source === null || this.sourceLoginBusy) {
      return;
    }
    this.sourceLoginBusy = true;
    try {
      const session: SourceLoginSession = await this.loginService.executeAction(
        source, action, this.sourceLoginValues, this.sourceLoginRows);
      this.applySourceLoginSession(session);
      if (session.webLoginUrl) {
        await this.openSourceVerification(source, { kind: 'browser',
          url: resolveBookSourceUrl(session.webLoginUrl, source.bookSourceUrl, true), title: '书源网页',
          html: null, preloadJs: '', awaitResult: false, refetchAfterSuccess: false });
        return;
      }
      this.sourceLoginMessage = session.message;
      this.sourceLoginMessageIsError = false;
      await this.refreshSourceAuthLabels();
    } catch (error) {
      const message: string = error instanceof Error ? error.message : String(error);
      this.sourceLoginMessage = `登录按钮执行失败：${message}`;
      this.sourceLoginMessageIsError = true;
    } finally {
      this.sourceLoginBusy = false;
    }
  }

  private updateSourceLoginValue(name: string, value: string): void {
    // ArkTS 的 Record 不支持对象展开，逐键复制后才能触发界面状态更新。
    const next: Record<string, string> = {};
    Object.keys(this.sourceLoginValues).forEach((key: string) => {
      next[key] = this.sourceLoginValues[key];
    });
    next[name] = value;
    this.sourceLoginValues = next;
  }

  private cycleSourceLoginValue(row: SourceLoginRow): void {
    const current: string = this.sourceLoginValues[row.name] || row.defaultValue;
    const index: number = row.chars.indexOf(current);
    const nextIndex: number = index < 0 ? 0 : (index + 1) % row.chars.length;
    this.updateSourceLoginValue(row.name, row.chars[nextIndex]);
  }

  private sourceLoginRowLabel(row: SourceLoginRow): string {
    const label: string = row.viewName.trim();
    return label.length >= 2 && label.startsWith("'") && label.endsWith("'") ?
      label.substring(1, label.length - 1) : label.length > 0 ? label : row.name;
  }

  private async saveCurrentSourceVariable(): Promise<void> {
    const source: BookSource | null = this.sourceLoginSource;
    if (source === null || this.sourceLoginBusy) {
      return;
    }
    this.sourceLoginBusy = true;
    try {
      const variable: string = this.sourceLoginVariable;
      await this.loginService.saveVariable(source, variable);
      this.sourceLoginSavedVariable = variable;
      this.sourceLoginStatus = await this.loginService.status(source);
      await this.refreshSourceAuthLabels();
      this.sourceLoginMessage = '';
      this.showOperationNotice('源变量已保存');
      this.sourceLoginMessageIsError = false;
    } catch (error) {
      const message: string = error instanceof Error ? error.message : String(error);
      this.sourceLoginMessage = `源变量保存失败：${message}`;
      this.sourceLoginMessageIsError = true;
    } finally {
      this.sourceLoginBusy = false;
    }
  }

  private confirmClearSourceLogin(): void {
    const source: BookSource | null = this.sourceLoginSource;
    if (source === null || this.sourceLoginBusy) {
      return;
    }
    this.getUIContext().showAlertDialog({
      title: '清除当前书源登录状态',
      message: '将清除登录信息、登录请求头和当前书源 Cookie，保留源变量及书架、缓存。',
      primaryButton: { value: '取消', action: () => {} },
      secondaryButton: {
        value: '清除',
        fontColor: '#FFC23B30',
        action: () => {
          this.clearCurrentSourceLogin();
        }
      }
    });
  }

  private async clearCurrentSourceLogin(): Promise<void> {
    const source: BookSource | null = this.sourceLoginSource;
    if (source === null || this.sourceAuthStore === null || this.sourceLoginBusy) {
      return;
    }
    this.sourceLoginBusy = true;
    try {
      if (this.sourceWebLoginUrl.length > 0) {
        const auth = await this.sourceAuthStore.load(source.bookSourceUrl);
        const pairs: string[] = auth.cookie.split(';');
        for (const pair of pairs) {
          const equals: number = pair.indexOf('=');
          if (equals > 0) {
            const key: string = pair.substring(0, equals).trim();
            webview.WebCookieManager.configCookieSync(this.sourceWebLoginUrl,
              `${key}=; Expires=Thu, 01 Jan 1970 00:00:00 GMT`);
          }
        }
        await webview.WebCookieManager.saveCookieAsync();
      }
      await this.loginService.clearLogin(source);
      const values: Record<string, string> = {};
      for (const row of this.sourceLoginRows) {
        if (row.type !== 'button') {
          values[row.name] = row.defaultValue || (row.chars.length > 0 ? row.chars[0] : '');
        }
      }
      this.sourceLoginValues = values;
      this.sourceLoginStatus = await this.loginService.status(source);
      await this.refreshSourceAuthLabels();
      this.sourceLoginMessage = '';
      this.showOperationNotice('当前书源登录状态已清除，源变量仍然保留');
      this.sourceLoginMessageIsError = false;
    } catch (error) {
      const message: string = error instanceof Error ? error.message : String(error);
      this.sourceLoginMessage = `清除登录状态失败：${message}`;
      this.sourceLoginMessageIsError = true;
    } finally {
      this.sourceLoginBusy = false;
    }
  }

  private getSearchSources(): BookSource[] {
    return this.cachedSearchSources;
  }

  private isSearchSourcePickerExpanded(): boolean {
    return this.searchSourcesExpanded ?? (this.cachedSearchSources.length > 0);
  }

  private getScopedSearchSources(): BookSource[] {
    if (this.searchLockedSource) return scopedSearchSources(this.getSearchSources(), false, [this.searchLockedSource]);
    return this.searchGlobalMode ? this.searchPickerScope :
      scopedSearchSources(this.getSearchSources(), false, this.searchSelectedSourceUrls);
  }

  /** 书源筛选防抖：连续输入只保留最后一次重算。 */
  private scheduleSourcePickerRefresh(search: boolean): void {
    if (this.sourcePickerTimer >= 0) clearTimeout(this.sourcePickerTimer);
    this.sourcePickerTimer = setTimeout(() => {
      this.sourcePickerTimer = -1;
      this.refreshSourcePickerRows(search);
      (search ? this.searchPickerScroller : this.explorePickerScroller).scrollEdge(Edge.Top);
    }, 180);
  }

  private sourcePickerFilter(search: boolean): SourcePickerFilter {
    return search ? this.searchPicker : this.explorePicker;
  }

  private explorePickerShowsAll(): boolean {
    return this.explorePicker.all && this.explorePicker.category === ALL_SOURCE_TYPES && this.explorePicker.group === null;
  }

  private sourcePickerGroupIndex(search: boolean): number {
    const group = this.sourcePickerFilter(search).group;
    return group === null ? 0 : group === '' ? 1 : Math.max(0, this.sourceGroups.indexOf(group) + 2);
  }

  private sourcePickerGroupValue(search: boolean): string {
    const group = this.sourcePickerFilter(search).group;
    return group === null ? '全部分组' : group === '' ? '未分组' : this.sourceGroupLabel(group);
  }

  private refreshSourcePickerRows(search: boolean): void {
    const sources = search ? this.cachedSearchSources : this.cachedExploreSources;
    const filter = this.sourcePickerFilter(search);
    const scope = sourcePickerScope(sources, filter, this.favoriteSourceUrls,
      search ? !filter.all : sourcePickerIsQuick(filter));
    const rows = sourcePickerMatches(sources, scope, filter, search ? this.searchSourceFilter : this.exploreSourceFilter);
    const gridRows: BookSource[][] = [];
    const limit = search ? rows.length : this.explorePickerBatchSize();
    const columns = search ? SEARCH_PICKER_COLUMNS : SOURCE_PICKER_COLUMNS;
    for (let index = 0; index < Math.min(limit, rows.length); index += columns) {
      gridRows.push(rows.slice(index, index + columns));
    }
    if (search) {
      this.searchPickerScope = scope;
      this.searchPickerRows = rows;
      this.searchPickerGridRows.replace(gridRows);
      this.searchPickerGridRowCount = gridRows.length;
    } else {
      this.explorePickerRows = rows;
      this.explorePickerGridRows.replace(gridRows);
      this.explorePickerGridRowCount = gridRows.length;
    }
  }

  private explorePickerBatchSize(): number {
    return SOURCE_PICKER_COLUMNS * (SOURCE_PICKER_MAX_ROWS + 2);
  }

  private loadNextExploreSourceBatch(last: number): void {
    const loaded = this.explorePickerGridRows.totalCount();
    const start = loaded * SOURCE_PICKER_COLUMNS;
    if (this.currentPage !== 'explore' || !this.exploreSourcesExpanded ||
      last < loaded - 2 || start >= this.explorePickerRows.length) return;
    const end = Math.min(start + this.explorePickerBatchSize(), this.explorePickerRows.length);
    const rows: BookSource[][] = [];
    for (let index = start; index < end; index += SOURCE_PICKER_COLUMNS) {
      rows.push(this.explorePickerRows.slice(index, index + SOURCE_PICKER_COLUMNS));
    }
    this.explorePickerGridRows.append(rows);
    this.explorePickerGridRowCount = this.explorePickerGridRows.totalCount();
  }

  private async setSourceFavorites(urls: string[], favorite?: boolean): Promise<void> {
    const store = this.sourcePickerStore;
    if (store === null || !this.sourceReady || !this.sourceFavoritesReady || this.sourceFavoritesSaving ||
      this.sourceSaving || this.sourceImporting || this.sourceChecking) return;
    const installed = new Set<string>(this.importedSources.map((source: BookSource) => source.bookSourceUrl));
    const next = new Set<string>(this.favoriteSourceUrls.filter((url: string) => installed.has(url)));
    let added = 0;
    let removed = 0;
    for (const url of new Set<string>(urls)) {
      if (!installed.has(url)) continue;
      const wasFavorite = next.has(url);
      const shouldFavorite = favorite ?? !wasFavorite;
      if (shouldFavorite === wasFavorite) continue;
      if (shouldFavorite) {
        next.add(url);
        added++;
      } else {
        next.delete(url);
        removed++;
      }
    }
    if (added + removed === 0) return;
    this.sourceFavoritesSaving = true;
    try {
      const saved = Array.from(next);
      await store.saveFavorites(saved);
      this.favoriteSourceUrls = saved;
      if (this.sourceStatusFilter === 6) this.updateSourceManagerFilters();
      this.refreshSourcePickerRows(true);
      this.refreshSourcePickerRows(false);
      this.refreshSearchScope();
      this.sourceMessage = '';
      this.showOperationNotice(added > 0 && removed > 0 ? `已收藏 ${added} 个，取消收藏 ${removed} 个` :
        added > 0 ? `已收藏 ${added} 个书源` : `已取消收藏 ${removed} 个书源`);
      this.sourceMessageIsError = false;
    } catch (_) {
      this.sourceMessage = '保存书源收藏失败，请重试';
      this.sourceMessageIsError = true;
    } finally {
      this.sourceFavoritesSaving = false;
    }
  }

  private canChangeSourceFavorites(): boolean {
    return this.sourceReady && this.sourceFavoritesReady && !this.sourceFavoritesSaving &&
      !this.sourceSaving && !this.sourceImporting && !this.sourceChecking;
  }

  private changeSourcePicker(search: boolean, filter: SourcePickerFilter): void {
    if (search && this.searching) return;
    if (search) this.searchPicker = filter;
    else this.explorePicker = filter;
    this.refreshSourcePickerRows(search);
    (search ? this.searchPickerScroller : this.explorePickerScroller).scrollEdge(Edge.Top);
    if (search) this.useGlobalSearch();
    this.sourcePickerStore?.save(search ? 'search' : 'explore', filter).catch(() => {
      hilog.warn(LOG_DOMAIN, LOG_TAG, 'Could not save source picker settings.');
    });
  }

  private isSearchSourceSelected(source: BookSource): boolean {
    return !this.searchGlobalMode && this.searchSelectedSourceUrls.includes(source.bookSourceUrl);
  }

  private useGlobalSearch(): void {
    if (this.searching) return;
    this.searchGlobalMode = true;
    this.searchSelectedSourceUrls = [];
    this.refreshSearchScope();
    this.scheduleOnlineBookSearch();
  }

  private toggleSearchSource(source: BookSource): void {
    if (this.searching || !this.getSearchSources().some(item => item.bookSourceUrl === source.bookSourceUrl)) return;
    const selected: boolean = this.isSearchSourceSelected(source);
    this.searchSelectedSourceUrls = selected ?
      this.searchSelectedSourceUrls.filter((url: string) => url !== source.bookSourceUrl) :
      [...this.searchSelectedSourceUrls, source.bookSourceUrl];
    this.searchGlobalMode = this.searchSelectedSourceUrls.length === 0;
    this.refreshSearchScope();
    this.scheduleOnlineBookSearch();
  }

  private getSearchLoginSource(): BookSource | null {
    if (this.searchFailedSourceUrl.length > 0) return this.findImportedSource(this.searchFailedSourceUrl, true);
    const scope: BookSource[] = this.getScopedSearchSources();
    return !this.searchGlobalMode && scope.length === 1 ? scope[0] : null;
  }

  private refreshSearchScope(): void {
    if (this.searching || this.searchResultKeyword.length > 0) return;
    this.statusIsError = false;
    if (this.searchLockedSource) {
      this.status = this.getScopedSearchSources().length > 0 ? '' : '该书源当前不可搜索';
    } else if (this.getSearchSources().length === 0) {
      this.status = '请先导入可用书源';
    } else if (this.getScopedSearchSources().length === 0) {
      this.status = !this.searchPicker.all && this.searchGlobalMode ?
        '暂无可搜索的收藏书源，可切换「全部书源」' : '请选择至少一个书源或切换筛选范围';
    } else {
      this.status = '可以开始搜索';
    }
  }

  /** 书源管理更新范围和可用分页，但保留已显示的搜索结果。 */
  private syncSearchSources(): void {
    const sources = availableSearchSources(this.importedSources);
    if (sources.length === 0 && this.cachedSearchSources.length > 0) this.searchSourcesExpanded = null;
    this.cachedSearchSources = sources;
    this.cachedExploreSources = this.importedSources.filter((source: BookSource) => this.isExploreSourceAvailable(source));
    this.refreshSourcePickerRows(true);
    this.refreshSourcePickerRows(false);
    const available: Set<string> = new Set<string>(sources.map((source: BookSource) => source.bookSourceUrl));
    const selected: string[] = this.searchSelectedSourceUrls.filter((url: string) => available.has(url));
    if (selected.length !== this.searchSelectedSourceUrls.length) {
      this.searchSelectedSourceUrls = selected;
      this.searchGlobalMode = selected.length === 0;
    }
    for (const url of this.searchCursors.keys()) {
      if (!available.has(url)) {
        this.searchCursors.delete(url);
        this.searchBookCursors.delete(url);
        this.searchPagesWithNewBooks.delete(url);
      }
    }
    if (!available.has(this.searchFailedSourceUrl)) this.searchFailedSourceUrl = '';
    this.searchHasMore = this.searchResultKeyword.length > 0 && this.searchCursors.size > 0;
    this.refreshSearchScope();
  }

  private findSourceByOrigin(origin: string): BookSource | null {
    return this.findImportedSource(origin);
  }

  private findShelfBook(book: Book): Book | null {
    for (const saved of this.shelfBooks) {
      if (isSameBook(saved, book)) {
        return saved;
      }
    }
    return null;
  }

  private isBookOnShelf(book: Book): boolean {
    return this.findShelfBook(book) !== null;
  }

  /** 先写 Preferences 并等待 flush，成功后再更新界面，失败不会伪装保存成功。 */
  /** 书架下拉刷新：逐本刷新可更新的在线书，取消后不写回书架。 */
  private async refreshShelfCatalogsFromPull(selectedKeys?: string[]): Promise<void> {
    if (this.shelfRefreshProgress.length > 0) return;
    this.clearShelfRefreshNotice();
    if (!this.shelfReady || this.shelfSaving) {
      this.shelfRefreshing = false;
      return;
    }
    if (!this.jsReady) {
      this.shelfRefreshing = false;
      this.showShelfRefreshNotice('在线书源尚未就绪，无法更新书籍信息');
      return;
    }
    const books: Book[] = [];
    const selected = selectedKeys === undefined ? null : new Set<string>(selectedKeys);
    for (const book of this.shelfBooks) {
      if (selected !== null && !selected.has(shelfBookKey(book))) continue;
      if (!book.canUpdate) continue;
      if (this.isLocalBook(book) || WebBookStore.isWebBook(book) || LocalEpubService.isEpubBook(book)) continue;
      const source = this.findImportedSource(book.origin);
      if (source === null || !source.enabled) continue;
      books.push(book);
    }
    if (books.length === 0) {
      this.shelfRefreshing = false;
      this.showShelfRefreshNotice(selected === null ? '没有可更新的在线书籍' : '选中的书籍没有可更新的在线书籍');
      return;
    }
    const run = ++this.shelfRefreshRun;
    const isCurrent = (): boolean => run === this.shelfRefreshRun;
    const refreshed: Book[] = [];
    const refreshedChapters: BookChapter[][] = [];
    let finished = 0;
    this.shelfRefreshing = true;
    this.shelfMessage = '';
    this.shelfMessageIsError = false;
    this.shelfRefreshProgress = `0 / ${books.length}`;
    try {
      const summary: ShelfCatalogRefreshSummary = await refreshShelfCatalogs(books,
        async (draft: Book): Promise<BookChapter[] | null> => {
          const source = this.findImportedSource(draft.origin, true);
          if (source === null) return null;
          if (source.ruleBookInfo !== undefined) {
            try {
              await this.infoService.refreshBookInfo(source, draft, undefined, true);
            } catch (_) {
              // 详情暂时不可用时，继续使用已有目录地址刷新章节。
            }
          }
          if (!isCurrent()) return null;
          const chapters = await this.tocService.getChapterList(source, draft, draft.tocUrl,
            draft.infoHtml !== undefined, true);
          if (isCurrent()) {
            finished += 1;
            this.shelfRefreshProgress = `${finished} / ${books.length}`;
          }
          return chapters;
        },
        async (original: Book, draft: Book, chapters: BookChapter[]): Promise<boolean> => {
          if (!isCurrent() || this.findShelfBook(original) === null) return false;
          refreshed.push(draft);
          refreshedChapters.push(chapters);
          return true;
        }, isCurrent);
      if (summary.cancelled || !isCurrent()) return;
      await this.readerProgressWrite;
      if (this.shelfSaving) await this.shelfWrite;
      if (!isCurrent()) return;
      if (summary.updated === 0) {
        this.showShelfRefreshNotice(summary.failed > 0 ?
          `更新失败 ${summary.failed} 本：${summary.firstError}` : '书籍信息已是最新');
        await this.loadRecentReading();
        return;
      }
      const working = this.shelfBooks.map((book: Book): Book => {
        const index = refreshed.findIndex((draft: Book): boolean => isSameBook(draft, book));
        return index < 0 ? book : mergeShelfCatalog(book, refreshed[index], refreshedChapters[index]);
      });
      const suffix = summary.failed > 0 ? `，${summary.failed} 本失败` : '';
      if (await this.saveShelfBooks(working, '')) {
        if (!isCurrent()) return;
        for (let index = 0; index < refreshed.length; index++) {
          const saved = this.findShelfBook(refreshed[index]);
          if (saved === null) continue;
          try { this.getChapterCacheService().saveToc(copyBook(saved), refreshedChapters[index]); } catch (_) {}
        }
        await this.loadRecentReading();
        if (isCurrent()) this.showShelfRefreshNotice(`已更新 ${summary.updated} 本书${suffix}`);
      } else if (isCurrent()) {
        this.showShelfRefreshNotice(this.shelfMessage || '书籍信息保存失败');
        this.shelfMessage = '';
        this.shelfMessageIsError = false;
      }
    } catch (error) {
      const message: string = error instanceof Error ? error.message : String(error);
      if (isCurrent()) this.showShelfRefreshNotice(`更新书籍信息失败：${message}`);
    } finally {
      if (run === this.shelfRefreshRun) {
        this.shelfRefreshing = false;
        this.shelfRefreshProgress = '';
      }
    }
  }

  private cancelShelfCatalogRefresh(): void {
    if (this.shelfSaving || !this.shelfRefreshing) return;
    this.shelfRefreshRun += 1;
    this.shelfRefreshing = false;
    this.shelfRefreshProgress = '';
    this.showShelfRefreshNotice('已取消更新书籍信息');
  }

  private showShelfRefreshNotice(message: string): void {
    this.clearShelfRefreshNotice();
    if (this.currentPage !== 'shelf') return;
    this.shelfRefreshNotice = message;
    this.shelfRefreshNoticeTimer = setTimeout(() => {
      this.shelfRefreshNoticeTimer = -1;
      this.shelfRefreshNotice = '';
    }, 2800);
  }

  private clearShelfRefreshNotice(): void {
    if (this.shelfRefreshNoticeTimer !== -1) clearTimeout(this.shelfRefreshNoticeTimer);
    this.shelfRefreshNoticeTimer = -1;
    this.shelfRefreshNotice = '';
  }

  private async saveShelfBooks(nextBooks: Book[], successMessage: string, revealImport: boolean = false): Promise<boolean> {
    if (!this.shelfReady || this.shelfStore === null || this.shelfSaving) {
      return false;
    }
    this.shelfSaving = true;
    this.shelfMessageIsError = false;
    try {
      const write = this.shelfStore.saveBooks(nextBooks, true);
      this.shelfWrite = write.then(() => {}, () => {});
      nextBooks = await write;
      const addedKeys: string[] = nextBooks.filter((book: Book): boolean =>
        this.findShelfBook(book) === null).map((book: Book): string => shelfBookKey(book));
      const previousBooks = this.shelfBooks;
      this.shelfBooks = [...nextBooks];
      if (revealImport) this.showImportedShelfBooks();
      else if (addedKeys.length > 0) this.shelfListRevision++;
      for (const book of previousBooks) {
        if (!this.isOnShelf(book)) await this.recentStore().setShelved(book, false).catch(() => {});
      }
      for (const book of nextBooks) {
        if (addedKeys.includes(shelfBookKey(book))) await this.recentStore().setShelved(book, true).catch(() => {});
      }
      if (addedKeys.length > 0 || previousBooks.length !== nextBooks.length) await this.loadRecentReading();
      this.shelfMessage = '';
      if (this.shelfLayoutReady && (addedKeys.length > 0 || previousBooks.length !== nextBooks.length)) {
        let layout: ShelfLayoutData = cloneShelfLayout(this.shelfLayout);
        const now: number = Date.now();
        for (const book of nextBooks) {
          if (addedKeys.includes(shelfBookKey(book))) layout = markShelfBookAdded(layout, book, now);
        }
        layout = removeShelfBooksFromLayout(layout, this.shelfLayoutKeysOutside(nextBooks));
        await this.persistShelfLayout(layout);
      }
      this.showOperationNotice(successMessage);
      return true;
    } catch (error) {
      const message: string = error instanceof Error ? error.message : JSON.stringify(error);
      this.shelfMessage = `书架保存失败：${message}`;
      this.shelfMessageIsError = true;
      return false;
    } finally {
      this.shelfSaving = false;
    }
  }

  private openInternalBrowser(address: string, returnPage: string = 'shelf'): void {
    const validated = parseWebBookUrl(address);
    if (!validated) return;
    this.webBookBrowserPage = null;
    this.webBookBrowserAddress = '';
    this.webBookPreview = false;
    this.browserSection = 'main';
    this.browserToolsPanel = '';
    this.browserReturnPage = returnPage;
    this.currentPage = 'browser';
    this.browserSession.open(validated);
  }

  private openBrowserTools(): void {
    if (this.currentPage !== 'browser') this.selectMainPage('browser');
    this.browserSection = 'main';
    if (!this.browserToolsPanel) this.browserToolsPanel = 'browser';
  }

  private openBrowserSectionFromSettings(section: string): void {
    this.browserReturnPage = 'settings';
    this.browserToolsPanel = '';
    this.browserSection = section;
    this.currentPage = 'browser';
  }

  private closeBrowserSection(): void {
    this.browserSection = 'main';
    if (this.browserReturnPage === 'settings') this.returnFromBrowser();
  }

  private returnFromBrowser(): void {
    const destination = this.browserReturnPage;
    this.browserReturnPage = 'shelf';
    this.currentPage = destination;
  }

  private previewBookFromBrowser(address: string, page: WebBookPage): void {
    if (this.currentPage !== 'browser' || !parseWebBookUrl(address)) return;
    this.webBookBrowserAddress = address;
    this.webBookBrowserPage = page;
    this.webBookPreview = true;
    this.currentPage = 'webBook';
  }

  private getWebBookStore(): WebBookStore {
    if (this.webBookStore === null) {
      const context: common.UIAbilityContext = this.getUIContext().getHostContext() as common.UIAbilityContext;
      this.webBookStore = new WebBookStore(context);
    }
    return this.webBookStore;
  }

  private async saveWebBook(address: string, title: string, author: string,
    chapters: WebBookChapter[]): Promise<void> {
    if (!this.shelfReady || this.shelfSaving || this.savingWebBook || this.downloading) {
      throw new Error('本机书架暂不可用，请稍后重试');
    }
    const returnPage = this.webBookBrowserPage === null ? 'shelf' : 'browser';
    this.savingWebBook = true;
    try {
      let book: Book | undefined = this.shelfBooks.find((entry: Book): boolean =>
        WebBookStore.isWebBook(entry) && entry.bookUrl === address);
      if (book === undefined) {
        const store: WebBookStore = this.getWebBookStore();
        book = await store.create(address, title, author, chapters);
        if (!await this.saveShelfBooks([book, ...this.shelfBooks], `已保存：${book.name}`)) {
          await store.discard(book.tocUrl);
          throw new Error('保存书架失败，请稍后重试');
        }
      }
      this.webBookBrowserPage = null;
      this.webBookBrowserAddress = '';
      this.webBookPreview = false;
      await this.openSavedBook(book, 'reader', returnPage);
    } finally {
      this.savingWebBook = false;
    }
  }

  private getLocalBookService(): LocalBookService {
    if (this.localBookService === null) {
      const context: common.UIAbilityContext = this.getUIContext().getHostContext() as common.UIAbilityContext;
      this.localBookService = new LocalBookService(context);
    }
    return this.localBookService;
  }

  private getLocalEpubService(): LocalEpubService {
    if (this.localEpubService === null) {
      const context: common.UIAbilityContext = this.getUIContext().getHostContext() as common.UIAbilityContext;
      this.localEpubService = new LocalEpubService(context);
    }
    return this.localEpubService;
  }

  private getChapterCacheService(): ChapterCacheService {
    if (this.chapterCacheService === null) {
      const context: common.UIAbilityContext = this.getUIContext().getHostContext() as common.UIAbilityContext;
      this.chapterCacheService = new ChapterCacheService(context);
    }
    return this.chapterCacheService;
  }

  /** 目录显示前重新校验实际缓存，避免仅凭旧数量或临时文件误报已下载。 */
  private refreshCachedChapterIndexes(): void {
    const book: Book | null = this.detailBook;
    if (book === null || this.isLocalBook(book) || this.chapters.length === 0) {
      this.cachedChapterIndexes = [];
      this.manualCachedChapterIndexes = [];
      return;
    }
    try {
      const cache = this.getChapterCacheService();
      const indexes = cache.getChapterCacheIndexes(book, this.chapters);
      this.cachedChapterIndexes = indexes.cached;
      this.manualCachedChapterIndexes = indexes.manual;
    } catch (error) {
      // 状态校验失败不能打断目录或把下载按钮永久锁死，保守地按不可离线显示。
      this.cachedChapterIndexes = [];
      this.manualCachedChapterIndexes = [];
      const message: string = error instanceof Error ? error.message : String(error);
      this.downloadMessage = `缓存状态校验失败：${message}`;
      this.downloadMessageIsError = true;
    }
  }

  /** 单章原子写入成功后立即更新目录徽标，无需等整批下载结束。 */
  private markChapterCached(chapterIndex: number): void {
    if (!this.cachedChapterIndexes.includes(chapterIndex)) {
      this.cachedChapterIndexes = [...this.cachedChapterIndexes, chapterIndex];
    }
  }

  private getReaderConfigStore(): ReaderConfigStore {
    if (this.readerConfigStore === null) {
      const context: common.UIAbilityContext = this.getUIContext().getHostContext() as common.UIAbilityContext;
      this.readerConfigStore = new ReaderConfigStore(context);
    }
    return this.readerConfigStore;
  }

  private readerAssets(): ReaderAssetStore {
    return new ReaderAssetStore(this.getUIContext().getHostContext() as common.UIAbilityContext);
  }

  private async loadReaderAssets(): Promise<void> {
    const assets: ReaderAssetStore = this.readerAssets();
    let missing: string[] = [];
    if (this.readerConfig.fontAsset.length > 0) {
      try {
        this.readerFontAlias = await assets.loadFont(this.readerConfig.fontAsset);
      } catch (_) {
        missing.push('自定义字体');
      }
    }
    if (this.readerConfig.backgroundAsset.length > 0) {
      try {
        this.readerBackgroundUri = await assets.loadBackground(this.readerConfig.backgroundAsset);
      } catch (_) {
        missing.push('背景图片');
      }
    }
    const imported = this.readerConfig.importedTheme;
    if (imported !== null) {
      this.importedDayUri = await this.loadThemeWallpaper(assets, imported.day, missing);
      this.importedNightUri = imported.night.image === imported.day.image ? this.importedDayUri :
        await this.loadThemeWallpaper(assets, imported.night, missing);
    }
    if (missing.length > 0) {
      this.readerConfigMessage = `${missing.join('、')}无法加载，已使用主题默认样式`;
      this.readerConfigMessageIsError = true;
    }
  }

  private async loadThemeWallpaper(assets: ReaderAssetStore, colors: ImportedReaderColors,
    missing: string[]): Promise<string> {
    if (colors.image.length === 0) return '';
    try {
      return await assets.loadBackground(colors.image);
    } catch (_) {
      if (!missing.includes('导入主题背景')) missing.push('导入主题背景');
      return '';
    }
  }

  private async importReaderTheme(): Promise<void> {
    if (!this.readerConfigReady || this.readerConfigSaving || this.readerAssetBusy) return;
    this.readerAssetBusy = true;
    const assets = this.readerAssets();
    const context = this.getUIContext().getHostContext() as common.UIAbilityContext;
    const importer = new ReaderThemeImportService(context, assets);
    const previous: ReaderConfig = copyReaderConfig(this.readerConfig);
    const previousAlias: string = this.readerFontAlias;
    try {
      const result: ReaderThemeImport | null = await importer.selectTheme(previous);
      if (result === null) return;
      if (JSON.stringify(previous) !== JSON.stringify(this.readerConfig)) {
        await importer.removeImportedAssets(result);
        throw new Error('阅读设置已更改，请重新导入');
      }
      if (result.fontAlias.length > 0) this.readerFontAlias = result.fontAlias;
      if (await this.updateReaderConfig(result.config)) {
        this.importedDayUri = result.dayUri;
        this.importedNightUri = result.nightUri;
        if (result.fontAsset.length > 0) await assets.removeAsset(previous.fontAsset, true);
        await importer.removeThemeBackgrounds(previous.importedTheme);
        this.showOperationNotice('阅读主题已导入');
      } else {
        this.readerFontAlias = previousAlias;
        await importer.removeImportedAssets(result);
      }
    } catch (error) {
      const message: string = error instanceof Error ? error.message : String(error);
      this.readerConfigMessage = `阅读主题导入失败：${message}`;
      this.readerConfigMessageIsError = true;
    } finally {
      this.readerAssetBusy = false;
    }
  }

  private async changeReaderAsset(font: boolean, remove: boolean): Promise<void> {
    if (!this.readerConfigReady || this.readerConfigSaving || this.readerAssetBusy) return;
    this.readerAssetBusy = true;
    const assets: ReaderAssetStore = this.readerAssets();
    let name: string = '';
    const previousAlias: string = this.readerFontAlias;
    const previousUri: string = this.readerBackgroundUri;
    const themeIndex: number = this.activeThemeIndex();
    try {
      if (!remove) {
        name = await assets.selectAsset(font);
        if (name.length === 0) return;
      }
      const display: string = remove ? '' : (font ? await assets.loadFont(name) : await assets.loadBackground(name));
      const next: ReaderConfig = copyReaderConfig(this.readerConfig);
      const theme = next.importedTheme;
      const importedBackground: boolean = !font && theme !== null && (themeIndex === 4 || themeIndex === 5);
      const previous: string = font ? next.fontAsset : this.selectedBackgroundAsset(themeIndex);
      if (font) {
        next.fontAsset = name;
        this.readerFontAlias = display;
      } else if (theme !== null && importedBackground) {
        if (themeIndex === 4) theme.day.image = name;
        else theme.night.image = name;
      } else {
        next.backgroundAsset = name;
        this.readerBackgroundUri = display;
      }
      if (await this.updateReaderConfig(next)) {
        if (importedBackground) {
          if (themeIndex === 4) this.importedDayUri = display;
          else this.importedNightUri = display;
        }
        if (font || theme === null || (theme.day.image !== previous && theme.night.image !== previous)) {
          await assets.removeAsset(previous, font);
        }
      } else {
        this.readerFontAlias = previousAlias;
        this.readerBackgroundUri = previousUri;
        await assets.removeAsset(name, font);
      }
    } catch (error) {
      await assets.removeAsset(name, font);
      const message: string = error instanceof Error ? error.message : String(error);
      this.readerConfigMessage = `阅读资源导入失败：${message}`;
      this.readerConfigMessageIsError = true;
    } finally {
      this.readerAssetBusy = false;
    }
  }

  private resolvedReaderFont(): string {
    return this.readerFontAlias || this.readerConfig.fontFamily;
  }

  /** 配置损坏时只使用本次会话默认值，禁止自动写入覆盖原配置。 */
  private async loadReaderConfig(): Promise<void> {
    try {
      this.readerConfig = await this.getReaderConfigStore().loadConfig();
      this.syncReaderWindow();
      this.readerConfigMessage = '';
      this.readerConfigMessageIsError = false;
      await this.loadReaderAssets();
      this.readerConfigReady = true;
    } catch (error) {
      const message: string = error instanceof Error ? error.message : String(error);
      this.readerConfig = defaultReaderConfig();
      this.readerConfigReady = false;
      this.readerConfigMessage = `${message}；当前使用临时默认排版，未覆盖原设置`;
      this.readerConfigMessageIsError = true;
    }
  }

  /** 先即时更新排版；持久化失败则回滚，避免界面伪装成已保存。 */
  private async updateReaderConfig(next: ReaderConfig): Promise<boolean> {
    if (!this.readerConfigReady || this.readerConfigSaving) {
      return false;
    }
    const previous: ReaderConfig = copyReaderConfig(this.readerConfig);
    const typographyChanged: boolean = previous.fontSize !== next.fontSize || previous.lineSpacing !== next.lineSpacing ||
      previous.paragraphSpacing !== next.paragraphSpacing || previous.fontFamily !== next.fontFamily ||
      previous.fontAsset !== next.fontAsset ||
      previous.textBold !== next.textBold || previous.letterSpacing !== next.letterSpacing ||
      previous.justifyText !== next.justifyText || previous.showChapterTitle !== next.showChapterTitle ||
      previous.chapterTitleSize !== next.chapterTitleSize ||
      previous.chapterTitleFont !== next.chapterTitleFont || previous.chapterTitleGapLines !== next.chapterTitleGapLines ||
      previous.contentPaddingTop !== next.contentPaddingTop || previous.contentPaddingBottom !== next.contentPaddingBottom ||
      previous.contentPaddingLeft !== next.contentPaddingLeft || previous.contentPaddingRight !== next.contentPaddingRight ||
      previous.headerTips.join(',') !== next.headerTips.join(',') || previous.footerTips.join(',') !== next.footerTips.join(',') ||
      previous.showHeaderLine !== next.showHeaderLine || previous.showFooterLine !== next.showFooterLine ||
      previous.headerFontSize !== next.headerFontSize || previous.headerSubtitleSize !== next.headerSubtitleSize ||
      previous.footerFontSize !== next.footerFontSize || previous.headerOffset !== next.headerOffset ||
      previous.footerOffset !== next.footerOffset || previous.headerBodyGap !== next.headerBodyGap ||
      previous.footerBodyGap !== next.footerBodyGap || previous.headerFontFamily !== next.headerFontFamily ||
      previous.footerFontFamily !== next.footerFontFamily || previous.headerAlignment !== next.headerAlignment;
    const requestId: number = this.contentRequestId;
    const fraction: number = this.currentReadingFraction();
    const textOffset: number = this.readerPagedAnchor;
    this.readerConfig = copyReaderConfig(next);
    this.readerConfigSaving = true;
    try {
      await this.getReaderConfigStore().saveConfig(next);
      this.syncReaderWindow();
      if (typographyChanged && this.currentPage === 'reader' && requestId === this.contentRequestId &&
        this.chapterMedia === null && !this.contentLoading && previous.pageMode === next.pageMode) {
        if (next.pageMode === 1) {
          this.restorePagedReaderPosition(this.readerPageIndex, requestId, -1, textOffset);
        } else {
          this.restoreReaderPosition(0, requestId, fraction);
        }
      }
      this.readerConfigMessage = '';
      this.readerConfigMessageIsError = false;
      return true;
    } catch (error) {
      this.readerConfig = previous;
      this.syncReaderWindow();
      const message: string = error instanceof Error ? error.message : String(error);
      this.readerConfigMessage = `阅读设置保存失败，已恢复原设置：${message}`;
      this.readerConfigMessageIsError = true;
      return false;
    } finally {
      this.readerConfigSaving = false;
      this.queueReaderPageBuffer();
    }
  }

  private appearanceContext(): common.UIAbilityContext {
    return this.getUIContext().getHostContext() as common.UIAbilityContext;
  }

  private async loadAppWallpaper(): Promise<void> {
    try {
      this.appWallpaper = await new AppWallpaperStore(this.appearanceContext()).load();
    } catch (_) {
      this.appWallpaper = emptyAppWallpaper();
    } finally {
      this.appWallpaperReady = true;
    }
  }

  private async loadAppAppearance(): Promise<void> {
    try {
      const context = this.appearanceContext();
      this.appAppearance = await new AppAppearanceStore(context).load();
      applyNativeAppearance(context, this.appAppearance.mode);
      AppStorage.setOrCreate(IMMERSIVE_LEVEL_KEY, this.immersiveLevel());
      AppStorage.setOrCreate(APP_MOTION_DAMPING_KEY, this.appMotionDamping());
      this.appAppearanceReady = true;
    } catch (error) {
      this.appAppearanceError = `应用外观读取失败：${error instanceof Error ? error.message : String(error)}`;
    }
  }

  private async updateAppAppearance(mode: number, dark: boolean, colors: ThemeColors | null,
    immersive: number = this.immersiveLevel(), iconBlur: number = this.appIconBlur(),
    navBlur: number = this.appNavBlur(), motionDamping: number = this.appMotionDamping(),
    classicDark: boolean = this.appAppearance.classicDark === true,
    savedThemes: SavedTheme[] = this.appAppearance.savedThemes ?? []): Promise<void> {
    const previous = this.appAppearance;
    const next: AppAppearance = { mode: mode, light: dark ? previous.light : colors, dark: dark ? colors : previous.dark,
      immersiveLevel: normalizeImmersiveLevel(immersive), iconBlur: normalizeAppIconBlur(iconBlur),
      navBlur: normalizeAppNavBlur(navBlur), navBlurConfigured: previous.navBlurConfigured,
      motionDamping: normalizeAppMotionDamping(motionDamping),
      showSelectedNavLabel: previous.showSelectedNavLabel,
      classicDark: classicDark, savedThemes: savedThemes };
    await this.saveAppAppearance(next);
  }

  private async saveAppAppearance(next: AppAppearance): Promise<void> {
    if (!this.appAppearanceReady || this.appAppearanceSaving) return;
    const previous = this.appAppearance;
    const context = this.appearanceContext();
    this.appAppearanceSaving = true;
    try {
      if (next.mode !== previous.mode) applyNativeAppearance(context, next.mode);
      await new AppAppearanceStore(context).save(next);
      this.appAppearance = next;
      AppStorage.setOrCreate(IMMERSIVE_LEVEL_KEY, this.immersiveLevel());
      AppStorage.setOrCreate(APP_MOTION_DAMPING_KEY, this.appMotionDamping());
      this.appAppearanceError = '';
    } catch (error) {
      if (next.mode !== previous.mode) {
        try { applyNativeAppearance(context, previous.mode); } catch (_) { /* Preserve the saved mode. */ }
      }
      this.appAppearanceError = `应用外观保存失败：${error instanceof Error ? error.message : String(error)}`;
    } finally {
      this.appAppearanceSaving = false;
    }
  }

  private buttonGlass(): AppActionGlass {
    return this.actionGlass();
  }

  private selectedGlass(selected: boolean, compact: boolean = false): AppActionGlass {
    return this.actionGlass(selected, false, compact ? 16 : 22);
  }

  private appIconBlur(): number {
    return normalizeAppIconBlur(this.appAppearance.iconBlur);
  }

  private appNavBlur(): number {
    return normalizeAppNavBlur(this.appAppearance.navBlur);
  }

  private appNavigationGlass<T extends CommonMethod<T>>(color: string): AppNavigationGlass<T> {
    return new AppNavigationGlass<T>(this.appNavBlur(), color, this.useDarkAppearance());
  }

  private useNativeNavigationGlass(): boolean {
    const level = this.appNavBlur();
    return (level === APP_CLEAR_GLASS || level === APP_LIQUID_GLASS) && supportsAppClearGlass();
  }

  private appControlGlass<T extends CommonMethod<T>>(fill: string, radius: number = 24,
    dense: boolean = false, visible: boolean = true, pressFeedback: boolean = true, backdropBlur: boolean = true): AppControlGlass<T> {
    return new AppControlGlass<T>(this.appNavBlur(), fill, radius, dense, visible, this.reduceAppMotion(), pressFeedback,
      backdropBlur, pressFeedback && !this.useDarkAppearance());
  }

  private actionGlass(primary: boolean = false, danger: boolean = false, radius: number = 22): AppActionGlass {
    const colors = this.currentPage === 'reader' ? this.readerControlPalette() ?? this.activeAppColors() : this.activeAppColors();
    const dark = this.useDarkAppearance();
    const surface = dark ? colors.background : colors.panel;
    return new AppActionGlass(this.appNavBlur(), primary ? colors.accent : surface,
      radius, this.reduceAppMotion(), primary, danger ? (dark ? '#FFFFA39E' : '#FF972C2A') : colors.text, !dark);
  }

  private optionGlass(highlightValue: boolean = false): AppOptionGlass {
    const colors = this.activeAppColors();
    return new AppOptionGlass(this.appNavBlur(), colors.panel, colors.accent, this.reduceAppMotion(), highlightValue);
  }

  private shelfFilterForeground(selected: boolean): string {
    return colorOn(this.shelfFilterSurface(selected));
  }

  private shelfFilterSurface(selected: boolean): string {
    const colors = this.activeAppColors();
    return selected ? colors.accent : colors.panel;
  }

  private immersiveLevel(): number {
    return normalizeImmersiveLevel(this.appAppearance.immersiveLevel);
  }

  private useDarkAppearance(): boolean {
    return appearanceIsDark(this.appAppearance.mode, this.systemDark);
  }

  private activeAppColors(): ThemeColors {
    return appColors(this.appAppearance, this.useDarkAppearance());
  }

  private appAccentForeground(): string {
    return accentForeground(this.activeAppColors().accent);
  }

  private appTitleColor(): string {
    const colors = this.activeAppColors();
    return colors.title ?? colors.text;
  }

  private appIconColor(): string {
    const colors = this.activeAppColors();
    return colors.icon ?? colors.text;
  }

  private readerMenuPalette(): ReaderPalette {
    const palette = this.activeReaderPalette();
    if (palette.id !== READER_NIGHT_THEME_ID) return palette;
    return { id: palette.id, name: palette.name, background: palette.background, panel: palette.panel, text: NIGHT_APP_COLORS.text,
      secondary: NIGHT_APP_COLORS.secondary, accent: palette.accent,
      title: palette.title ?? NIGHT_APP_COLORS.title, icon: palette.icon ?? NIGHT_APP_COLORS.icon };
  }

  private readerControlPalette(): ThemeColors | null {
    return this.activeThemeIndex() === READER_NIGHT_THEME_ID ? this.readerMenuPalette() : null;
  }

  private setReaderTheme(themeIndex: number): void {
    if (this.readerAssetBusy) return;
    const next: ReaderConfig = copyReaderConfig(this.readerConfig);
    if (themeIndex === 3 || themeIndex === 5 || themeIndex === READER_NIGHT_THEME_ID) {
      next.darkThemeIndex = themeIndex;
      next.darkColors = null;
    } else {
      next.lightThemeIndex = themeIndex;
      next.lightColors = null;
    }
    this.updateReaderConfig(next);
  }

  private setReaderColors(dark: boolean, colors: ThemeColors | null): void {
    if (this.readerAssetBusy) return;
    const next = copyReaderConfig(this.readerConfig);
    if (dark) next.darkColors = colors;
    else next.lightColors = colors;
    this.updateReaderConfig(next);
  }

  /** 用章节内相对位置在滚动和分页之间切换，避免把滚动 vp 误当页码。 */
  private currentReadingFraction(): number {
    if (this.readerConfig.pageMode === 1) {
      return this.readerPageTotal > 1 ? this.readerPageIndex / (this.readerPageTotal - 1) :
        this.readerTextFraction(this.readerPages[this.readerPageIndex]?.startOffset ?? 0);
    }
    const maximumOffset: number = Math.max(0, this.readerContentHeight - this.readerViewportHeight);
    return maximumOffset > 0 ? Math.min(1, Math.max(0, this.readerScrollOffset / maximumOffset)) : 0;
  }

  private async setReaderPageMode(pageMode: number): Promise<void> {
    if (!this.readerConfigReady || this.readerConfigSaving || this.contentLoading || this.restoringReaderPosition ||
      (pageMode !== 0 && pageMode !== 1) || pageMode === this.readerConfig.pageMode) {
      return;
    }
    const fraction: number = this.currentReadingFraction();
    const offset = this.chapterMedia !== null || this.contentParagraphs.length === 0 ? -1 :
      this.readerConfig.pageMode === 1 ? this.readerPagedAnchor : this.readerScrollTextAnchor(this.readerScroller.currentOffset().yOffset);
    const next: ReaderConfig = copyReaderConfig(this.readerConfig);
    next.pageMode = pageMode;
    await this.updateReaderConfig(next);
    // 保存失败时 updateReaderConfig 已回滚，不能继续切换正文分支。
    if (this.readerConfig.pageMode !== pageMode || this.currentPage !== 'reader' || this.chapterMedia !== null) {
      return;
    }
    if (pageMode === 1) {
      this.restorePagedReaderPosition(0, this.contentRequestId, fraction, offset);
    } else {
      this.restoreReaderPosition(0, this.contentRequestId, fraction, offset);
    }
  }

  private readerFontWeight(): FontWeight {
    if (this.readerConfig.textBold === 1) {
      return FontWeight.Bold;
    }
    return this.readerConfig.textBold === 2 ? FontWeight.Lighter : FontWeight.Normal;
  }

  private readerTipText(tip: number): string {
    if (tip === 7) {
      return this.detailBook?.name ?? '';
    }
    if (tip === 1) {
      return this.contentTitle;
    }
    const paged = this.readerConfig.pageMode === 1 && this.chapterMedia === null && !this.isEpubReader();
    if (paged && (tip === 4 || tip === 6) &&
      (this.readerPageTotal === 0 || this.readerFaceAt(this.readerPageIndex % 3).index !== this.readerPageIndex)) {
      // Reserve one line while the chapter is measured so revealing the count cannot resize the page.
      return ' ';
    }
    if (this.readerOpeningBook && this.currentChapter === null) return '';
    const chapters: number = this.chapters.length > 0 ? this.chapters.length : 0;
    const chapterProgress: string = this.currentChapter !== null && chapters > 0 ?
      `第 ${this.currentChapter.index + 1} / ${chapters} 章` : '';
    const page: string = paged ? `${this.readerPageIndex + 1} / ${this.readerPageTotal} 页` :
      (this.readerScrollPercent >= 0 ? `${this.readerScrollPercent}%` : chapterProgress);
    const bookName: string = this.detailBook?.name ?? '';
    if (tip === 4) {
      const shown: string = page.length > 0 ? page : (chapterProgress.length > 0 ? chapterProgress :
        (bookName.length > 0 ? bookName : '阅读中'));
      if (this.readerConfig.pageMode !== 1 || this.readerMixedChapter()) return shown;
      return shown.endsWith('页') ? `第 ${shown}` : shown;
    }
    if (tip === 5 || tip === 6) {
      const progress: string = chapterProgress.length > 0 ? chapterProgress :
        (page.length > 0 ? page : (bookName.length > 0 ? bookName : '阅读中'));
      return tip === 6 && page.length > 0 && page !== progress ? `${page} · ${progress}` : progress;
    }
    return '';
  }

  private showsReaderTips(tips: number[]): boolean {
    return tips.some((tip: number) => tip !== 0 && this.readerTipText(tip).length > 0);
  }

  private readerLineHeight(): number {
    return readerBodyLineHeight(this.readerConfig);
  }

  private activeThemeIndex(): number {
    return readerThemeIndex(this.readerConfig, this.useDarkAppearance());
  }

  private activeReaderPalette(): ReaderPalette {
    return readerVariantPalette(this.readerConfig, this.useDarkAppearance());
  }

  private usingImportedReaderTheme(): boolean {
    const index = this.activeThemeIndex();
    return index === 4 || index === 5;
  }

  private selectedBackgroundAsset(index: number = this.activeThemeIndex()): string {
    const imported = this.readerConfig.importedTheme;
    if (imported !== null) {
      if (index === 4) return imported.day.image;
      if (index === 5) return imported.night.image;
    }
    return this.readerConfig.backgroundAsset;
  }

  private readerWallpaper(): string {
    const index: number = this.activeThemeIndex();
    if (index === 4) return this.importedDayUri;
    if (index === 5) return this.importedNightUri;
    return this.readerBackgroundUri;
  }

  /** ArkUI 用 #AARRGGBB，CSS 的 8 位十六进制是 #RRGGBBAA，注入 Web 前必须转换。 */
  private cssColor(value: string): string {
    const text: string = value.trim();
    if (/^#[0-9a-fA-F]{8}$/.test(text)) {
      const alpha: number = parseInt(text.slice(1, 3), 16);
      const red: number = parseInt(text.slice(3, 5), 16);
      const green: number = parseInt(text.slice(5, 7), 16);
      const blue: number = parseInt(text.slice(7, 9), 16);
      return `rgba(${red}, ${green}, ${blue}, ${(alpha / 255).toFixed(3)})`;
    }
    return text;
  }

  private readerBackgroundColor(): string {
    return this.activeReaderPalette().background;
  }

  private readerPanelColor(): string {
    return this.activeReaderPalette().panel;
  }

  private readerTextColor(): string {
    return this.activeReaderPalette().text;
  }

  private readerSecondaryTextColor(): string {
    return this.activeReaderPalette().secondary;
  }

  private readerAccentColor(): string {
    return this.activeReaderPalette().accent;
  }

  private localBookArtwork(book: Book): string {
    return LocalEpubService.isEpubBook(book) ? this.getLocalEpubService().coverImage(book) : '';
  }

  private isLocalBook(book: Book): boolean {
    return LocalBookService.isLocalBook(book) || LocalEpubService.isEpubBook(book) || WebBookStore.isWebBook(book);
  }

  private async importLocalTxt(): Promise<void> {
    if (!this.shelfReady || this.localImporting || this.epubImporting || this.shelfSaving) {
      return;
    }
    this.localImporting = true;
    this.shelfMessageIsError = false;
    try {
      const book: Book | null = await this.getLocalBookService().selectAndImportTxt();
      if (book === null) {
        this.shelfMessage = '未选择 TXT 文件';
        return;
      }
      await this.saveShelfBooks([book, ...this.shelfBooks], `已导入并保存到沙盒：${book.name}`, true);
    } catch (error) {
      const message: string = error instanceof Error ? error.message : String(error);
      this.shelfMessage = `TXT 导入失败：${message}`;
      this.shelfMessageIsError = true;
    } finally {
      this.localImporting = false;
    }
  }

  private async importSourceBookFile(book: Book, address: string, epub: boolean): Promise<void> {
    if (!this.shelfReady || this.localImporting || this.epubImporting || this.shelfSaving || !this.jsReady) return;
    const source = this.findSourceByOrigin(book.origin);
    if (source === null) return;
    this.localImporting = true;
    const format = epub ? 'EPUB' : 'TXT';
    this.shelfMessage = `正在下载 ${format}…`;
    this.shelfMessageIsError = false;
    try {
      const bytes = await (epub ? fetchSourceEpub(this.evaluator, source, book, address) :
        fetchSourceTxt(this.evaluator, source, book, address));
      const local = await (epub ? this.getLocalEpubService().importDownloadedEpub(book, bytes) :
        this.getLocalBookService().importDownloadedTxt(book, bytes));
      const saved = await this.saveShelfBooks([local, ...this.shelfBooks], `已下载 ${format} 并加入书架：${local.name}`, true);
      if (saved && this.currentPage === 'detail' && this.detailBook !== null && isSameBook(this.detailBook, book)) {
        await this.openSavedBook(local, 'detail');
      }
    } catch (error) {
      const message = error instanceof Error ? error.message : '下载处理失败';
      this.shelfMessage = `下载 ${format} 失败：${message}`;
      this.shelfMessageIsError = true;
    } finally {
      this.localImporting = false;
    }
  }

  private async importLocalEpub(): Promise<void> {
    if (!this.shelfReady || this.localImporting || this.epubImporting || this.shelfSaving) {
      return;
    }
    this.epubImporting = true;
    this.shelfMessageIsError = false;
    try {
      const book: Book | null = await this.getLocalEpubService().selectAndImportEpub();
      if (book === null) {
        this.shelfMessage = '未选择 EPUB 文件';
        return;
      }
      await this.saveShelfBooks([book, ...this.shelfBooks],
        `已导入 EPUB：${book.name} · ${book.totalChapterNum} 节`, true);
    } catch (error) {
      const message: string = error instanceof Error ? error.message : String(error);
      this.shelfMessage = `EPUB 导入失败：${message}`;
      this.shelfMessageIsError = true;
    } finally {
      this.epubImporting = false;
    }
  }

  /**
   * 前台顺序下载缺失章节；downloadLimit 为 0 表示全部，正数表示本次最多处理多少个未缓存正文。
   * 已缓存章节和分卷不占数量；失败章节占一次处理，避免为了凑数量而持续请求后续章节。
   */
  private downloadBookKey(book: Book): string {
    return audioBookmarkKey(JSON.stringify([book.origin, book.bookUrl]));
  }

  private bookDownloadManagerVisible(): boolean {
    return this.currentPage === 'downloads';
  }

  private openBookDownloads(currentBook: boolean): void {
    if (this.bookDownloadManagerVisible() || this.readerDownloadOpen) return;
    this.downloadManagerCurrentBook = currentBook;
    this.downloadManagerJob = '';
    this.downloadManagerFailures = false;
    this.downloadManagerMessage = '';
    this.currentPage = 'downloads';
    void this.restoreBookDownloads();
  }

  private openReaderDownloads(): void {
    if (this.currentPage !== 'reader' || this.detailBook === null || this.isLocalBook(this.detailBook) ||
      this.readerDownloadOpen || this.videoControlsLocked) return;
    this.downloadManagerCurrentBook = true;
    this.downloadManagerJob = '';
    this.downloadManagerFailures = false;
    this.downloadManagerMessage = '';
    this.readerDownloadQuantityOpen = false;
    this.readerDownloadOpen = true;
    void this.restoreBookDownloads();
  }

  private closeReaderDownloads(): void {
    this.readerDownloadOpen = false;
    this.readerDownloadQuantityOpen = false;
    this.downloadManagerJob = '';
    this.downloadManagerFailures = false;
  }

  private backReaderDownloads(): void {
    if (this.readerDownloadQuantityOpen) {
      this.readerDownloadQuantityOpen = false;
    } else if (this.downloadManagerJob) {
      this.downloadManagerJob = '';
      this.downloadManagerFailures = false;
    } else {
      this.closeReaderDownloads();
    }
  }

  private bookDownloadJobs(_revision: number): BookDownloadSnapshot[] {
    const book = this.detailBook;
    return this.bookDownloads.snapshot('', this.downloadManagerCurrentBook && book !== null ? this.downloadBookKey(book) : '');
  }

  private canQueueBookDownloads(): boolean {
    return this.shelfReady && this.detailBook !== null && this.readingSource !== null && this.jsReady &&
      !this.isLocalBook(this.detailBook) && !this.cacheClearing && !this.downloading && this.chapters.length > 0;
  }

  private downloadPreferences(): Promise<preferences.Preferences> {
    if (this.bookDownloadStore === null) {
      this.bookDownloadStore = preferences.getPreferences(this.appearanceContext(), 'legado_book_downloads');
    }
    return this.bookDownloadStore;
  }

  private restoreBookDownloads(): Promise<void> {
    if (!this.shelfReady) return Promise.resolve();
    if (this.bookDownloadsLoad !== null) return this.bookDownloadsLoad;
    this.bookDownloadsLoad = this.downloadPreferences().then(async (store: preferences.Preferences): Promise<void> => {
      const saved = await store.get('jobs', '[]') as string;
      const parsed = JSON.parse(saved) as SavedBookDownload[];
      if (!Array.isArray(parsed)) throw new Error('下载记录格式无效');
      this.savedBookDownloads = parsed.filter((entry: SavedBookDownload): boolean => entry !== null &&
        /^[a-f0-9]{64}$/.test(entry.bookKey) && (entry.chapterKey === 'book' || /^[a-f0-9]{64}$/.test(entry.chapterKey)))
        .slice(-48);
      const books = new Map<string, Book>();
      for (const entry of this.recentReading) books.set(this.downloadBookKey(entry.book), entry.book);
      for (const book of this.shelfBooks) books.set(this.downloadBookKey(book), book);
      for (const entry of this.savedBookDownloads) {
        const backup = entry.book;
        const retained = backup && typeof backup.origin === 'string' && typeof backup.bookUrl === 'string' &&
          this.downloadBookKey(backup) === entry.bookKey ? backup : undefined;
        const book = books.get(entry.bookKey) ?? retained;
        if (book === undefined) continue;
        const snapshot = copyBook(book);
        const chapters = this.getChapterCacheService().tryLoadToc(snapshot);
        const targets = this.bookDownloadTargets(chapters, entry);
        this.addBookDownload(entry, snapshot, chapters, targets, true);
      }
      this.bookDownloadsRestored = true;
    }).catch(() => {
      this.bookDownloadsLoad = null;
      this.bookDownloadStore = null;
      this.downloadManagerMessage = '无法恢复之前的下载任务';
    });
    return this.bookDownloadsLoad;
  }

  private hasProtectedBookDownload(book: Book): boolean {
    const key = this.downloadBookKey(book);
    return this.savedBookDownloads.some((plan: SavedBookDownload): boolean => plan.bookKey === key) ||
      this.bookDownloads.snapshot('', key).length > 0;
  }

  private saveBookDownloadPlans(): Promise<boolean> {
    const json = JSON.stringify(this.savedBookDownloads);
    const write = this.bookDownloadsWrite.then(async (): Promise<void> => {
      const store = await this.downloadPreferences();
      await store.put('jobs', json);
      await store.flush();
    });
    const saved = write.then((): boolean => true, (): boolean => {
      this.downloadManagerMessage = '本次下载可继续，任务记录未能写入存储';
      return false;
    });
    this.bookDownloadsWrite = saved.then((): void => {});
    return saved;
  }

  private bookDownloadTargets(chapters: BookChapter[], plan: SavedBookDownload): BookChapter[] {
    const selected = plan.chapterKeys === undefined ? null : new Set<string>(plan.chapterKeys);
    return chapters.filter((chapter: BookChapter): boolean => !chapter.isVolume &&
      (selected === null ? plan.chapterKey === 'book' || audioBookmarkKey(chapter.url) === plan.chapterKey :
        selected.has(audioBookmarkKey(chapter.url))));
  }

  private bookDownloadId(plan: SavedBookDownload): string {
    return `${plan.bookKey}:${plan.chapterKey}`;
  }

  private addBookDownload(plan: SavedBookDownload, book: Book, chapters: BookChapter[], targets: BookChapter[],
    paused: boolean): void {
    const work = targets.map((chapter: BookChapter): BookDownloadWork => ({
      id: JSON.stringify([chapter.index, chapter.url]), title: chapter.title, kind: 'chapter',
      run: async (request: SourceRequestCancellation): Promise<BookDownloadWork[]> => {
        const source = this.findSourceByOrigin(book.origin);
        return this.resolveBookDownloadChapter(book, source, chapter, chapters, request);
      }
    }));
    this.bookDownloads.add(this.bookDownloadId(plan), plan.bookKey,
      `${book.name} · ${plan.chapterKey === 'book' ? '全书' : plan.chapterKeys ?
        `${plan.chapterKeys.length} 章` : targets[0]?.title ?? '本章'}`, work, paused);
  }

  private async queueTocDownloads(limit: number): Promise<void> {
    const book = this.detailBook;
    if (book === null || this.tocLoading || !this.canQueueBookDownloads()) return;
    const chapters = this.chapters.slice();
    await this.restoreBookDownloads();
    if (this.currentPage !== 'toc' || this.detailBook !== book || !this.canQueueBookDownloads()) return;
    if (!this.bookDownloadsRestored) {
      this.downloadMessage = '无法读取下载管理器，请重试';
      this.downloadMessageIsError = true;
      return;
    }
    const snapshot = copyBook(book);
    const cache = this.getChapterCacheService();
    try {
      snapshot.cacheDir = cache.prepareCache(snapshot);
      cache.saveToc(snapshot, chapters);
      book.cacheDir = snapshot.cacheDir;
      const targets = chapters.filter((chapter: BookChapter): boolean => !chapter.isVolume &&
        !this.manualCachedChapterIndexes.includes(chapter.index));
      const batch = limit === 0 ? targets : targets.slice(0, limit);
      if (batch.length === 0) {
        this.downloadMessage = '目录中的章节均已下载';
        this.downloadMessageIsError = false;
        return;
      }
      const keys = batch.map((chapter: BookChapter): string => audioBookmarkKey(chapter.url));
      snapshot.infoHtml = undefined;
      snapshot.tocHtml = undefined;
      const plan: SavedBookDownload = { bookKey: this.downloadBookKey(book),
        chapterKey: limit === 0 ? 'book' : audioBookmarkKey(JSON.stringify(keys)), chapterKeys: keys, book: snapshot };
      const id = this.bookDownloadId(plan);
      const existing = this.bookDownloads.snapshot(id)[0];
      if (existing !== undefined && existing.rows.some((row: BookDownloadRow): boolean => row.state !== 'done')) {
        this.bookDownloads.retry(id);
        this.bookDownloads.resume(id);
      } else {
        this.bookDownloads.remove(id);
        this.addBookDownload(plan, snapshot, chapters, batch, false);
        this.savedBookDownloads = this.savedBookDownloads.filter((entry: SavedBookDownload): boolean =>
          this.bookDownloadId(entry) !== id).concat([plan]).slice(-48);
        void this.saveBookDownloadPlans();
      }
      this.downloadMessage = '';
      this.openBookDownloads(true);
      this.downloadManagerJob = id;
    } catch (_) {
      this.downloadMessage = '无法创建下载任务，请重试';
      this.downloadMessageIsError = true;
    }
  }

  private async queueBookDownloads(wholeBook: boolean): Promise<void> {
    const book = this.detailBook;
    if (book === null || !this.canQueueBookDownloads()) return;
    const selected = this.currentChapter;
    if (!wholeBook && (selected === null || selected.isVolume)) return;
    const chapters = this.chapters.slice();
    const plan: SavedBookDownload = { bookKey: this.downloadBookKey(book),
      chapterKey: wholeBook ? 'book' : audioBookmarkKey(selected!.url) };
    const targets = this.bookDownloadTargets(chapters, plan);
    if (targets.length === 0) return;
    const fromReader = this.readerDownloadOpen;
    await this.restoreBookDownloads();
    const surfaceOpen = fromReader ? this.readerDownloadOpen && this.currentPage === 'reader' : this.bookDownloadManagerVisible();
    if (!surfaceOpen || !this.bookDownloadsRestored || this.detailBook === null ||
      !isSameBook(book, this.detailBook) || !this.canQueueBookDownloads()) return;
    const snapshot = copyBook(book);
    const cache = this.getChapterCacheService();
    try {
      snapshot.cacheDir = cache.prepareCache(snapshot);
      cache.saveToc(snapshot, chapters);
      const id = this.bookDownloadId(plan);
      this.downloadManagerJob = id;
      const existing = this.bookDownloads.snapshot(id)[0];
      if (existing !== undefined && existing.rows.some((row: BookDownloadRow): boolean => row.state !== 'done')) {
        this.bookDownloads.retry(id);
        this.bookDownloads.resume(id);
        this.downloadManagerMessage = '已打开现有任务，可在列表查看进度';
        return;
      }
      this.bookDownloads.remove(id);
      this.addBookDownload(plan, snapshot, chapters, targets, false);
      this.savedBookDownloads = this.savedBookDownloads.filter((entry: SavedBookDownload): boolean =>
        this.bookDownloadId(entry) !== id).concat([plan]).slice(-48);
      this.saveBookDownloadPlans();
      this.downloadManagerMessage = '';
    } catch (error) {
      this.downloadManagerMessage = error instanceof Error ? error.message : '无法创建下载任务';
    }
  }

  private async resolveBookDownloadChapter(book: Book, source: BookSource | null, chapter: BookChapter,
    chapters: BookChapter[], request: SourceRequestCancellation): Promise<BookDownloadWork[]> {
    const cache = this.getChapterCacheService();
    const context = this.appearanceContext();
    const cachedImage = cache.loadImageChapterManifest(book, chapter);
    if (cachedImage !== null) {
      const visual = prepareCachedVisualChapter(context, book, chapter, cachedImage, false, false);
      return this.imageDownloadRows(book, chapter, visual, () => {});
    }
    const declared = declaredChapterMedia(book.type, chapter.url) || declaredChapterMedia(source?.bookSourceType ?? 0);
    const mediaCache = new VideoFileCache(context);
    const videoKey = videoCacheKey(book.origin, book.bookUrl, chapter.url);
    const audioKey = this.chapterAudioCacheKey(book, chapter);
    if ((!declared || declared === 'video') && mediaCache.localPath(videoKey)) {
      return [this.streamDownloadRow(book, source, chapter, chapter.url, false, videoKey)];
    }
    if ((!declared || declared === 'audio') && mediaCache.localPath(audioKey)) {
      return [this.streamDownloadRow(book, source, chapter, chapter.url, true, audioKey)];
    }
    if (!declared && cache.markChapterManual(book, chapter)) {
      this.noteBookDownload(book, chapter);
      return [];
    }
    if (source === null || !this.jsReady) throw new Error('书源尚未就绪，加载完成后可重试');
    const content = await this.contentService.getChapterContent(source, book, chapter, chapters, undefined, true, false, true);
    request.check();
    if (content.media === undefined) {
      if (!content.text.trim()) throw new Error('本章没有可下载的正文');
      cache.saveChapter(book, chapter, content);
      this.noteBookDownload(book, chapter);
      return [];
    }
    const blocks = content.media.blocks;
    const result: BookDownloadWork[] = [];
    const imageIndex = blocks.findIndex((block: ChapterBlock): boolean => block.kind === 'image' && !!block.url);
    if (imageIndex >= 0) {
      const visual = await prepareVisualChapter(this.evaluator, source, book, chapter, content.title, blocks,
        imageIndex, false, false, false, true, context);
      request.check();
      const finishImages = (): void => {
        const exists = visual.hasCachedOriginalImage;
        if (exists === undefined || !visual.pages.every((page: VisualPage, index: number): boolean =>
          page.kind !== 'image' || exists(index))) return;
        cache.saveImageChapterManifest(book, chapter, content.title, blocks);
        this.noteBookDownload(book, chapter);
      };
      result.push(...this.imageDownloadRows(book, chapter, visual, finishImages));
    }
    const audio = blocks.find((block: ChapterBlock): boolean => block.kind === 'audio' && !!block.url);
    const video = blocks.find((block: ChapterBlock): boolean => (block.kind === 'video' || block.kind === 'media') && !!block.url);
    if (audio?.url && (declared === 'audio' || content.media.kind === 'audio')) {
      result.push(this.streamDownloadRow(book, source, chapter, audio.url, true, audioKey));
    }
    if (video?.url && (declared === 'video' || content.media.kind === 'video' || content.media.kind === 'media')) {
      result.push(this.streamDownloadRow(book, source, chapter, video.url, false, videoKey));
    }
    if (result.length === 0) throw new Error('本章没有可离线保存的图片或播放器支持的媒体文件');
    return result;
  }

  private imageDownloadRows(book: Book, chapter: BookChapter, visual: VisualChapter,
    onComplete: () => void): BookDownloadWork[] {
    const result: BookDownloadWork[] = [];
    let ordinal = 0;
    for (let page = 0; page < visual.pages.length; page++) {
      if (visual.pages[page].kind !== 'image') continue;
      ordinal++;
      result.push({ id: JSON.stringify([chapter.index, chapter.url, 'image', page]),
        title: `${chapter.title} · 图片 ${ordinal}`, kind: 'image',
        run: async (request: SourceRequestCancellation, progress: BookDownloadProgress): Promise<BookDownloadWork[]> => {
          const download = visual.cacheOriginalImage;
          if (download !== undefined) await download(page, request, progress);
          else if (!visual.hasCachedOriginalImage?.(page)) throw new Error('图片缓存已被清理');
          onComplete();
          return [];
        }, save: async (gallery: boolean): Promise<boolean> => {
          const bytes = visual.readCachedOriginalImage?.(page);
          if (bytes === undefined || bytes === null) throw new Error('图片缓存已被清理，请重新下载');
          return saveVisualOriginal(this.appearanceContext(), `${book.name}-${chapter.title}`, page, bytes,
            new SourceRequestCancellation(), gallery ? 'gallery' : 'file');
        } });
    }
    return result;
  }

  private streamDownloadRow(book: Book, source: BookSource | null, chapter: BookChapter, address: string,
    audio: boolean, key: string): BookDownloadWork {
    const kind = audio ? 'audio' : 'video';
    const cache = new VideoFileCache(this.appearanceContext());
    return { id: JSON.stringify([chapter.index, chapter.url, kind]), title: `${chapter.title} · ${audio ? '音频' : '视频'}`,
      kind: kind, run: async (request: SourceRequestCancellation, progress: BookDownloadProgress): Promise<BookDownloadWork[]> => {
        if (!cache.localPath(key)) {
          if (source === null) throw new Error('书源尚未就绪');
          const stream = await resolveChapterStream(this.evaluator, source, address, true);
          request.check();
          await cache.download(key, stream, progress, kind, request);
        }
        return [];
      }, save: async (_gallery: boolean): Promise<boolean> =>
        cache.export(key, `${book.name}-${chapter.title}`, false, (_percent: number): void => {}) };
  }

  private noteBookDownload(book: Book, chapter: BookChapter): void {
    const detail = this.detailBook;
    if (detail === null || !isSameBook(detail, book)) return;
    this.markChapterCached(chapter.index);
    if (!this.manualCachedChapterIndexes.includes(chapter.index)) {
      this.manualCachedChapterIndexes = [...this.manualCachedChapterIndexes, chapter.index];
    }
  }

  private async saveBookDownload(job: string, item: string, gallery: boolean): Promise<void> {
    if (this.downloadManagerExporting) return;
    this.downloadManagerExporting = true;
    this.downloadManagerMessage = '';
    try {
      const count = await this.bookDownloads.save(job, item, gallery);
      this.downloadManagerMessage = count > 0 ? `已保存 ${count} 个文件` : '已取消保存';
    } catch (error) {
      this.downloadManagerMessage = error instanceof Error ? error.message : '保存失败';
    } finally {
      this.downloadManagerExporting = false;
    }
  }

  @Builder
  private buildBookDownloadButton() {
    ReaderActionButton({ icon: 'download', label: '下载管理器', dark: this.readerToolbarDark(), palette: this.readerControlPalette(),
      available: this.detailBook !== null && !this.isLocalBook(this.detailBook),
      action: (): void => this.openReaderDownloads(), longAction: (): void => this.openReaderDownloads() })
  }

  private downloadJob(id: string, _revision: number): BookDownloadSnapshot | undefined {
    return this.bookDownloads.snapshot(id)[0];
  }

  private downloadRows(job: BookDownloadSnapshot): BookDownloadRow[] {
    return this.downloadManagerFailures ? job.rows.filter((row: BookDownloadRow): boolean => row.state === 'failed') : job.rows;
  }

  private downloadRowLabel(row: BookDownloadRow, paused: boolean): string {
    if (row.state === 'failed') return row.error || '下载失败';
    if (row.state === 'done') return row.kind === 'chapter' ? '已处理' : '已下载';
    if (paused) return '已暂停';
    if (row.state !== 'active') return '等待下载';
    if (row.kind === 'chapter' && row.bytes === 0) return '正在读取章节';
    const count = row.totalBytes > 0 ? `${formatCacheSize(row.bytes)} / ${formatCacheSize(row.totalBytes)}` :
      formatCacheSize(row.bytes);
    return `${count} · ${formatCacheSize(row.bytesPerSecond)}/s`;
  }

  private downloadJobSummary(job: BookDownloadSnapshot): string {
    return `${job.completed} / ${job.rows.length} 项已处理 · ${Math.floor(job.fraction * 100)}%` +
      (job.failed > 0 ? ` · ${job.failed} 项失败` : '') + (job.paused ? ' · 已暂停' :
        job.active > 0 ? ` · ${formatCacheSize(job.bytesPerSecond)}/s` : '');
  }

  @Builder
  private buildDownloadFill(fraction: number) {
    if (fraction > 0) {
      Row().height(LayoutPolicy.matchParent).width(`${Math.min(1, fraction) * 100}%`)
        .backgroundColor(`#2E${this.activeAppColors().accent.slice(-6)}`)
        .hitTestBehavior(HitTestMode.None).accessibilityLevel('no')
    }
  }

  private downloadInk(reader: boolean, secondary: boolean = false): string {
    if (reader) return this.readerControlPalette() === null ? readerControlInk(this.readerToolbarDark(), !secondary) :
      secondary ? this.readerMenuPalette().secondary : this.readerMenuPalette().text;
    return secondary ? this.activeAppColors().secondary : this.activeAppColors().text;
  }

  private downloadErrorInk(reader: boolean): string {
    return reader && this.readerToolbarDark() ? '#FFFFA39E' : '#FFC23B30';
  }

  private downloadSurfaceColor(reader: boolean): string {
    if (reader) return this.readerToolbarDark() ? '#18FFFFFF' : '#0D202124';
    return this.activeAppColors().panel;
  }

  private downloadActionGlass(reader: boolean): AppActionGlass {
    if (!reader) return this.actionGlass();
    return new AppActionGlass(this.appNavBlur(), this.readerPanelColor(), 22,
      this.readerConfig.reduceMotion === true || this.reduceAppMotion(), false, this.downloadInk(true), !this.readerToolbarDark());
  }

  @Builder
  private buildBookDownloadJob($$: BookDownloadJobArgs) {
    Column({ space: 10 }) {
      Text($$.job.title).fontSize(17).fontWeight(FontWeight.Medium).width('100%')
        .maxLines(2).textOverflow({ overflow: TextOverflow.Ellipsis }).fontColor(this.downloadInk($$.reader))
      Text(this.downloadJobSummary($$.job)).fontSize(13).fontColor(this.downloadInk($$.reader, true)).width('100%')
      Progress({ value: $$.job.fraction * 100, total: 100, type: ProgressType.Linear })
        .width('100%').color(this.activeAppColors().accent).accessibilityText('任务总进度')
      Row({ space: 8 }) {
        if ($$.job.rows.some((row: BookDownloadRow): boolean => row.state === 'waiting' || row.state === 'active')) {
          Button($$.job.paused ? '恢复' : '暂停').attributeModifier(this.downloadActionGlass($$.reader)).fontSize(13)
            .onClick(() => { if ($$.job.paused) this.bookDownloads.resume($$.job.id); else this.bookDownloads.pause($$.job.id); })
        }
        if ($$.job.rows.some((row: BookDownloadRow): boolean => row.state === 'failed')) {
          Button('重试全部失败').attributeModifier(this.downloadActionGlass($$.reader)).fontSize(13)
            .onClick(() => this.bookDownloads.retry($$.job.id))
        }
        Button(this.downloadManagerFailures ? '查看全部' : '仅看失败')
          .attributeModifier(this.downloadActionGlass($$.reader)).fontSize(13)
          .onClick(() => { this.downloadManagerFailures = !this.downloadManagerFailures; })
      }.width('100%')
      if ($$.job.rows.some((row: BookDownloadRow): boolean => row.state === 'done' && row.canSave)) {
        Row({ space: 8 }) {
          Button('保存已下载文件').attributeModifier(this.downloadActionGlass($$.reader)).fontSize(13)
            .enabled(!this.downloadManagerExporting).onClick(() => { void this.saveBookDownload($$.job.id, '', false); })
          if ($$.job.rows.some((row: BookDownloadRow): boolean => row.state === 'done' && row.kind === 'image')) {
            Button('图片存入图库').attributeModifier(this.downloadActionGlass($$.reader)).fontSize(13)
              .enabled(!this.downloadManagerExporting).onClick(() => { void this.saveBookDownload($$.job.id, '', true); })
          }
        }.width('100%')
      }
      List({ space: 8 }) {
        if (this.downloadRows($$.job).length === 0) {
          ListItem() { Text('暂无失败项').fontSize(14).fontColor(this.downloadInk($$.reader, true)).padding(12) }
        }
        Repeat(this.downloadRows($$.job)).each((item: RepeatItem<BookDownloadRow>) => {
          ListItem() {
            Stack({ alignContent: Alignment.Start }) {
              this.buildDownloadFill(item.item.fraction)
              Row({ space: 8 }) {
                Column({ space: 4 }) {
                  Text(item.item.title).fontSize(14).maxLines(2).textOverflow({ overflow: TextOverflow.Ellipsis })
                    .fontColor(this.downloadInk($$.reader)).width('100%')
                  Text(this.downloadRowLabel(item.item, $$.job.paused)).fontSize(12).maxLines(3)
                    .fontColor(item.item.state === 'failed' ? this.downloadErrorInk($$.reader) : this.downloadInk($$.reader, true)).width('100%')
                }.layoutWeight(1)
                if (item.item.state === 'failed') {
                  Button('重试').attributeModifier(this.downloadActionGlass($$.reader)).fontSize(13)
                    .onClick(() => this.bookDownloads.retry($$.job.id, item.item.id))
                } else if (item.item.state === 'done' && item.item.canSave) {
                  Button('保存').attributeModifier(this.downloadActionGlass($$.reader)).fontSize(13).enabled(!this.downloadManagerExporting)
                    .onClick(() => { void this.saveBookDownload($$.job.id, item.item.id, false); })
                }
              }.width('100%').padding(12)
            }.width('100%').borderRadius(APP_CARD_RADIUS).clip(true).backgroundColor(this.downloadSurfaceColor($$.reader))
          }
        }).key((row: BookDownloadRow): string => row.id).virtualScroll()
      }.width('100%').layoutWeight(1)
        .attributeModifier(new AppScrollBar<ListAttribute>(this.useDarkAppearance(), $$.reader || this.downloadManagerCurrentBook))
        .padding({ right: $$.reader || this.downloadManagerCurrentBook ? APP_SCROLL_BAR_GUTTER : 0 })
    }.width('100%').layoutWeight(1)
  }

  @Builder
  private buildBookDownloadsContent(reader: boolean) {
    if (this.downloadManagerCurrentBook && !this.downloadManagerJob) {
      Row({ space: 8 }) {
        Button('下载本章').attributeModifier(this.downloadActionGlass(reader)).fontSize(14)
          .enabled(this.canQueueBookDownloads() && this.currentPage === 'reader' && this.currentChapter !== null)
          .onClick(() => { void this.queueBookDownloads(false); })
        Button('下载全书').attributeModifier(this.downloadActionGlass(reader)).fontSize(14)
          .enabled(this.canQueueBookDownloads()).onClick(() => { void this.queueBookDownloads(true); })
      }.width('100%')
      if (reader && this.readingSource !== null && !this.readerMediaKind && this.chapterMedia === null) {
        Button('按章节数量下载').attributeModifier(this.downloadActionGlass(reader)).fontSize(13)
          .constraintSize({ minHeight: 44 }).onClick(() => { this.readerDownloadQuantityOpen = true; })
      }
    }
    if (this.downloadManagerMessage) {
      Text(this.downloadManagerMessage).fontSize(13).width('100%').fontColor(this.downloadInk(reader, true))
    }
    if (this.downloadManagerJob && this.downloadJob(this.downloadManagerJob, this.downloadManagerRevision) !== undefined) {
      Column() {
        this.buildBookDownloadJob({ job: this.downloadJob(this.downloadManagerJob, this.downloadManagerRevision)!, reader: reader })
      }.width('100%').layoutWeight(1).transition(this.readerToolbarTransition(12))
    } else {
      List({ space: 10 }) {
        if (this.bookDownloadJobs(this.downloadManagerRevision).length === 0) {
          ListItem() {
            Text('暂无下载任务').width('100%').padding(16).fontSize(14).fontColor(this.downloadInk(reader, true))
              .borderRadius(APP_CARD_RADIUS).backgroundColor(this.downloadSurfaceColor(reader))
          }.width('100%')
        }
        Repeat(this.bookDownloadJobs(this.downloadManagerRevision)).each((item: RepeatItem<BookDownloadSnapshot>) => {
          ListItem() {
            Column({ space: 5 }) {
              Text(item.item.title).fontSize(16).fontWeight(FontWeight.Medium).fontColor(this.downloadInk(reader))
                .maxLines(2).width('100%')
              Text(this.downloadJobSummary(item.item)).fontSize(13).fontColor(this.downloadInk(reader, true)).width('100%')
              Progress({ value: item.item.fraction * 100, total: 100, type: ProgressType.Linear })
                .width('100%').color(this.activeAppColors().accent).accessibilityText('任务总进度')
            }.padding(14).width('100%').borderRadius(APP_CARD_RADIUS).backgroundColor(this.downloadSurfaceColor(reader))
              .onClick(() => { this.downloadManagerFailures = false; this.downloadManagerJob = item.item.id; })
          }
        }).key((job: BookDownloadSnapshot): string => job.id).virtualScroll()
      }.width('100%').layoutWeight(1)
        .attributeModifier(new AppScrollBar<ListAttribute>(this.useDarkAppearance(), reader || this.downloadManagerCurrentBook))
        .padding({ right: reader || this.downloadManagerCurrentBook ? APP_SCROLL_BAR_GUTTER : 0 })
        .transition(this.readerToolbarTransition(12))
    }
  }

  @Builder
  private buildBookDownloadManager() {
    Column({ space: 14 }) {
      this.buildBackHeader('下载管理器')
      this.buildBookDownloadsContent(false)
    }.width('100%').height('100%').clip(true)
      .padding({ left: contentInset(this.availableWidth), right: contentInset(this.availableWidth),
        top: this.mainPageTopPadding(), bottom: 16 + this.pageGestureInset() })
  }

  private canDownloadReaderQuantity(): boolean {
    return this.canQueueBookDownloads() && !this.shelfSaving && this.detailBook !== null && this.isOnShelf(this.detailBook);
  }

  @Builder
  private buildReaderDownloadQuantity() {
    Scroll() {
      Column({ space: 12 }) {
        if (this.detailBook !== null && !this.isOnShelf(this.detailBook)) {
          Text('请先将书籍加入书架，再按章节数量下载').fontSize(14)
            .fontColor(this.downloadInk(true, true)).width('100%')
        }
        Flex({ wrap: FlexWrap.Wrap }) {
          ForEach([5, 10, 20, 50, 100], (count: number) => {
            Button(`${count} 章`).attributeModifier(this.downloadActionGlass(true))
              .constraintSize({ minHeight: 44 }).margin({ right: 6, bottom: 6 })
              .enabled(this.canDownloadReaderQuantity()).onClick(() => { void this.downloadBookChapters(count); })
          }, (count: number): string => count.toString())
        }.width('100%')
        Row({ space: 8 }) {
          TextInput({ text: this.customDownloadCount, placeholder: '章节数量' }).type(InputType.Number)
            .fontColor(this.downloadInk(true)).placeholderColor(this.downloadInk(true, true))
            .backgroundColor(this.downloadSurfaceColor(true)).height(44).layoutWeight(1)
            .accessibilityText('章节数量').onChange((value: string) => { this.customDownloadCount = value; })
          Button('下载').attributeModifier(this.downloadActionGlass(true)).constraintSize({ minHeight: 44 })
            .enabled(this.canDownloadReaderQuantity()).onClick(() => this.downloadCustomChapters())
        }.width('100%')
        if (this.downloadMessage) {
          Text(this.downloadMessage).fontSize(13).width('100%')
            .fontColor(this.downloadMessageIsError ? this.downloadErrorInk(true) : this.downloadInk(true, true))
        }
      }.width('100%')
    }.width('100%').layoutWeight(1).align(Alignment.Top)
      .attributeModifier(new AppScrollBar<ScrollAttribute>(this.useDarkAppearance())).padding({ right: APP_SCROLL_BAR_GUTTER })
      .transition(this.appReveal(-4))
  }

  @Builder
  private buildReaderDownloadSheet() {
    Stack({ alignContent: Alignment.Bottom }) {
      Column().width('100%').height('100%').backgroundColor(Color.Transparent)
        .accessibilityLevel('no').hitTestBehavior(HitTestMode.Block).onClick(() => this.dismissReaderControls())
      Column() {
        Column({ space: 10 }) {
          Row({ space: 8 }) {
            if (this.downloadManagerJob || this.readerDownloadQuantityOpen) {
              RoundBackButton({ arrowColor: this.downloadInk(true), action: (): void => this.backReaderDownloads() })
            }
            Text(this.readerDownloadQuantityOpen ? '按章节数量下载' : '下载管理器')
              .fontSize(18).fontWeight(FontWeight.Medium).fontColor(this.downloadInk(true)).layoutWeight(1)
            Button('收起', { buttonStyle: ButtonStyleMode.TEXTUAL }).attributeModifier(this.downloadActionGlass(true))
              .constraintSize({ minHeight: 44 }).accessibilityText('收起下载管理器').onClick(() => this.closeReaderDownloads())
          }.width('100%')
          if (this.readerDownloadQuantityOpen) this.buildReaderDownloadQuantity()
          else this.buildBookDownloadsContent(true)
        }.width('100%').layoutWeight(1).padding(12)
          .attributeModifier(new ReaderToolbarGlass<ColumnAttribute>(this.readerToolbarDark(), this.readerControlPalette()?.panel ?? ''))
      }.width('100%').height(this.hoverMode() ? this.sheetMaxHeight() : readerBottomPanelHeight(this.availableWidth, this.availableHeight))
        .constraintSize({ maxWidth: 640 })
        .padding({ left: contentInset(this.availableWidth), right: contentInset(this.availableWidth),
          bottom: this.readerToolbarBottomPadding() })
        .transition(this.readerToolbarTransition(10))
    }.width('100%').height('100%').zIndex(4)
  }

  private async downloadBookChapters(downloadLimit: number): Promise<void> {
    const book: Book | null = this.detailBook;
    const source: BookSource | null = this.readingSource;
    if (book === null || source === null || this.isLocalBook(book) || this.chapters.length === 0 || this.downloading) {
      return;
    }
    if (declaredChapterMedia(book.type) || declaredChapterMedia(source.bookSourceType)) {
      this.downloadMessage = '在线媒体请从目录打开';
      this.downloadMessageIsError = true;
      return;
    }
    if (this.findShelfBook(book) === null) {
      this.downloadMessage = '请先将书籍加入书架，再下载章节';
      this.downloadMessageIsError = true;
      return;
    }

    this.downloading = true;
    this.downloadMessageIsError = false;
    this.downloadMessage = downloadLimit > 0 ? `正在准备本次最多 ${downloadLimit} 章的下载…` : '正在准备全书缺失章节下载…';
    const cache: ChapterCacheService = this.getChapterCacheService();
    const failures: string[] = [];
    let attemptedCount: number = 0;
    let savedThisRun: number = 0;
    try {
      book.cacheDir = cache.prepareCache(book);
      book.cachedChapterCount = cache.countChapters(book);
      cache.saveToc(book, this.chapters);
      this.detailBook = copyBook(book);
      await this.saveBookProgress(this.detailBook);
      if (this.shelfMessageIsError) {
        throw new Error('缓存路径无法写入书架，请检查原生存储');
      }

      let skippedVolumeCount: number = 0;
      for (let index = 0; index < this.chapters.length; index++) {
        const chapter: BookChapter = this.chapters[index];
        this.downloadMessage = `正在处理第 ${index + 1} / ${this.chapters.length} 章：${chapter.title}`;
        // 分卷只是目录标题，没有独立正文，不占本次下载数量。
        if (chapter.isVolume) {
          skippedVolumeCount++;
          this.downloadMessage = `第 ${index + 1} 项《${chapter.title}》是分卷标题，已跳过（分卷不下载）`;
          continue;
        }
        try {
          if (cache.markChapterManual(book, chapter)) {
            continue;
          }
          attemptedCount++;
          if (downloadLimit > 0) {
            this.downloadMessage = `本次第 ${attemptedCount} / ${downloadLimit} 章：${chapter.title}`;
          }
          const content: ChapterContent = await this.contentService.getChapterContent(source, book, chapter, this.chapters);
          cache.saveChapter(book, chapter, content);
          this.markChapterCached(chapter.index);
          savedThisRun++;
        } catch (error) {
          const message: string = error instanceof Error ? error.message : String(error);
          failures.push(`第 ${index + 1} 章《${chapter.title}》：${message}`);
        }
        book.cachedChapterCount = cache.countChapters(book);
        if (this.detailBook !== null && isSameBook(this.detailBook, book)) {
          this.detailBook = copyBook(book);
        }
        if (downloadLimit > 0 && attemptedCount >= downloadLimit) {
          break;
        }
      }

      book.cachedChapterCount = cache.countChapters(book);
      await this.saveBookProgress(book);
      if (this.detailBook !== null && isSameBook(this.detailBook, book)) {
        this.detailBook = copyBook(book);
      }
      const cachedCount: number = book.cachedChapterCount;
      const volumeMessage: string = skippedVolumeCount > 0 ? `；跳过 ${skippedVolumeCount} 个分卷标题` : '';
      if (attemptedCount === 0) {
        this.downloadMessage = `没有需要下载的缺失章节；沙盒已缓存 ${cachedCount} 章${volumeMessage}`;
        this.downloadMessageIsError = false;
      } else if (failures.length === 0) {
        this.downloadMessage = `本次处理 ${attemptedCount} 章，成功保存 ${savedThisRun} 章；沙盒共缓存 ${cachedCount} 章${volumeMessage}`;
        this.downloadMessageIsError = false;
      } else {
        const firstErrors: string = failures.slice(0, 3).join('；');
        const more: string = failures.length > 3 ? `；另有 ${failures.length - 3} 章失败` : '';
        this.downloadMessage = `本次处理 ${attemptedCount} 章，成功 ${savedThisRun} 章，失败 ${failures.length} 章；沙盒共缓存 ${cachedCount} 章${volumeMessage}：${firstErrors}${more}`;
        this.downloadMessageIsError = true;
      }
    } catch (error) {
      book.cachedChapterCount = cache.countChapters(book);
      await this.saveBookProgress(book);
      const message: string = error instanceof Error ? error.message : String(error);
      this.downloadMessage = `下载中止：${message}`;
      this.downloadMessageIsError = true;
    } finally {
      // 最终再按完整缓存记录校准一次，坏缓存不会保留“已缓存”徽标。
      this.refreshCachedChapterIndexes();
      this.downloading = false;
    }
  }

  /** 自定义数量只接受正整数；大于剩余章节数时扫描到目录末尾自然停止。 */
  private downloadCustomChapters(): void {
    const value: string = this.customDownloadCount.trim();
    const count: number = Number(value);
    if (!/^[1-9]\d*$/.test(value) || !Number.isSafeInteger(count)) {
      this.downloadMessage = '自定义下载数量必须是正整数，例如 5、20 或 100';
      this.downloadMessageIsError = true;
      return;
    }
    this.downloadBookChapters(count);
  }

  private async toggleBookInShelf(): Promise<void> {
    const book: Book | null = this.detailBook;
    if (book === null || !this.shelfReady || this.shelfSaving) {
      return;
    }
    if (this.downloading) {
      this.downloadMessage = '下载期间不能移出当前书籍，请等待下载结束';
      this.downloadMessageIsError = true;
      return;
    }
    const saved: Book | null = this.findShelfBook(book);
    if (saved !== null) {
      const remaining: Book[] = this.shelfBooks.filter((item: Book) => !isSameBook(item, book));
      await this.saveShelfBooks(remaining, `已移出书架：${book.name}`);
      return;
    }
    // 已在书架的分支上面已返回；mergeShelfProgress 会保留搜索前已有的进度。
    const nextBook: Book = copyBook(book);
    await this.saveShelfBooks([nextBook, ...this.shelfBooks], `已加入书架：${book.name}`);
  }

  private async removeFromShelf(book: Book): Promise<void> {
    if (this.downloading) {
      this.shelfMessage = '正在下载章节，完成后才能移出书籍';
      this.shelfMessageIsError = true;
      return;
    }
    const remaining: Book[] = this.shelfBooks.filter((item: Book) => !isSameBook(item, book));
    await this.saveShelfBooks(remaining, `已移出书架：${book.name}`);
  }

  /** 仅当书籍仍在书架时保存目录总数或正文加载成功后的阅读位置。 */
  private async saveBookProgress(book: Book, reading: boolean = false, updateCatalog: boolean = false): Promise<void> {
    const progress: Book = copyBook(book);
    const key = shelfBookKey(progress);
    const pending = this.pendingReaderProgress.get(key);
    if (pending === undefined || progress.durChapterTime >= pending.durChapterTime) {
      this.pendingReaderProgress.set(key, progress);
    }
    const write = this.readerProgressWrite.then(async (): Promise<void> => {
      if (this.shelfSaving) await this.shelfWrite;
      const saved = this.findShelfBook(progress);
      if (saved === null) {
        if (reading && progress.durChapterTime > 0) await this.recordRecentReading(progress);
        return;
      }
      if (progress.durChapterTime < saved.durChapterTime) return;
      if (!reading) {
        // Catalog/cache updates retain the user's shelf tag.
        progress.customTag = saved.customTag;
        const nextBooks = this.shelfBooks.map((item: Book) => isSameBook(item, progress) ? progress : item);
        await this.saveShelfBooks(nextBooks, '');
        return;
      }
      if (!this.shelfReady || this.shelfStore === null) return;
      try {
        const updated = await this.shelfStore.saveReadingProgress(progress, updateCatalog);
        if (updated !== null && !this.shelfSaving && updated.durChapterTime >= saved.durChapterTime) {
          this.shelfBooks = this.shelfBooks.map((item: Book): Book => {
            if (!isSameBook(item, updated) || item.durChapterTime > updated.durChapterTime) return item;
            updated.infoHtml = item.infoHtml;
            updated.tocHtml = item.tocHtml;
            return updated;
          });
        }
        if (progress.durChapterTime > 0) await this.recordRecentReading(updated ?? progress);
      } catch (error) {
        const message = error instanceof Error ? error.message : String(error);
        this.shelfMessage = `阅读进度保存失败：${message}`;
        this.shelfMessageIsError = true;
      }
    }).finally(() => {
      if (this.pendingReaderProgress.get(key) === progress) this.pendingReaderProgress.delete(key);
    });
    this.readerProgressWrite = write.catch(() => {});
    await write;
  }

  /** 新关键词开启一次新的会话。切换搜索范围仅影响下一次新搜索。 */
  private resetSearchResults(): void {
    this.searchBookRows.replace([]);
    this.searchLastVisible = -1;
    this.searchForwardScroll = false;
    this.searchResultIdentities.clear();
    this.searchCursors.clear();
    this.searchBookCursors.clear();
    this.searchPagesWithNewBooks.clear();
    this.searchHasMore = false;
    this.searchResultKeyword = '';
    this.searchFailedSourceUrl = '';
  }

  private cancelPendingOnlineBookSearch(): void {
    clearTimeout(this.searchQueryTimer);
    this.searchQueryTimer = -1;
    this.searchPendingKeyword = '';
  }

  private collapseOnlineSearchSources(): void {
    if (!this.searchLockedSource && this.isSearchSourcePickerExpanded() && this.getScopedSearchSources().length > 0) {
      this.animateSourceDisclosure((): void => { this.searchSourcesExpanded = false; });
    }
  }

  private changeOnlineBookQuery(value: string): void {
    const oldKeyword = this.keyword.trim();
    this.keyword = value;
    if (oldKeyword === value.trim()) return;
    if (this.searching) {
      this.searchSuperseded = true;
      this.searchStopRequested = true;
    }
    this.resetSearchResults();
    this.status = '';
    this.statusIsError = false;
    this.scheduleOnlineBookSearch();
    if (!this.searching) this.refreshSearchScope();
  }

  private scheduleOnlineBookSearch(): void {
    if (this.currentPage !== 'search' || !this.appPageVisible) return;
    this.cancelPendingOnlineBookSearch();
    this.searchPendingKeyword = this.keyword.trim();
    if (!this.searchPendingKeyword) return;
    this.searchQueryTimer = setTimeout(() => {
      this.searchQueryTimer = -1;
      this.tryRunPendingSearch();
    }, ONLINE_BOOK_SEARCH_DELAY);
  }

  private tryRunPendingSearch(): void {
    if (!this.searchPendingKeyword || this.searchQueryTimer >= 0 || this.searching || !this.appPageVisible ||
      this.currentPage !== 'search' || !this.sourceReady || !this.jsReady || this.sourceSaving ||
      this.sourceImporting || this.backupBusy) return;
    const keyword = this.searchPendingKeyword;
    this.searchPendingKeyword = '';
    if (keyword !== this.keyword.trim() || this.getScopedSearchSources().length === 0) return;
    void this.searchBooks();
  }

  private submitOnlineBookQuery(): void {
    this.bookQueryInput.stopEditing();
    if (this.searching && !this.searchSuperseded) return;
    this.cancelPendingOnlineBookSearch();
    this.searchPendingKeyword = this.keyword.trim();
    this.tryRunPendingSearch();
  }

  private async searchBooks(): Promise<void> {
    await this.executeSearch(false);
  }

  private async loadMoreSearchResults(): Promise<void> {
    if (this.searching || !this.searchHasMore || !this.jsReady || this.sourceSaving || this.sourceImporting || this.backupBusy) return;
    await this.executeSearch(true);
  }

  private loadSearchNearEnd(atEnd: boolean = false): void {
    if (this.currentPage !== 'search' || this.searchBookRows.totalCount() === 0 ||
      (!atEnd && this.searchLastVisible < this.searchBookRows.totalCount() - 2)) return;
    void this.loadMoreSearchResults();
  }

  private stopSearch(): void {
    if (!this.searching || this.searchStopRequested) return;
    this.searchStopRequested = true;
    this.status = '正在停止，当前书源完成后将跳过其余书源';
  }

  private async executeSearch(loadMore: boolean): Promise<void> {
    if (this.searching || !this.jsReady || this.sourceSaving || this.sourceImporting || this.backupBusy ||
      (loadMore && !this.searchHasMore)) return;
    // 分页沿用已提交的关键词和来源游标，输入和勾选可供下一次新搜索使用。
    const keyword: string = loadMore ? this.searchResultKeyword : this.keyword.trim();
    const target = (loadMore ? this.searchBookRows.totalCount() : 0) +
      bookViewportBatch(Math.max(0, this.searchViewportHeight - 96), 82);
    if (keyword.length === 0) {
      this.setError('请输入搜索关键词');
      return;
    }
    let requests: SearchSourcePage[] = loadMore ? this.pendingSearchPages() :
      searchSourcePages(this.getScopedSearchSources(), null);
    if (requests.length === 0) {
      this.refreshSearchScope();
      return;
    }

    if (!loadMore) {
      this.resetSearchResults();
      this.searchResultKeyword = keyword;
      for (const request of requests) this.searchCursors.set(request.source.bookSourceUrl, request.page);
    }
    this.searching = true;
    this.searchingMore = loadMore;
    this.searchSuperseded = false;
    this.searchStopRequested = false;
    this.searchCurrentSourceName = '';
    this.searchFailureCount = 0;
    this.searchFailedSourceUrl = '';
    this.statusIsError = false;
    this.status = loadMore ? '正在逐个加载书源的后续结果…' : '正在按顺序搜索书源…';
    let lastFailure: string = '';
    try {
      const failed = new Set<string>();
      while (requests.length > 0 && !this.searchStopRequested && this.searchBookRows.totalCount() < target) {
        await runSequentialSearch(requests, () => this.searchStopRequested || this.searchBookRows.totalCount() >= target,
          (source: BookSource, page: number): Promise<SearchBook[]> => this.readSearchBatch(source, keyword, page,
            target - this.searchBookRows.totalCount()),
          (request: SearchSourcePage): void => {
            this.searchCurrentSourceName = request.source.bookSourceName;
          },
          (request: SearchSourcePage, books: SearchBook[]): void => {
            if (this.searchSuperseded) return;
            const url = request.source.bookSourceUrl;
            const added = collectNewSearchResults(this.searchResultIdentities, books);
            if (added.length > 0) {
              this.searchPagesWithNewBooks.add(url);
              this.searchBookRows.append(added);
            }
            if (!this.searchBookCursors.get(url)?.hasMore()) {
              this.searchBookCursors.delete(url);
              const hasNewBooks = this.searchPagesWithNewBooks.delete(url);
              if (hasNewBooks && searchUrlSupportsPaging(request.source.searchUrl, request.page)) {
                this.searchCursors.set(url, request.page + 1);
              } else {
                this.searchCursors.delete(url);
              }
            }
          },
          (request: SearchSourcePage, message: string): void => {
            if (this.searchSuperseded) return;
            const source = request.source;
            failed.add(source.bookSourceUrl);
            this.searchFailureCount++;
            const previous = this.getSearchLoginSource();
            if (!this.searchFailedSourceUrl || (!!source.loginUrl && (previous === null || !previous.loginUrl))) {
              this.searchFailedSourceUrl = source.bookSourceUrl;
              lastFailure = `${source.bookSourceName}：${message}`;
            }
          });
        requests = this.pendingSearchPages().filter((entry: SearchSourcePage): boolean => !failed.has(entry.source.bookSourceUrl));
      }
      if (this.searchSuperseded) return;
      const failureLabel: string = this.searchFailureCount > 0 ? `，${this.searchFailureCount} 个书源失败` : '';
      if (this.searchStopRequested) {
        this.status = `已停止搜索${failureLabel}`;
      } else if (this.searchBookRows.totalCount() === 0 && this.searchFailureCount > 0) {
        this.setError(`共 ${this.searchFailureCount} 个书源失败。${lastFailure}`);
      } else if (this.searchBookRows.totalCount() === 0) {
        this.status = '未找到符合关键词的书籍';
      } else {
        this.status = this.searchFailureCount > 0 ? `${this.searchFailureCount} 个书源搜索失败` : '';
      }
    } finally {
      this.searchCurrentSourceName = '';
      this.searching = false;
      this.searchingMore = false;
      this.searchStopRequested = false;
      this.searchSuperseded = false;
      this.searchHasMore = this.searchResultKeyword.length > 0 && this.searchCursors.size > 0;
      this.refreshSearchScope();
      this.tryRunPendingSearch();
    }
  }

  private pendingSearchPages(): SearchSourcePage[] {
    return searchSourcePages(this.getSearchSources(), this.searchCursors).sort((left: SearchSourcePage, right: SearchSourcePage) =>
      Number(this.searchBookCursors.has(right.source.bookSourceUrl)) - Number(this.searchBookCursors.has(left.source.bookSourceUrl)) ||
      left.page - right.page);
  }

  private async readSearchBatch(source: BookSource, keyword: string, page: number, limit: number): Promise<SearchBook[]> {
    const address = source.bookSourceUrl;
    const pending = this.searchBookCursors.get(address);
    if (pending !== undefined) return pending.read(limit);
    let cursor: SourceBookCursor | null = null;
    const books = await this.searchService.search(source, keyword, page, limit, (received: SourceBookCursor) => {
      cursor = received;
    });
    const next = cursor as SourceBookCursor | null;
    if (!this.searchSuperseded && next?.hasMore()) this.searchBookCursors.set(address, next);
    return books;
  }

  private getExploreSources(): BookSource[] {
    return this.cachedExploreSources;
  }

  private isExploreSourceAvailable(source: BookSource): boolean {
    return source.enabled && source.enabledExplore && !!source.exploreUrl && source.exploreUrl.trim().length > 0;
  }

  private getActiveExploreSource(): BookSource | null {
    const sources: BookSource[] = this.getExploreSources();
    for (const source of sources) {
      if (source.bookSourceUrl === this.exploreSourceUrl) {
        return source;
      }
    }
    return null;
  }

  private getActiveExploreKind(): ExploreKind | null {
    if (this.activeExploreKindIndex < 0 || this.activeExploreKindIndex >= this.exploreKinds.length) {
      return null;
    }
    return this.exploreKinds[this.activeExploreKindIndex];
  }

  private resetExploreResults(): void {
    this.exploreResults = [];
    this.exploreResultIdentities.clear();
    this.exploreBookRows.replace([]);
    this.exploreVisibleBookCount = 0;
    this.exploreLastVisible = 0;
    this.exploreShowingSavedPage = false;
    this.explorePage = 0;
    this.exploreRemotePage = 0;
    this.exploreBookCursor = null;
    this.explorePageHasBooks = false;
    this.explorePageHasNewBooks = false;
    this.exploreRepeatedPages = 0;
    this.exploreHasMore = false;
  }

  /** 打开探索页时保留上次选择；没有有效书源时展开选择菜单。 */
  private openExplorePage(): void {
    this.currentPage = 'explore';
    this.prepareExplorePage();
  }

  private enteringExplore(): boolean {
    return this.currentPage === 'explore' || this.mainSwipeTarget === 'explore';
  }

  private prepareExplorePage(): void {
    if (!this.exploreSelectionRead) {
      void this.restoreExploreSelection();
      return;
    }
    if (this.getActiveExploreSource() !== null) {
      this.exploreSourcesExpanded = false;
      this.exploreKindsExpanded = this.activeExploreKindIndex < 0 && this.hasExploreControls();
      if (!this.exploreKindsLoading && !this.exploreMessageIsError && this.activeExploreKindIndex >= 0 && this.explorePage === 0) {
        this.executeExplore(false);
      }
      return;
    }
    this.showExploreSourcePrompt();
  }

  private showExploreSourcePrompt(): void {
    this.exploreOffset = 0;
    this.exploreSourceUrl = '';
    this.exploreKinds = [];
    this.activeExploreKindIndex = -1;
    this.clearExploreBookSearch();
    this.exploreCategoryCache.clear();
    this.resetExploreResults();
    const sources: BookSource[] = this.getExploreSources();
    this.exploreSourcesExpanded = true;
    if (sources.length > 0) {
      this.exploreSourceName = '';
      this.exploreMessage = '请选择书源';
      this.exploreMessageIsError = false;
    } else {
      this.exploreSourceName = '没有可用书源';
      this.exploreMessage = '';
      this.exploreMessageIsError = false;
    }
  }

  private async restoreExploreSelection(): Promise<void> {
    const store = this.exploreSelectionStore;
    if (!this.sourceReady || !this.appPageVisible || this.exploreSourceUrl ||
      this.exploreSelectionRead || this.exploreSelectionLoading || store === null) return;
    this.exploreSelectionLoading = true;
    try {
      const saved = await (this.exploreSavedSelection ?? store.load().catch((): ExploreSelection | null => null));
      const cached = await this.exploreSavedFirstPage;
      if (!this.appPageVisible || this.exploreSourceUrl || this.exploreSelectionRead) return;
      const source = this.getExploreSources().find((item: BookSource) => item.bookSourceUrl === saved?.source);
      if (source === undefined || saved === null) {
        this.showExploreSourcePrompt();
        this.exploreSelectionRead = true;
        return;
      }
      const firstPage = matchingExploreFirstPage(cached, source, saved.title) ? cached : null;
      if (firstPage !== null && !this.exploreShowingSavedPage) {
        this.exploreSourcesExpanded = false;
        this.applySavedExplorePage(firstPage);
      }
      // Loading preferences is safe on any tab. Source rules only run on Discover.
      if (!this.enteringExplore() || !this.jsReady) return;
      const restoring = this.selectExploreSource(source, saved, false, firstPage);
      const requestId = this.exploreKindsRequestId;
      this.exploreSelectionRead = true;
      await restoring;
      if (this.enteringExplore() && requestId === this.exploreKindsRequestId &&
        this.activeExploreKindIndex >= 0 && this.explorePage === 0) {
        void this.executeExplore(false);
      }
    } finally {
      this.exploreSelectionLoading = false;
    }
  }

  private applySavedExplorePage(page: ExploreFirstPage): void {
    this.restoreExploreBooks(page.books, page.remotePage, page.hasMore);
    this.exploreShowingSavedPage = true;
  }

  private restoreExploreBooks(books: SearchBook[], remotePage: number, hasMore: boolean): void {
    this.exploreResults = collectNewSearchResults(this.exploreResultIdentities, books);
    this.exploreRemotePage = remotePage;
    this.exploreHasMore = hasMore;
    this.refreshExploreBookRows();
    this.showExplorePage(remotePage);
  }

  private saveExploreSelection(kind: ExploreKind | null): void {
    this.exploreSelectionRead = true;
    this.exploreSelectionStore?.save(this.exploreSourceUrl, kind).catch(() => {
      hilog.warn(LOG_DOMAIN, LOG_TAG, 'Could not save last explore selection.');
    });
  }

  private async selectExploreSource(source: BookSource, restoredSelection?: ExploreSelection, fetchResults: boolean = true,
    firstPage: ExploreFirstPage | null = null): Promise<void> {
    if (this.exploring || this.exploreActionRunning || !this.isExploreSourceAvailable(source)) {
      return;
    }
    if (restoredSelection === undefined && this.exploreSourceUrl === source.bookSourceUrl && this.exploreKinds.length > 0) {
      this.exploreSourcesExpanded = false;
      this.exploreKindsExpanded = this.activeExploreKindIndex < 0 && this.hasExploreControls();
      return;
    }
    this.cancelExploreTextTimers();
    this.clearExploreBookSearch();
    this.exploreCategoryCache.clear();
    this.pendingExploreRefreshUrl = '';
    const requestId: number = ++this.exploreKindsRequestId;
    this.exploreSourceUrl = source.bookSourceUrl;
    this.exploreSourceName = source.bookSourceName;
    this.exploreSourcesExpanded = false;
    this.exploreKindsExpanded = !restoredSelection?.title;
    if (restoredSelection === undefined) this.saveExploreSelection(null);
    this.exploreOffset = 0;
    this.exploreScroller.scrollEdge(Edge.Top);
    this.exploreKinds = [];
    this.exploreKindsLoading = true;
    this.activeExploreKindIndex = -1;
    this.resetExploreResults();
    if (firstPage !== null) {
      this.applySavedExplorePage(firstPage);
    } else {
      this.exploreMessage = '正在解析探索分类…';
      this.exploreMessageIsError = false;
    }
    try {
      const selection = this.exploreSelectionStore?.load(source.bookSourceUrl)
        .catch((): ExploreSelection | null => null);
      const kinds: ExploreKind[] = await this.exploreService.resolveKinds(source, this.evaluator);
      const saved = restoredSelection ?? await selection ?? null;
      if (requestId !== this.exploreKindsRequestId || this.exploreSourceUrl !== source.bookSourceUrl) {
        return;
      }
      this.exploreKinds = kinds;
      this.activeExploreKindIndex = restoredExploreKind(kinds, saved);
      this.exploreKindsExpanded = this.activeExploreKindIndex < 0 && this.hasExploreControls();
      if (firstPage !== null && this.getActiveExploreKind()?.url !== firstPage.address) this.resetExploreResults();
      if (!this.exploreShowingSavedPage) {
        this.exploreMessage = kinds.length > 0 ? '请选择下方分类开始加载' : '该书源没有可显示的分类';
        this.exploreMessageIsError = kinds.length === 0;
      }
    } catch (error) {
      if (requestId !== this.exploreKindsRequestId || this.exploreSourceUrl !== source.bookSourceUrl) {
        return;
      }
      const message: string = error instanceof Error ? error.message : JSON.stringify(error);
      this.exploreKinds = [];
      this.exploreMessage = `分类解析失败：${message}`;
      this.exploreMessageIsError = true;
    } finally {
      if (requestId === this.exploreKindsRequestId) {
        this.exploreKindsLoading = false;
      }
    }
    if (fetchResults && requestId === this.exploreKindsRequestId && this.currentPage === 'explore' &&
      this.activeExploreKindIndex >= 0) {
      await this.executeExplore(false);
    }
  }

  private async selectExploreKind(index: number, search: boolean = false): Promise<void> {
    const kind = this.exploreKinds[index];
    const unchanged = this.activeExploreKindIndex === index;
    if (kind === undefined || kind.type !== 'url' || !kind.url || this.exploreActionRunning ||
      this.exploreKindsLoading || (this.exploring && !unchanged)) return;

    this.exploreKindsExpanded = false;
    if (!unchanged) {
      this.clearExploreBookSearch();
      this.exploreScroller.scrollEdge(Edge.Top);
      this.activeExploreKindIndex = index;
      this.saveExploreSelection(kind);
      this.resetExploreResults();
      const key = this.exploreCategoryCacheKey(kind);
      const cached = this.exploreCategoryCache.get(key);
      this.exploreCategoryCache.delete(key);
      if (cached !== undefined && Date.now() - cached.savedAt <= EXPLORE_CATEGORY_CACHE_AGE_MS) {
        this.exploreCategoryCache.set(key, cached);
        this.restoreExploreBooks(cached.books, cached.remotePage, cached.hasMore);
        const source = this.getActiveExploreSource();
        if (source !== null && cached.books.length <= 80) this.saveExploreFirstPage(source, kind, cached);
      }
    }
    if (search) {
      this.exploreBookSearchOpen = true;
      this.exploreScroller.scrollEdge(Edge.Top);
    }
    if (this.explorePage === 0 && !this.exploring) await this.executeExplore(false);
  }

  private clearExploreBookSearch(): void {
    if (this.exploreBookSearchOpen) this.exploreBookQueryInput.stopEditing();
    this.exploreBookSearchOpen = false;
    this.exploreBookQuery = '';
  }

  private closeExploreBookSearch(): void {
    this.clearExploreBookSearch();
    this.refreshExploreBookRows();
  }

  private refreshExploreBookRows(): void {
    const books = filterLoadedExploreBooks(this.exploreResults, this.exploreBookQuery);
    this.exploreLastVisible = 0;
    this.exploreBookRows.replace(books);
    this.exploreVisibleBookCount = books.length;
  }

  /** FlexChildStyle.alignSelf：未识别字符串与上游一样回退 auto。 */
  private exploreAlignSelf(kind: ExploreKind): ItemAlign {
    switch (kind.style.layout_alignSelf) {
      case 'flex_start': return ItemAlign.Start;
      case 'flex_end': return ItemAlign.End;
      case 'center': return ItemAlign.Center;
      case 'baseline': return ItemAlign.Baseline;
      case 'stretch': return ItemAlign.Stretch;
      default: return ItemAlign.Auto;
    }
  }

  /** 上游 -1 表示 auto，其余数值按 Flexbox 百分比转换成 ArkUI flexBasis。 */
  private exploreFlexBasis(kind: ExploreKind): string {
    const basis: number = kind.style.layout_flexBasisPercent;
    // 避免 0.29 被二进制浮点展开成 28.999…%；有效精度远高于布局像素需要。
    const percent: number = Number((basis * 100).toFixed(10));
    return basis === -1 ? 'auto' : `${percent}%`;
  }

  /** URL／按钮／开关默认居中；文本默认左对齐，与上游 gravity 分支一致。 */
  private exploreContentAlign(kind: ExploreKind): TextAlign {
    if (kind.style.layout_justifySelf === 'flex_start') return TextAlign.Start;
    if (kind.style.layout_justifySelf === 'flex_end') return TextAlign.End;
    return TextAlign.Center;
  }

  private exploreInputAlign(kind: ExploreKind): TextAlign {
    if (kind.style.layout_justifySelf === 'center') return TextAlign.Center;
    if (kind.style.layout_justifySelf === 'flex_end') return TextAlign.End;
    return TextAlign.Start;
  }

  private exploreSelectJustify(kind: ExploreKind): FlexAlign {
    if (kind.style.layout_justifySelf === 'flex_start') return FlexAlign.Start;
    if (kind.style.layout_justifySelf === 'flex_end') return FlexAlign.End;
    return FlexAlign.Center;
  }

  /** 上游 toggle 的自定义 right 只交换值和标题的位置，不改变其他对齐分支。 */
  private exploreToggleText(kind: ExploreKind): string {
    const source: BookSource | null = this.getActiveExploreSource();
    if (source === null) return kind.displayTitle;
    const value: string = this.exploreService.getInfoValue(source, kind.title);
    return kind.style.layout_justifySelf === 'right' ? kind.displayTitle + value : value + kind.displayTitle;
  }

  private cancelExploreTextTimers(): void {
    this.exploreTextTimers.forEach((timer: number) => clearTimeout(timer));
    this.exploreTextTimers.clear();
  }

  /** 上游文本控件 600 ms 防抖；定时器携带书源和标题，切换来源后旧动作不能误执行。 */
  private changeExploreText(index: number, value: string): void {
    if (index < 0 || index >= this.exploreKinds.length) return;
    const source: BookSource | null = this.getActiveExploreSource();
    const kind: ExploreKind = this.exploreKinds[index];
    if (source === null || kind.type !== 'text') return;
    const previous: string = this.exploreService.getInfoValue(source, kind.title);
    if (previous === value) return;
    this.exploreService.setInfoValue(source, kind.title, value);
    this.exploreInfoVersion++;
    if (kind.action.trim().length === 0) return;
    const timerKey: string = `${source.bookSourceUrl}|${kind.title}`;
    const oldTimer: number | undefined = this.exploreTextTimers.get(timerKey);
    if (oldTimer !== undefined) clearTimeout(oldTimer);
    const timer: number = setTimeout(() => {
      this.exploreTextTimers.delete(timerKey);
      if (this.exploreSourceUrl === source.bookSourceUrl && index < this.exploreKinds.length &&
        this.exploreKinds[index].title === kind.title && this.exploreKinds[index].type === 'text' &&
        this.exploreService.getInfoValue(source, kind.title) === value) {
        this.executeExploreAction(index);
      }
    }, 600);
    this.exploreTextTimers.set(timerKey, timer);
  }

  private cycleExploreToggle(index: number): void {
    if (index < 0 || index >= this.exploreKinds.length || this.exploreActionRunning) return;
    const source: BookSource | null = this.getActiveExploreSource();
    const kind: ExploreKind = this.exploreKinds[index];
    if (source === null || kind.type !== 'toggle') return;
    this.exploreService.cycleToggle(source, kind);
    this.exploreInfoVersion++;
    if (kind.action.trim().length > 0) this.executeExploreAction(index);
  }

  private selectExploreOption(index: number, optionIndex: number): void {
    if (index < 0 || index >= this.exploreKinds.length || this.exploreActionRunning) return;
    const source: BookSource | null = this.getActiveExploreSource();
    const kind: ExploreKind = this.exploreKinds[index];
    if (source === null || kind.type !== 'select') return;
    if (this.exploreService.getInfoValue(source, kind.title) === this.exploreService.getOptions(kind)[optionIndex]) return;
    this.exploreService.selectOption(source, kind, optionIndex);
    this.exploreInfoVersion++;
    if (kind.action.trim().length > 0) this.executeExploreAction(index);
  }

  /** 控件动作完成后消费一次刷新事件，确保 Cookie、源变量和 infoMap 已经持久化。 */
  private async executeExploreAction(index: number): Promise<void> {
    if (this.exploring || this.exploreActionRunning || this.exploreKindsLoading || !this.jsReady ||
      index < 0 || index >= this.exploreKinds.length) {
      return;
    }
    const source: BookSource | null = this.getActiveExploreSource();
    const kind: ExploreKind = this.exploreKinds[index];
    if (source === null || ['button', 'text', 'toggle', 'select'].indexOf(kind.type) < 0 ||
      kind.action.trim().length === 0) {
      return;
    }
    this.pendingExploreRefreshUrl = '';
    this.exploreCategoryCache.clear();
    this.exploreActionRunning = true;
    this.exploreMessage = `正在执行“${kind.title}”…`;
    this.exploreMessageIsError = false;
    let actionFailed: boolean = false;
    let actionMessage: string = '';
    try {
      await this.exploreService.executeAction(source, kind, this.evaluator);
      this.exploreMessage = `“${kind.title}”执行完成`;
    } catch (error) {
      actionFailed = true;
      actionMessage = error instanceof Error ? error.message : JSON.stringify(error);
    } finally {
      this.exploreInfoVersion++;
      this.exploreActionRunning = false;
      const shouldRefresh: boolean = this.pendingExploreRefreshUrl === source.bookSourceUrl;
      this.pendingExploreRefreshUrl = '';
      if (shouldRefresh && this.exploreSourceUrl === source.bookSourceUrl) {
        await this.refreshExploreKinds(source);
      }
      if (actionFailed) {
        this.exploreMessage = `“${kind.title}”执行失败：${actionMessage}`;
        this.exploreMessageIsError = true;
      }
    }
  }

  /** 对齐上游 refreshExplore：只重解析分类，不重取或清空已经打开的分类书籍结果。 */
  private async refreshExploreKinds(source: BookSource): Promise<void> {
    if (this.exploring || this.exploreKindsLoading || this.currentPage !== 'explore' ||
      this.exploreSourceUrl !== source.bookSourceUrl) {
      return;
    }
    const previousKind: ExploreKind | null = this.getActiveExploreKind();
    const requestId: number = ++this.exploreKindsRequestId;
    this.exploreKindsLoading = true;
    this.exploreMessage = '正在刷新探索分类…';
    this.exploreMessageIsError = false;
    try {
      const kinds: ExploreKind[] = await this.exploreService.resolveKinds(source, this.evaluator);
      if (requestId !== this.exploreKindsRequestId || this.exploreSourceUrl !== source.bookSourceUrl) {
        return;
      }
      this.exploreKinds = kinds;
      this.activeExploreKindIndex = -1;
      if (previousKind !== null) {
        for (let index = 0; index < kinds.length; index++) {
          if (kinds[index].title === previousKind.title && kinds[index].url === previousKind.url &&
            kinds[index].type === previousKind.type) {
            this.activeExploreKindIndex = index;
            break;
          }
        }
      }
      this.exploreMessage = kinds.length > 0 ? '探索分类已刷新；原书籍结果保持不变' : '刷新后没有可显示的分类';
      this.exploreMessageIsError = kinds.length === 0;
    } catch (error) {
      if (requestId !== this.exploreKindsRequestId || this.exploreSourceUrl !== source.bookSourceUrl) {
        return;
      }
      const message: string = error instanceof Error ? error.message : JSON.stringify(error);
      // 保留旧分类和选中项，避免一次失败让可用界面全部消失。
      this.exploreMessage = `探索分类刷新失败：${message}`;
      this.exploreMessageIsError = true;
    } finally {
      if (requestId === this.exploreKindsRequestId) {
        this.exploreKindsLoading = false;
      }
    }
  }

  private async loadMoreExploreResults(): Promise<void> {
    await this.executeExplore(true);
  }

  /** 旧书架可能保存过未求值的书源标签，展示时不要再把表达式当作作者数据。 */
  private visibleSourceKind(value?: string): string {
    return (value ?? '').split(/\r?\n/).filter((line: string): boolean =>
      !/\{\{\s*(?:java\s*\.|\$[.\[])/.test(line)).join('\n').trim();
  }

  private visibleExploreKinds(): number[] {
    const indices: number[] = [];
    this.exploreKinds.forEach((kind: ExploreKind, index: number) => {
      if (kind.type === 'url' && kind.url.length > 0) indices.push(index);
    });
    return indices;
  }

  private hasExploreControls(): boolean {
    return this.exploreKinds.some((kind: ExploreKind): boolean => kind.type !== 'url' || !kind.url);
  }

  private canAdvanceExplore(): boolean {
    return this.exploreHasMore;
  }

  private loadExploreNearEnd(atEnd: boolean = false): void {
    // Item zero contains the source and category controls.
    const count = this.exploreBookRows.totalCount();
    if (this.currentPage === 'explore' && this.explorePage > 0 && this.canAdvanceExplore() &&
      !this.exploring && !this.exploreKindsLoading && !this.exploreActionRunning && !this.exploreMessageIsError &&
      !this.exploreBookQuery.trim() && this.getActiveExploreKind() !== null &&
      (atEnd || (count > 0 && this.exploreLastVisible >= Math.max(1, count - 2)))) {
      void this.loadMoreExploreResults();
    }
  }

  private showExplorePage(page: number): void {
    this.explorePage = page;
    this.exploreMessage = '';
    this.exploreMessageIsError = false;
  }

  private exploreCategoryCacheKey(kind: ExploreKind): string {
    return `${kind.title}\n${kind.url}`;
  }

  private rememberExploreCategory(kind: ExploreKind, entry: ExploreCategoryCacheEntry): void {
    if (entry.books.length > EXPLORE_CATEGORY_CACHE_BOOKS) return;
    const key = this.exploreCategoryCacheKey(kind);
    this.exploreCategoryCache.delete(key);
    if (this.exploreCategoryCache.size >= EXPLORE_CATEGORY_CACHE_SIZE) {
      const oldest = this.exploreCategoryCache.keys().next().value as string | undefined;
      if (oldest !== undefined) this.exploreCategoryCache.delete(oldest);
    }
    this.exploreCategoryCache.set(key, entry);
  }

  private saveExploreFirstPage(source: BookSource, kind: ExploreKind, entry: ExploreCategoryCacheEntry): void {
    this.exploreSelectionStore?.saveFirstPage({ source: source.bookSourceUrl, title: kind.title,
      rule: exploreFirstPageRule(source), address: kind.url, savedAt: entry.savedAt,
      books: entry.books, remotePage: entry.remotePage, hasMore: entry.hasMore }).catch(() => {});
  }

  /** Render each upstream page as soon as it arrives, including short first pages. */
  private async executeExplore(loadMore: boolean): Promise<void> {
    if (this.exploring || !this.jsReady || !this.appPageVisible || (loadMore && !this.canAdvanceExplore())) return;
    const source = this.getActiveExploreSource();
    const kind = this.getActiveExploreKind();
    if (source === null || kind === null || !kind.url) {
      this.exploreMessage = '请选择有效的书源和分类';
      this.exploreMessageIsError = true;
      return;
    }
    const requestId = this.exploreKindsRequestId;
    const batch = bookViewportBatch(Math.max(0, this.exploreViewportHeight - 120), 148);
    this.exploring = true;
    this.exploreMessageIsError = false;
    if (!loadMore) this.exploreMessage = '';
    try {
      let remaining = batch;
      do {
        const pending = this.exploreBookCursor;
        const remotePage = pending !== null ? this.exploreRemotePage : this.exploreRemotePage + 1;
        let received: SourceBookCursor | null = pending;
        const books = pending !== null ? await this.exploreService.resume(source, pending, remaining) :
          await this.exploreService.explore(source, kind, remotePage, remaining, (cursor: SourceBookCursor) => {
            received = cursor;
          });
        if (requestId !== this.exploreKindsRequestId || !this.appPageVisible) return;
        const added = collectNewSearchResults(this.exploreResultIdentities, books);
        const cursor = received as SourceBookCursor | null;
        this.exploreBookCursor = cursor?.hasMore() ? cursor : null;
        this.exploreRemotePage = remotePage;
        this.explorePageHasBooks = books.length > 0 || (pending !== null && this.explorePageHasBooks);
        this.explorePageHasNewBooks = added.length > 0 || (pending !== null && this.explorePageHasNewBooks);
        if (this.exploreBookCursor === null) {
          // Some upstream lists overlap by a full page. Stop on empty pages or sustained repetition.
          this.exploreRepeatedPages = this.explorePageHasNewBooks ? 0 : this.exploreRepeatedPages + 1;
        }
        this.exploreHasMore = this.exploreBookCursor !== null ||
          (this.explorePageHasBooks && this.exploreRepeatedPages <= EXPLORE_MAX_REPEATED_PAGES &&
            searchUrlSupportsPaging(kind.url, remotePage));
        if (added.length > 0) {
          this.exploreResults = this.exploreResults.concat(added);
          this.exploreBookRows.append(filterLoadedExploreBooks(added, this.exploreBookQuery));
          this.exploreVisibleBookCount = this.exploreBookRows.totalCount();
          this.showExplorePage(remotePage);
        }
        remaining -= added.length;
      } while (remaining > 0 && this.exploreHasMore && this.currentPage === 'explore' && !this.exploreBookQuery.trim());

      if (this.exploreResults.length === 0 && !this.exploreHasMore) {
        this.exploreMessage = '该分类没有解析到书籍';
      }
      // Only cache completed source pages. A live cursor may still contain items from the same response.
      if (this.exploreResults.length > 0 && this.exploreBookCursor === null) {
        const entry: ExploreCategoryCacheEntry = { books: this.exploreResults, remotePage: this.exploreRemotePage,
          hasMore: this.exploreHasMore, savedAt: Date.now() };
        this.rememberExploreCategory(kind, entry);
        if (!loadMore) this.saveExploreFirstPage(source, kind, entry);
      }
    } catch (error) {
      if (requestId !== this.exploreKindsRequestId || !this.appPageVisible) return;
      const message = error instanceof Error ? error.message : JSON.stringify(error);
      this.exploreMessage = `${loadMore ? '继续加载失败' : '分类加载失败'}：${message}`;
      this.exploreMessageIsError = true;
      hilog.error(LOG_DOMAIN, LOG_TAG, 'Explore request failed');
    } finally {
      this.exploring = false;
    }
  }

  private mergeShelfProgress(book: Book): Book {
    const saved: Book | null = this.findShelfBook(book);
    return saved === null ? book : this.mergeReadingProgress(book, saved);
  }

  private mergeReadingProgress(book: Book, saved: Book): Book {
    const merged: Book = copyBook(book);
    merged.customCoverUrl = saved.customCoverUrl ?? book.customCoverUrl;
    merged.coverUrl = book.coverUrl || saved.coverUrl;
    merged.kind = book.kind || saved.kind;
    merged.rating = book.rating || saved.rating;
    merged.customTag = saved.customTag ?? book.customTag;
    merged.totalChapterNum = saved.totalChapterNum;
    merged.durChapterTitle = saved.durChapterTitle;
    merged.durChapterTocTitle = saved.durChapterTocTitle;
    merged.durChapterIndex = saved.durChapterIndex;
    merged.durVolumeIndex = saved.durVolumeIndex;
    merged.chapterInVolumeIndex = saved.chapterInVolumeIndex;
    merged.durChapterPos = saved.durChapterPos;
    merged.durChapterTextOffset = saved.durChapterTextOffset;
    merged.durChapterPageMode = saved.durChapterPageMode;
    merged.durChapterMixedPosition = saved.durChapterMixedPosition;
    merged.durChapterTime = saved.durChapterTime;
    merged.webChapterIndex = saved.webChapterIndex;
    merged.webChapterPosition = saved.webChapterPosition;
    merged.cacheDir = saved.cacheDir;
    merged.cachedChapterCount = saved.cachedChapterCount;
    merged.useReplaceRule = saved.useReplaceRule;
    return merged;
  }

  /** 搜索与探索共用详情；returnPage 保证返回时回到产生该结果的页面。 */
  private async openBook(searchBook: SearchBook, returnPage: string = 'search'): Promise<void> {
    if (this.downloading) {
      this.setError('正在下载章节，请等待完成后再打开其他书籍');
      return;
    }
    const source: BookSource | null = this.findSourceByOrigin(searchBook.origin);
    if (source === null || !this.jsReady) {
      this.setError('书源或规则环境尚未就绪');
      return;
    }
    this.contentRequestId++;
    this.readingSource = null;
    this.fullTextSourceName = '';
    this.detailReturnPage = returnPage;
    this.currentPage = 'detail';
    const request = this.contentRequestId;
    this.detailBook = this.mergeShelfProgress(createBookFromSearch(searchBook));
    this.detailLoading = true;
    this.detailError = '';
    this.chapters = [];
    this.tocError = '';
    this.tocAttempted = false;
    try {
      const seed = this.detailBook;
      const recentLookup = seed !== null && !this.isOnShelf(seed) ?
        this.recentStore().find(seed).catch(() => null) : Promise.resolve(null);
      const loadedBook = await this.infoService.getBookInfo(source, searchBook, true);
      const recent = await recentLookup;
      if (request !== this.contentRequestId || this.currentPage !== 'detail') return;
      this.detailBook = this.isOnShelf(loadedBook) || recent === null ? this.mergeShelfProgress(loadedBook) :
        this.mergeReadingProgress(loadedBook, recent.book);
      hilog.info(LOG_DOMAIN, LOG_TAG, 'Book info loaded');
    } catch (error) {
      const message: string = error instanceof Error ? error.message : JSON.stringify(error);
      if (request === this.contentRequestId && this.currentPage === 'detail') {
        this.detailError = `详情加载失败：${message}`;
        const fallback = this.detailBook;
        if (fallback !== null && !this.isOnShelf(fallback)) {
          const recent = await this.recentStore().find(fallback).catch(() => null);
          if (recent !== null && request === this.contentRequestId && this.currentPage === 'detail') {
            this.detailBook = this.mergeReadingProgress(fallback, recent.book);
          }
        }
      }
    } finally {
      if (request === this.contentRequestId) this.detailLoading = false;
    }
  }

  private availableSwitchSources(): BookSource[] {
    const origin = this.detailBook?.origin;
    return this.importedSources.filter((source: BookSource): boolean => source.bookSourceUrl !== origin && source.enabled &&
      !!source.searchUrl && !!source.ruleSearch && !!source.ruleToc && !!source.ruleContent?.content &&
      !declaredChapterMedia(source.bookSourceType));
  }

  private resetSourceSwitch(): void {
    this.switchBusy = false;
    this.switchMessage = '';
    this.switchResults = [];
    this.switchBook = null;
    this.switchChapters = [];
    this.switchChapter = null;
    this.switchPreview = null;
    this.switchChapterFilter = '';
    this.switchChapterLimit = 20;
  }

  private canSwitchReaderSource(): boolean {
    const book = this.detailBook;
    return book !== null && !this.isLocalBook(book) && this.chapterMedia === null &&
      !this.contentLoading && !this.downloading && this.isBookOnShelf(book);
  }

  private openSourceSwitch(): void {
    if (this.currentPage === 'reader' && !this.canSwitchReaderSource()) return;
    this.switchFromReader = this.currentPage === 'reader';
    if (this.switchFromReader) this.saveCurrentReadingPosition();
    this.resetSourceSwitch();
    this.switchSourceIndex = 0;
    this.currentPage = 'sourceSwitch';
  }

  private async searchSwitchSource(): Promise<void> {
    const original = this.detailBook;
    const source = this.availableSwitchSources()[this.switchSourceIndex];
    if (original === null || source === undefined || this.switchBusy || !this.jsReady) return;
    this.resetSourceSwitch();
    this.switchBusy = true;
    const sequence = ++this.switchSequence;
    try {
      const books = await this.searchService.search(source, original.name);
      if (sequence !== this.switchSequence) return;
      this.switchResults = books.filter((book: SearchBook): boolean =>
        sourceSwitchMatches(original.name, original.author, book.name, book.author)).slice(0, 30);
      if (this.switchResults.length === 0) this.switchMessage = '这个书源没有返回匹配的书籍';
    } catch (_) {
      if (sequence === this.switchSequence) this.switchMessage = '目标书源搜索失败，请重试或选择其他书源';
    } finally {
      if (sequence === this.switchSequence) this.switchBusy = false;
    }
  }

  private async loadSwitchChapters(result: SearchBook): Promise<void> {
    const original = this.detailBook;
    const source = this.findSourceByOrigin(result.origin);
    if (original === null || source === null || this.switchBusy) return;
    this.switchBook = null;
    this.switchChapters = [];
    this.switchChapter = null;
    this.switchPreview = null;
    this.switchChapterFilter = '';
    this.switchChapterLimit = 20;
    this.switchMessage = '';
    this.switchBusy = true;
    const sequence = ++this.switchSequence;
    try {
      const book = await this.infoService.getBookInfo(source, result);
      if (sequence !== this.switchSequence) return;
      if (declaredChapterMedia(book.type) || !sourceSwitchMatches(original.name, original.author, book.name, book.author)) {
        throw new Error('详情中的书名、作者或正文类型与原书不匹配');
      }
      if (this.findShelfBook(book) !== null) throw new Error('目标书籍已在书架，两份进度均保留');
      const chapters = await this.tocService.getChapterList(source, book, undefined, true);
      if (sequence !== this.switchSequence) return;
      if (!chapters.some((chapter: BookChapter): boolean => !chapter.isVolume)) throw new Error('新书源没有正文章节');
      this.switchBook = book;
      this.switchChapters = chapters;
      this.switchChapter = suggestSourceSwitchChapter(original, chapters);
      if (this.switchChapter === null) this.switchMessage = '请选择与原阅读进度对应的章节';
    } catch (error) {
      if (sequence === this.switchSequence) {
        this.switchMessage = error instanceof Error ? error.message : '目标书源目录加载失败';
      }
    } finally {
      if (sequence === this.switchSequence) this.switchBusy = false;
    }
  }

  private visibleSwitchChapters(): BookChapter[] {
    const query = this.switchChapterFilter.trim().toLowerCase();
    return this.switchChapters.filter((chapter: BookChapter): boolean => !chapter.isVolume &&
      (!query || chapter.title.toLowerCase().includes(query) || String(chapter.index + 1) === query));
  }

  private async previewSwitchChapter(): Promise<void> {
    const book = this.switchBook;
    const chapter = this.switchChapter;
    if (book === null || chapter === null || this.switchBusy) return;
    const source = this.findSourceByOrigin(book.origin);
    if (source === null) return;
    this.switchBusy = true;
    this.switchPreview = null;
    this.switchMessage = '';
    const sequence = ++this.switchSequence;
    try {
      const preview = await this.contentService.getChapterContent(source, book, chapter, this.switchChapters);
      if (sequence !== this.switchSequence) return;
      if (!preview.text.trim() || preview.media !== undefined) throw new Error('新书源未返回可预览的文字正文');
      this.switchPreview = preview;
    } catch (error) {
      if (sequence === this.switchSequence) this.switchMessage = error instanceof Error ? error.message : '正文预览失败';
    } finally {
      if (sequence === this.switchSequence) this.switchBusy = false;
    }
  }

  private async confirmSourceSwitch(): Promise<void> {
    const original = this.detailBook;
    const book = this.switchBook;
    const chapter = this.switchChapter;
    const preview = this.switchPreview;
    if (original === null || book === null || chapter === null || preview === null || this.switchBusy) return;
    const source = this.findSourceByOrigin(book.origin);
    if (source === null || !source.enabled) {
      this.switchMessage = '目标书源已停用，请选择其他书源';
      return;
    }
    this.switchBusy = true;
    this.switchCommitting = true;
    try {
      const next = stageSourceSwitch(this.shelfBooks, original, book, this.switchChapters, chapter);
      const saved = next.find((item: Book): boolean => isSameBook(item, book));
      if (saved === undefined) return;
      if (!await this.saveShelfBooks(next, '')) {
        this.switchMessage = this.shelfMessage || '书架暂不可用，请稍后重试';
        return;
      }
      this.detailBook = copyBook(saved);
      this.readingSource = source;
      this.fullTextSourceName = source.bookSourceName;
      this.chapters = this.switchChapters;
      this.tocError = '';
      this.tocAttempted = true;
      this.cachedChapterIndexes = [];
      this.manualCachedChapterIndexes = [];
      this.currentChapter = null;
      this.contentRequestId++;
      this.resetSourceSwitch();
      this.switchFromReader = false;
      await this.openChapter(chapter, false, preview);
    } catch (error) {
      this.switchMessage = error instanceof Error ? error.message : '换源保存失败';
    } finally {
      this.switchCommitting = false;
      this.switchBusy = false;
    }
  }

  /** 书架入口明确区分 detail、toc、reader，避免点击书籍信息时因已有进度跳入正文。 */
  private async openSavedBook(book: Book, destination: string = 'reader', returnPage: string = 'shelf'): Promise<void> {
    if (this.downloading) {
      this.shelfMessage = '正在下载章节，请等待完成后再打开其他书籍';
      this.shelfMessageIsError = true;
      return;
    }
    this.contentRequestId++;
    const request = this.contentRequestId;
    const originPage = this.currentPage;
    let saved = this.findShelfBook(book);
    if (saved === null) {
      // Temporary books may have a newer position in the recent-reading store.
      await this.readerProgressWrite;
      if (this.shelfSaving) await this.shelfWrite;
      if (request !== this.contentRequestId || originPage !== this.currentPage) return;
      const recent = await this.recentStore().find(book).catch(() => null);
      if (request !== this.contentRequestId || originPage !== this.currentPage) return;
      saved = this.findShelfBook(book) ?? recent?.book ?? book;
    }
    const pending = this.pendingReaderProgress.get(shelfBookKey(saved));
    if (pending !== undefined && pending.durChapterTime >= saved.durChapterTime) saved = pending;
    this.readerOpenedFromDetail = false;
    this.readingSource = null;
    this.fullTextSourceName = '';
    this.detailReturnPage = returnPage;
    if (destination !== 'reader') this.currentPage = 'detail';
    this.detailBook = copyBook(saved);
    this.detailLoading = false;
    this.detailError = '';
    this.chapters = [];
    this.currentChapter = null;
    this.chapterContent = '';
    this.contentParagraphs = [];
    this.tocError = '';
    this.tocAttempted = false;
    if (destination === 'toc') {
      await this.openBookToc();
    } else if (destination === 'reader') {
      // 有进度时恢复最近章节；未读书籍的 durChapterIndex 默认为 0，从第 1 章开始。
      await this.continueBookReading(saved);
    }
  }

  /** 书架和详情共用继续阅读逻辑：只加载当前书籍的目录，并恢复最近章节。 */
  private async continueBookReading(book: Book): Promise<void> {
    if (this.downloading || (this.currentPage === 'reader' && this.tocLoading)) return;
    const isLocal = this.isLocalBook(book);
    this.readerOpeningBook = true;
    this.currentChapter = null;
    this.contentTitle = book.name;
    this.readerMediaKind = isLocal ? '' : declaredChapterMedia(book.type) ||
      declaredChapterMedia(this.getFullTextSource(book)?.bookSourceType ?? 0);
    this.readerAudioKey = '';
    this.chapterMedia = null;
    this.visualChapter = null;
    this.epubJobs = [];
    this.chapterContent = '';
    this.contentParagraphs = [];
    this.clearReaderPages();
    this.readerScrollPercent = 0;
    this.contentError = '';
    this.contentLoading = false;
    const loading = this.openBookToc(false, false, true);
    const request = this.contentRequestId;
    this.watchReaderLoad(request);
    try {
      await loading;
    } catch (error) {
      if (request === this.contentRequestId && this.currentPage === 'reader') {
        this.tocLoading = false;
        const message = error instanceof Error ? error.message : String(error);
        this.tocError = `目录加载失败：${message}`;
      }
      return;
    } finally {
      this.finishReaderLoad(request);
    }
    if (request !== this.contentRequestId || this.currentPage !== 'reader' || this.detailBook === null ||
      !isSameBook(this.detailBook, book) || this.tocError.length > 0) return;
    const matchedIndex = isLocal ? -1 : findSavedChapterIndex(book, this.chapters);
    const savedIndex: number = matchedIndex >= 0 ? matchedIndex :
      Math.max(0, Math.min(book.durChapterIndex, this.chapters.length - 1));
    let chapterIndex: number = this.findReadableChapterIndex(savedIndex, 1);
    if (chapterIndex < 0) chapterIndex = this.findReadableChapterIndex(savedIndex, -1);
    if (chapterIndex < 0) {
      this.tocError = '目录没有可阅读的章节';
      return;
    }
    this.readerOpeningBook = false;
    await this.openChapter(this.chapters[chapterIndex]);
  }

  private retryReaderBook(): void {
    if (this.currentPage === 'reader' && this.readerOpeningBook && !this.tocLoading && this.detailBook !== null) {
      this.continueBookReading(this.detailBook).catch(() => {});
    }
  }

  /** 分卷仅作为目录分组；继续阅读和前后翻章都必须找到真正的正文章节。 */
  private findReadableChapterIndex(start: number, direction: number): number {
    let index: number = start;
    while (index >= 0 && index < this.chapters.length) {
      if (!this.chapters[index].isVolume) {
        return index;
      }
      index += direction;
    }
    return -1;
  }

  private hasReadableChapter(start: number, direction: number): boolean {
    return this.findReadableChapterIndex(start, direction) >= 0;
  }

  private chapterCacheLabel(chapter: BookChapter): string {
    if (chapter.isVolume) {
      return '';
    }
    if (this.detailBook !== null && this.isLocalBook(this.detailBook)) {
      return '本地';
    }
    if (this.manualCachedChapterIndexes.includes(chapter.index)) return '已下载';
    return this.cachedChapterIndexes.includes(chapter.index) ? '自动缓存' : '未缓存';
  }

  private canReadFromDetail(book: Book): boolean {
    return this.shelfReady && !this.shelfSaving && !this.downloading && !this.detailLoading &&
      this.canOpenBookToc(book);
  }

  /** 详情的两个阅读按钮共用目录加载和进度恢复，保留原返回页面。 */
  private async continueReadingFromDetail(): Promise<void> {
    if (this.readerDetailOpen) {
      this.closeReaderBookDetail();
      return;
    }
    const book: Book | null = this.detailBook;
    if (this.currentPage !== 'detail' || book === null || !this.canReadFromDetail(book)) {
      return;
    }
    this.readerOpenedFromDetail = true;
    await this.continueBookReading(book);
  }

  private getFullTextSource(book: Book): BookSource | null {
    if (!/^(?:https?:\/\/|data:)/i.test(book.tocUrl)) return null;
    return this.findImportedSource(book.origin);
  }

  private canOpenBookToc(book: Book): boolean {
    return this.isLocalBook(book) || this.getFullTextSource(book) !== null ||
      this.getChapterCacheService().hasReadableToc(copyBook(book));
  }

  private canRefreshBookCatalog(): boolean {
    const book = this.detailBook;
    return book !== null && !this.detailLoading && !this.bookCatalogRefreshing && !this.tocLoading &&
      !this.readerContentPending() && !this.downloading &&
      (this.isLocalBook(book) || (this.jsReady && this.findImportedSource(book.origin, true) !== null));
  }

  private cancelBookCatalogRefresh(): void {
    const pending = this.bookCatalogRequest;
    if (pending === null) return;
    this.bookCatalogRequest = null;
    pending.cancel();
    this.bookCatalogRefreshing = false;
  }

  /** Refresh in place. A directory request must never reset the active reader or its progress. */
  private async refreshVisibleBookCatalog(refreshDetails: boolean): Promise<void> {
    const original = this.detailBook;
    if (original === null || !this.canRefreshBookCatalog()) return;
    const page = this.currentPage;
    const request = this.contentRequestId;
    const cancellation = new SourceRequestCancellation();
    const isCurrent = (): boolean => this.bookCatalogRequest === cancellation &&
      this.currentPage === page && this.contentRequestId === request &&
      this.detailBook !== null && isSameBook(this.detailBook, original);
    this.bookCatalogRequest = cancellation;
    this.bookCatalogRefreshing = true;
    this.bookCatalogRefreshError = '';
    try {
      const draft = copyBook(original);
      let chapters: BookChapter[];
      let epubEntries: EpubTocEntry[] | null = null;
      let publication: EpubPublication | null = null;
      if (LocalEpubService.isEpubBook(draft)) {
        const service = this.getLocalEpubService();
        chapters = await service.getChapterList(draft);
        publication = service.openPublication(draft, chapters);
        epubEntries = publication.navigation.length > 0 ? publication.navigation :
          chapters.map((chapter: BookChapter): EpubTocEntry => ({ title: chapter.title, spineIndex: chapter.index, url: chapter.url }));
      } else if (WebBookStore.isWebBook(draft)) {
        chapters = await this.getWebBookStore().getChapterList(draft);
      } else if (this.isLocalBook(draft)) {
        chapters = await this.getLocalBookService().getChapterList(draft);
      } else {
        const source = this.findImportedSource(draft.origin, true);
        if (source === null || !this.jsReady) throw new Error('书源尚未就绪');
        if (source.ruleBookInfo !== undefined && (refreshDetails || this.canRefreshTocAddress(draft))) {
          await this.infoService.refreshBookInfo(source, draft, undefined, true, cancellation);
          if (!isCurrent()) return;
        }
        chapters = await this.tocService.getChapterList(source, draft, draft.tocUrl, draft.infoHtml !== undefined, true, cancellation);
      }
      if (!isCurrent()) return;
      if (!chapters.some((chapter: BookChapter): boolean => !chapter.isVolume)) throw new Error('未取得可阅读的目录');
      const activeChapter = page === 'reader' ? this.currentChapter : null;
      const refreshedChapter = activeChapter === null ? undefined :
        chapters.find((chapter: BookChapter): boolean => !chapter.isVolume && chapter.url === activeChapter.url);
      if (activeChapter !== null && refreshedChapter === undefined) {
        throw new Error('新目录中找不到正在阅读的章节，已保留当前目录');
      }
      const current = this.detailBook;
      if (current === null) return;
      const updated = mergeShelfCatalog(current, draft, chapters);
      if (refreshedChapter !== undefined) {
        updated.durChapterIndex = refreshedChapter.index;
        updated.durChapterTocTitle = this.isLocalBook(updated) ? undefined : refreshedChapter.title;
      }
      if (!this.isLocalBook(updated)) {
        try {
          const cache = this.getChapterCacheService();
          updated.cacheDir = cache.prepareCache(updated);
          cache.saveToc(updated, chapters);
        } catch (_) {
          this.bookCatalogRefreshError = '目录已更新，保存离线目录失败';
        }
      }
      if (page === 'reader') this.cancelChapterPrefetch();
      this.chapters = chapters;
      if (epubEntries !== null) {
        this.epubPublication = publication;
        this.epubToc = epubEntries;
      }
      if (refreshedChapter !== undefined) this.currentChapter = refreshedChapter;
      this.detailBook = updated;
      await this.saveBookProgress(updated);
      if (isCurrent() && !this.bookCatalogRefreshError) {
        this.showOperationNotice(refreshDetails ? '书籍信息和目录已刷新' : '目录已刷新');
      }
    } catch (error) {
      if (isCurrent()) {
        const message = error instanceof Error ? error.message : String(error);
        this.bookCatalogRefreshError = `${refreshDetails ? '刷新书籍失败' : '刷新目录失败'}：${message}`;
      }
    } finally {
      if (this.bookCatalogRequest === cancellation) {
        this.bookCatalogRequest = null;
        this.bookCatalogRefreshing = false;
      }
    }
  }

  @Builder
  private buildReaderCatalogHeader(showClose: boolean) {
    Row({ space: 4 }) {
      Button(`目录 · ${this.isEpubReader() ? this.epubToc.length : this.chapters.length}`,
        { buttonStyle: ButtonStyleMode.TEXTUAL })
        .layoutWeight(1).height(44).padding(0).align(Alignment.Start)
        .fontSize(18).fontWeight(FontWeight.Medium).fontColor(this.readerMenuPalette().text)
        .accessibilityText('目录，定位到当前章节').enabled(this.currentChapter !== null)
        .onClick(() => this.jumpToCurrentReaderChapter())
      if (showClose) {
        Button('收起', { buttonStyle: ButtonStyleMode.TEXTUAL }).constraintSize({ minHeight: 44 })
          .fontColor(this.readerMenuPalette().text).accessibilityText('收起目录')
          .onClick(() => this.openReaderImmersivePanel('toc'))
      }
      Stack() {
        if (this.bookCatalogRefreshing) {
          LoadingProgress().width(20).height(20).color(this.readerAccentColor()).accessibilityText('正在刷新目录')
        } else {
          ReaderActionButton({ icon: 'refresh', label: '刷新目录', dark: this.readerToolbarDark(),
            palette: this.readerControlPalette(), available: this.canRefreshBookCatalog(),
            action: (): void => { void this.refreshVisibleBookCatalog(false); } })
        }
      }.width(44).height(44)
    }.width('100%')
    if (this.bookCatalogRefreshError) {
      Text(this.bookCatalogRefreshError).width('100%').fontSize(13).fontColor(this.readerMenuPalette().text)
    }
  }

  private canRefreshTocAddress(book: Book): boolean {
    return !this.isLocalBook(book) && !!this.findSourceByOrigin(book.origin)?.ruleBookInfo?.tocUrl;
  }

  private async openBookToc(refreshDetail: boolean = false, forceRefresh: boolean = refreshDetail, inReader: boolean = false): Promise<void> {
    const destination = inReader ? 'reader' : 'toc';
    if (this.downloading || (this.currentPage === destination && this.tocLoading)) {
      return;
    }
    const displayedBook: Book | null = this.detailBook;
    if (displayedBook === null) {
      return;
    }
    const book: Book = copyBook(displayedBook);
    const isLocal: boolean = this.isLocalBook(book);
    const isEpub: boolean = LocalEpubService.isEpubBook(book);
    const source: BookSource | null = isLocal ? null : this.getFullTextSource(book);
    let targetUrl: string = book.tocUrl;
    const requestId: number = ++this.contentRequestId;
    const cache: ChapterCacheService = this.getChapterCacheService();
    this.readingSource = source;
    this.fullTextSourceName = source !== null ? source.bookSourceName :
      !isLocal ? book.originName || '离线目录' : WebBookStore.isWebBook(book) ? '网页转书' : isEpub ? '本地 EPUB' : '本地 TXT';
    const entering = this.currentPage !== destination;
    this.tocLoading = true;
    this.epubPublication = null;
    this.epubToc = [];
    this.tocError = '';
    this.tocAttempted = true;
    this.tocDownloadCustomOpen = false;
    this.downloadMessage = '';
    this.downloadMessageIsError = false;
    this.chapters = [];
    this.cachedChapterIndexes = [];
    this.manualCachedChapterIndexes = [];
    this.currentPage = destination;
    // Let ArkUI draw the destination before reading and parsing the catalog.
    if (entering && !this.reduceAppMotion()) {
      await new Promise<void>((resolve) => setTimeout(() => resolve(), 16));
      if (requestId !== this.contentRequestId || this.currentPage !== destination) return;
    }
    if (!isLocal && !inReader) {
      // The catalog shows offline badges. The reader only needs the chapter it opens.
      book.cachedChapterCount = cache.countChapters(book);
      this.detailBook = copyBook(book);
    }
    try {
      let chapterList: BookChapter[];
      if (isEpub) {
        chapterList = await this.getLocalEpubService().getChapterList(book);
      } else if (WebBookStore.isWebBook(book)) {
        chapterList = await this.getWebBookStore().getChapterList(book);
      } else if (isLocal) {
        chapterList = await this.getLocalBookService().getChapterList(book);
      } else {
        const cachedToc: BookChapter[] = forceRefresh ? [] : cache.tryLoadToc(book);
        if (cachedToc.some(chapter => !chapter.isVolume)) {
          chapterList = cachedToc;
        } else {
          if (source === null || !this.jsReady) {
            throw new Error('没有可用的本地目录，网络书源尚未就绪');
          }
          if (refreshDetail && this.canRefreshTocAddress(book)) {
            await this.infoService.refreshBookInfo(source, book, undefined, true);
            if (requestId !== this.contentRequestId || this.currentPage !== destination) return;
            targetUrl = book.tocUrl;
          }
          const fromBookInfo = book.infoHtml !== undefined;
          chapterList = await this.tocService.getChapterList(source, book, targetUrl, fromBookInfo, true);
          if (requestId !== this.contentRequestId || this.currentPage !== destination) return;
          if (chapterList.some(chapter => !chapter.isVolume)) {
            try {
              book.cacheDir = cache.prepareCache(book);
              cache.saveToc(book, chapterList);
              if (!this.isOnShelf(book)) await this.recentStore().trackTemporaryCache(book);
            } catch (_) {
              this.downloadMessage = '本次目录已加载，保存离线目录失败';
              this.downloadMessageIsError = true;
            }
          }
        }
      }
      if (requestId !== this.contentRequestId || this.currentPage !== destination) return;
      if (isEpub) {
        const publication = this.getLocalEpubService().openPublication(book, chapterList);
        this.epubPublication = publication;
        this.epubCustomTypography = this.epubTypographyBooks.has(book.bookUrl);
        this.epubToc = publication.navigation.length ? publication.navigation : chapterList.map((chapter): EpubTocEntry => {
          return { title: chapter.title, spineIndex: chapter.index, url: chapter.url };
        });
      }
      this.chapters = chapterList;
      // 只有目录成功后才更新章节总数；保存失败会显示原生存储错误。
      const updatedBook: Book = copyBook(book);
      updatedBook.totalChapterNum = chapterList.length;
      this.detailBook = updatedBook;
      if (!inReader) {
        this.refreshCachedChapterIndexes();
        await this.saveBookProgress(updatedBook);
      }
      hilog.info(LOG_DOMAIN, LOG_TAG, `TOC loaded with ${chapterList.length} chapters.`);
    } catch (error) {
      if (requestId !== this.contentRequestId || this.currentPage !== destination) return;
      let message: string = error instanceof Error ? error.message : JSON.stringify(error);
      if (!isLocal) {
        try {
          const cachedChapters: BookChapter[] = cache.tryLoadToc(displayedBook);
          if (cachedChapters.some(chapter => !chapter.isVolume)) {
            this.chapters = cachedChapters;
            const cachedBook: Book = copyBook(displayedBook);
            cachedBook.totalChapterNum = cachedChapters.length;
            this.detailBook = cachedBook;
            if (!inReader) this.refreshCachedChapterIndexes();
            this.tocError = '';
            this.downloadMessage = `在线目录刷新失败，已使用本地目录：${message}`;
            this.downloadMessageIsError = true;
            return;
          }
        } catch (cacheError) {
          const cacheMessage: string = cacheError instanceof Error ? cacheError.message : String(cacheError);
          message = `${message}；${cacheMessage}`;
        }
      }
      this.tocError = `目录加载失败：${message}`;
    } finally {
      if (requestId === this.contentRequestId) this.tocLoading = false;
    }
  }

  private cancelReaderRestore(): void {
    if (this.readerRestoreTimer >= 0) {
      clearTimeout(this.readerRestoreTimer);
      this.readerRestoreTimer = -1;
    }
    this.readerRestoreRequestId = -1;
    this.readerRestorePosition = 0;
    this.readerRestoreFraction = -1;
    this.readerRestoreTextOffset = -1;
    this.readerRestoringAfterResize = false;
    this.restoringReaderPosition = false;
  }

  private readerResizeAnchor: number = 0;
  private readerResizeAnchorAt: number = 0;
  private readerRestoringAfterResize: boolean = false;
  private readonly mixedBlockLayouts = new Map<number, ReaderMixedBlockLayout>();
  private mixedResumePosition: MixedChapterPosition | null = null;

  private savedReaderTextPosition(book: Book | null, pageMode: number): ReaderTextPosition {
    const anchor = book?.durChapterTextOffset ?? -1;
    // Older native pagination saved an anchor, while position-only records keep their legacy interpretation.
    const savedMode = book?.durChapterPageMode ?? (anchor >= 0 ? 1 : undefined);
    const changedMode = savedMode !== undefined && savedMode !== pageMode;
    return {
      position: changedMode ? 0 : Math.max(0, book?.durChapterPos ?? 0),
      textOffset: pageMode === 1 || changedMode ? anchor : -1
    };
  }

  private mixedScrollIsVisible(): boolean {
    return this.readerMixedChapter() && this.readerTextBodyAvailable() &&
      this.readerMediaKind !== 'audio' && this.readerMediaKind !== 'video' &&
      this.visualChapter?.kind !== 'video' && !this.isMixedChapterGallery();
  }

  private mixedChapterPosition(offset: number): MixedChapterPosition | undefined {
    let blockIndex = -1;
    let top = 0;
    let height = 0;
    this.mixedBlockLayouts.forEach((layout: ReaderMixedBlockLayout, index: number) => {
      if (layout.top <= offset + 0.5 && (blockIndex < 0 || layout.top >= top)) {
        blockIndex = index;
        top = layout.top;
        height = layout.height;
      }
    });
    if (blockIndex < 0) return undefined;
    return { blockIndex: blockIndex, fraction: height > 0 ? Math.min(1, Math.max(0, (offset - top) / height)) : 0 };
  }

  private mixedResumeOffset(): number | undefined {
    const anchor = this.mixedResumePosition;
    if (anchor === null) return undefined;
    const layout = this.mixedBlockLayouts.get(anchor.blockIndex);
    return layout === undefined ? undefined : layout.top + anchor.fraction * layout.height;
  }

  private updateMixedResumePosition(): void {
    if (this.restoringReaderPosition || this.mixedResumePosition === null || !this.mixedScrollIsVisible()) return;
    const offset = this.mixedResumeOffset();
    if (offset === undefined) return;
    const target = Math.min(offset, Math.max(0, this.readerContentHeight - this.readerViewportHeight));
    if (Math.abs(this.readerScroller.currentOffset().yOffset - target) < 1) return;
    this.readerScroller.scrollTo({ xOffset: 0, yOffset: target, animation: false });
    this.readerScrollOffset = target;
  }

  /** onDidScroll 给的是单帧增量；必须读取 Scroller 的累计偏移，不能只保存最后一帧。 */
  private onReaderScroll(settled: boolean = false): void {
    const now = Date.now();
    this.readerLastInteraction = now;
    if (!this.restoringReaderPosition) {
      this.readerScrollOffset = Math.max(0, this.readerScroller.currentOffset().yOffset);
      if (!this.readerMixedChapter() && (settled || now - this.readerResizeAnchorAt >= 120)) {
        this.readerResizeAnchor = this.currentBookmarkOffset(this.readerScrollOffset);
        this.readerResizeAnchorAt = now;
      }
    }
    const extent: number = this.readerContentHeight - this.readerViewportHeight;
    const percent: number = extent <= 1 ? 100 :
      Math.min(100, Math.max(0, Math.round(this.readerScrollOffset / extent * 100)));
    if (percent !== this.readerScrollPercent) this.readerScrollPercent = percent;
  }

  /** Preserve the native position and a mode-independent anchor for text. */
  private async saveCurrentReadingPosition(): Promise<void> {
    if (this.pagedProgressTimer >= 0) {
      clearTimeout(this.pagedProgressTimer);
      this.pagedProgressTimer = -1;
    }
    const book: Book | null = this.detailBook;
    const chapter: BookChapter | null = this.currentChapter;
    if (this.currentPage !== 'reader' || book === null || chapter === null || this.contentLoading ||
      this.contentError.length > 0 || this.restoringReaderPosition) {
      return;
    }
    if (LocalEpubService.isEpubBook(book)) {
      clearTimeout(this.epubSaveTimer);
      const saved = this.findShelfBook(book);
      if (!this.epubLocation || !this.epubAddress || (saved?.epubChapterResource === this.epubAddress &&
        saved?.epubLocation === this.epubLocation && saved?.durChapterIndex === chapter.index)) return;
      const next = copyBook(book);
      next.epubChapterResource = this.epubAddress;
      next.epubLocation = this.epubLocation;
      next.durChapterIndex = chapter.index;
      next.durChapterTitle = chapter.title;
      next.durChapterPos = 0;
      next.durChapterTime = Date.now();
      this.detailBook = next;
      await this.saveBookProgress(next, true, saved?.totalChapterNum !== book.totalChapterNum);
      return;
    }
    if (this.chapterMedia !== null && WebBookStore.isWebBook(book)) {
      const position = Math.round(this.capturedPosition);
      if (book.durChapterPos === position && this.findShelfBook(book)?.durChapterPos === position) return;
      const next = copyBook(book);
      next.durChapterPos = position;
      next.durChapterTime = Date.now();
      this.detailBook = next;
      await this.saveBookProgress(next, true);
      return;
    }
    const mixed = this.mixedScrollIsVisible();
    if (this.chapterMedia !== null && !mixed) return;
    const paged = !mixed && this.readerConfig.pageMode === 1;
    // 分页尚未测量完成时不能覆盖已存进度，否则返回书架会把原位置误写为第 1 页。
    if (paged && (this.readerPages.length === 0 || this.readerPageError.length > 0)) {
      return;
    }
    let position: number = this.readerPageIndex;
    if (!paged) {
      // 保存前再读一次累计值，覆盖用户点击返回前最后一帧尚未回调的情况。
      this.readerScrollOffset = Math.max(0, this.readerScroller.currentOffset().yOffset);
      position = this.readerScrollOffset;
    }
    const rawPosition = Math.max(0, Math.round(position));
    const mode = paged ? 1 : 0;
    const textOffset = mixed ? undefined : paged ? Math.max(0, this.readerPagedAnchor) :
      this.readerScrollTextAnchor(this.readerScrollOffset);
    const mixedPosition = mixed ? this.mixedResumePosition ?? this.mixedChapterPosition(this.readerScrollOffset) : undefined;
    const saved = this.pendingReaderProgress.get(shelfBookKey(book)) ?? this.findShelfBook(book) ??
      this.recentReading.find((entry: RecentReadingEntry): boolean => !entry.cacheOnly && isSameBook(entry.book, book))?.book;
    if (saved?.durChapterIndex === chapter.index && saved.durChapterPos === rawPosition && saved.durChapterPageMode === mode &&
      saved.durChapterTextOffset === textOffset &&
      saved.durChapterMixedPosition?.blockIndex === mixedPosition?.blockIndex &&
      saved.durChapterMixedPosition?.fraction === mixedPosition?.fraction) return;
    const next: Book = copyBook(book);
    next.durChapterIndex = chapter.index;
    next.durChapterTitle = this.contentTitle;
    next.durChapterTocTitle = this.isLocalBook(book) ? undefined : chapter.title;
    next.durChapterPos = rawPosition;
    next.durChapterPageMode = mode;
    next.durChapterTextOffset = textOffset;
    next.durChapterMixedPosition = mixedPosition;
    next.durChapterTime = Date.now();
    this.detailBook = next;
    await this.saveBookProgress(next, true);
  }

  /** 正文或视口完成布局后触发恢复，避免长章节尚未撑开高度时滚动被截断。 */
  private onReaderScrollAreaChange(width: number, height: number): void {
    const resized = this.readerViewportWidth > 0 && width > 0 && Math.abs(width - this.readerViewportWidth) >= 1;
    this.readerViewportWidth = width;
    if (resized && (!this.restoringReaderPosition || this.readerRestoringAfterResize) &&
      !this.contentLoading && (this.contentParagraphs.length > 0 || this.readerMixedChapter())) {
      const extent = this.readerContentHeight - this.readerViewportHeight;
      const fraction = extent > 0 ? Math.min(1, this.readerScrollOffset / extent) : 0;
      const mixed = this.readerMixedChapter();
      this.restoreReaderPosition(this.readerScrollOffset, this.contentRequestId, fraction, mixed ? -1 : this.readerResizeAnchor,
        true, mixed ? this.mixedChapterPosition(this.readerScrollOffset) : undefined);
      this.readerViewportHeight = Math.max(0, height);
      return;
    }
    this.onReaderViewportAreaChange(height);
  }

  private onReaderContentAreaChange(height: number): void {
    this.readerContentHeight = Math.max(0, height);
    this.tryRestoreReaderPosition(false);
    this.updateMixedResumePosition();
  }

  private onReaderViewportAreaChange(height: number): void {
    this.readerViewportHeight = Math.max(0, height);
    this.tryRestoreReaderPosition(false);
  }

  /** 等正文分支完成渲染后恢复；requestId 防止旧章节定时器滚动新章节。 */
  private restoreReaderPosition(position: number, requestId: number, fraction: number = -1,
    textOffset: number = -1, resize: boolean = false, mixedPosition?: MixedChapterPosition): void {
    this.cancelReaderRestore();
    this.mixedResumePosition = mixedPosition ?? null;
    this.restoringReaderPosition = true;
    this.readerRestoringAfterResize = resize;
    this.readerRestoreRequestId = requestId;
    this.readerRestorePosition = Math.max(0, position);
    this.readerRestoreFraction = fraction >= 0 && fraction <= 1 ? fraction : -1;
    this.readerRestoreTextOffset = textOffset;
    // 窗口改宽后，视口、正文和段落的布局回调可能分批到达。
    this.readerRestoreTimer = setTimeout(() => {
      this.readerRestoreTimer = -1;
      this.tryRestoreReaderPosition(true);
    }, resize ? 100 : 500);
  }

  private tryRestoreReaderPosition(allowClamped: boolean): void {
    if ((this.readerRestoringAfterResize && !allowClamped) ||
      !this.restoringReaderPosition || this.readerRestoreRequestId !== this.contentRequestId ||
      this.currentPage !== 'reader' || this.contentLoading || this.readerContentHeight <= 0 ||
      this.readerViewportHeight <= 0) {
      return;
    }
    const maximumOffset: number = Math.max(0, this.readerContentHeight - this.readerViewportHeight);
    const textTop = this.readerRestoreTextOffset < 0 ? undefined : this.readerScrollAnchorTop(this.readerRestoreTextOffset);
    if (this.readerRestoreTextOffset >= 0 && textTop === undefined && !allowClamped) return;
    const mixedOffset = this.mixedResumeOffset();
    if (this.mixedResumePosition !== null && mixedOffset === undefined && !allowClamped) return;
    const fallbackPosition: number = this.readerRestoreFraction >= 0 ?
      Math.round(this.readerRestoreFraction * maximumOffset) : this.readerRestorePosition;
    const position: number = mixedOffset !== undefined ? Math.min(maximumOffset, mixedOffset) :
      this.readerRestoreTextOffset >= 0 ? Math.min(maximumOffset, textTop ?? fallbackPosition) :
        Math.min(maximumOffset, fallbackPosition);
    // 内容高度必须容纳目标偏移和一个视口，否则 scrollTo 会被错误钳制到临时末尾。
    if (!allowClamped && this.readerRestoreTextOffset < 0 && mixedOffset === undefined &&
      fallbackPosition > maximumOffset + 1) {
      return;
    }
    if (position > 0) {
      this.readerScroller.scrollTo({ xOffset: 0, yOffset: position, animation: false });
    } else {
      this.readerScroller.scrollEdge(Edge.Top);
    }
    this.readerScrollOffset = position;
    if (!this.readerMixedChapter()) this.readerResizeAnchor = this.currentBookmarkOffset(position);
    this.cancelReaderRestore();
  }

  /** 设置分页恢复目标后立即尝试测量；尺寸未就绪时由 onAreaChange 再次触发。 */
  private restorePagedReaderPosition(position: number, requestId: number, fraction: number = -1,
    textOffset: number = -1): void {
    this.cancelReaderRestore();
    this.restoringReaderPosition = true;
    this.readerRestoreRequestId = requestId;
    this.readerRestorePosition = Math.max(0, Math.round(position));
    this.readerRestoreFraction = fraction >= 0 && fraction <= 1 ? fraction : -1;
    this.readerRestoreTextOffset = Number.isSafeInteger(textOffset) ? textOffset : -1;
    this.rebuildReaderPages();
  }

  /** Assemble pages from native line breaks and the current viewport. */
  private rebuildReaderPages(): void {
    if (this.currentPage !== 'reader' || this.readerConfig.pageMode !== 1 || this.contentLoading ||
      this.contentError.length > 0 || this.contentParagraphs.length === 0 ||
      this.readerPagerWidth <= 0 || this.readerPagerHeight <= 0) {
      return;
    }
    try {
      const heading = this.chapterOpeningTitle();
      const layout = this.readerPaginationLayout();
      const book = this.detailBook;
      const chapter = this.currentChapter;
      const key = book !== null && chapter !== null ? this.prefetchKey(book, chapter) : '';
      const reusable = this.readerConfig.showParagraphReviews === false || this.reviewTargets.size === 0;
      const active = this.readerPrepared;
      const cached = active?.layout === layout ? active : (reusable ? this.preparedReaderPages.get(key) : undefined);
      let prepared: ReaderPreparedPages;
      if (cached !== undefined && cached.layout === layout && cached.text === this.chapterContent &&
        cached.heading === heading) {
        prepared = cached;
      } else {
        const headingGap = this.readerPaginationHeadingGap(heading);
        const cursor = this.createChapterPagination(this.contentParagraphs, headingGap.headingHeight + headingGap.gap,
          (paragraph: number): string => reusable ? '' : this.reviewPageAdornment(paragraph + 1));
        prepared = { layout: layout, text: this.chapterContent, heading: heading,
          cursor: cursor, headingGap: headingGap.gap };
      }
      if (this.readerPrepared !== prepared) {
        this.cancelReaderPageWork();
        this.readerFaceRevision++;
        this.readerPrepared = prepared;
      }
      const cursor = prepared.cursor;
      if (!cursor.complete) {
        if (!this.appPageVisible || this.readerPageCountTimer >= 0) return;
        // Finish typical chapters immediately and yield between slices of longer chapters.
        const started = Date.now();
        if (this.readerPageCountStartedAt === 0) this.readerPageCountStartedAt = started;
        const deadline = started + READER_PAGINATION_SLICE_MS;
        do {
          cursor.advance(1);
        } while (!cursor.complete && Date.now() < deadline);
        if (!cursor.complete) {
          if (this.readerPageTotal === 0 && Date.now() - this.readerPageCountStartedAt >= 250) {
            this.readerPageCountWaiting = true;
          }
          const request = this.contentRequestId;
          this.readerPageCountTimer = setTimeout(() => {
            this.readerPageCountTimer = -1;
            if (this.contentRequestId === request && this.readerPrepared === prepared) this.rebuildReaderPages();
          }, 0);
          return;
        }
      }
      const restoring = this.restoringReaderPosition && this.readerRestoreRequestId === this.contentRequestId;
      const anchor = restoring ? this.readerRestoreTextOffset : this.readerPagedAnchor;
      const pages = this.hasChapterReviewCard() ?
        cursor.pages.concat([{ paragraphs: [], startOffset: cursor.endOffset }]) : cursor.pages;
      if (pages.length === 0) throw new Error('系统文字测量没有生成页面');
      let pageIndex = restoring ? this.readerRestorePosition : this.readerPageIndex;
      if (anchor >= 0) {
        pageIndex = readerPageForOffset(pages, anchor);
      } else if (restoring && this.readerRestoreFraction >= 0) {
        pageIndex = Math.round(this.readerRestoreFraction * (pages.length - 1));
      } else {
        pageIndex = Math.min(pages.length - 1, pageIndex);
      }
      this.readerPageCountStartedAt = 0;
      this.readerPageCountWaiting = false;
      this.readerPages = pages;
      this.readerPageTotal = pages.length;
      this.pagedChapterGap = prepared.headingGap;
      if (reusable && key.length > 0) this.cacheReaderPages(key, prepared);
      this.resetPagedTurnVisual();
      this.showReaderPage(pageIndex);
      this.readerPagedAnchor = anchor >= 0 ? anchor : pages[pageIndex].startOffset;
      this.readerPageError = '';
      if (restoring) this.cancelReaderRestore();
      this.queueReaderPageBuffer();
    } catch (error) {
      this.failReaderPagination(error);
    }
  }

  private failReaderPagination(error: Object): void {
    const message: string = error instanceof Error ? error.message : String(error);
    this.clearReaderPages();
    this.readerPageError = `分页排版失败：${message}`;
    this.cancelReaderRestore();
  }

  private clearReaderPages(): void {
    this.cancelReaderPageWork();
    this.readerPrepared = null;
    this.readerPages = [];
    this.readerPageTotal = 0;
    this.readerPageIndex = 0;
    this.readerPageFace0 = EMPTY_READER_FACE;
    this.readerPageFace1 = EMPTY_READER_FACE;
    this.readerPageFace2 = EMPTY_READER_FACE;
  }

  private readerTextFraction(offset: number): number {
    const last = this.contentParagraphs.length - 1;
    const length = (this.paragraphOffsets[last] ?? 0) + (this.contentParagraphs[last]?.length ?? 0);
    return length > 0 ? Math.min(1, offset / length) : 0;
  }

  private readerPaginationLayout(): string {
    const config = this.readerConfig;
    return JSON.stringify([this.readerPagerWidth, this.readerPagerHeight, px2vp(100), config.fontSize,
      this.resolvedReaderFont(), this.readerFontWeight(), config.letterSpacing, this.readerLineHeight(),
      config.paragraphSpacing, config.showChapterTitle, readerChapterTitleSize(config), config.chapterTitleFont,
      config.chapterTitleGapLines, config.justifyText]);
  }

  private readerPaginationHeadingGap(heading: string): ReaderPaginationHeading {
    const headingSize = readerChapterTitleSize(this.readerConfig);
    let headingVp: number = 0;
    if (heading.length > 0) {
      const headingHeight = this.getUIContext().getMeasureUtils().measureTextSize({
        textContent: heading, constraintWidth: this.readerPagerWidth,
        fontSize: `${headingSize}vp`, fontWeight: FontWeight.Medium,
        fontFamily: this.readerConfig.chapterTitleFont ?? this.resolvedReaderFont(), lineHeight: Math.ceil(headingSize * 1.3),
        maxLines: 2, wordBreak: WordBreak.BREAK_WORD
      });
      headingVp = Math.ceil(px2vp(Number(headingHeight.height)));
    }
    const gap = heading.length === 0 ? 0 :
      readerChapterGap(this.readerConfig.chapterTitleGapLines ?? 5, this.readerLineHeight(),
        this.readerPagerHeight - headingVp - this.readerLineHeight());
    return { headingHeight: headingVp, gap: gap };
  }

  private readerLinesForWidth(width: number): ReaderSystemLines {
    const fontFamily = this.resolvedReaderFont();
    const widthPx = vp2px(width);
    const sizePx = vp2px(this.readerConfig.fontSize);
    const spacingPx = vp2px(this.readerConfig.letterSpacing);
    const justify = this.readerConfig.justifyText === true;
    const weight = this.readerConfig.textBold === 1 ? text.FontWeight.W700 :
      this.readerConfig.textBold === 2 ? text.FontWeight.W300 : text.FontWeight.W400;
    const lineKey = JSON.stringify([widthPx, sizePx, fontFamily, weight, spacingPx, justify]);
    if (this.readerSystemLines === null || this.readerLineLayoutKey !== lineKey) {
      this.readerSystemLines = new ReaderSystemLines(widthPx, sizePx, fontFamily, weight, spacingPx, justify);
      this.readerLineLayoutKey = lineKey;
    }
    return this.readerSystemLines;
  }

  private createChapterPagination(paragraphs: string[], headingInset: number,
    adornment: (paragraph: number) => string = () => ''): ReaderPaginationCursor {
    const measure = this.getUIContext().getMeasureUtils();
    const width = this.readerPagerWidth;
    const fontSize = `${this.readerConfig.fontSize}vp`;
    const fontFamily = this.resolvedReaderFont();
    const fontWeight = this.readerFontWeight();
    const letterSpacing = this.readerConfig.letterSpacing;
    const lineHeight = this.readerLineHeight();
    const lines = this.readerLinesForWidth(width);
    return createReaderPagination(paragraphs, this.readerPagerHeight, lineHeight, this.readerConfig.paragraphSpacing,
      (source: string, start: number): number => lines.end(source, start), headingInset, adornment,
      (source: string): number => lines.measuredHeight(source, lineHeight, (fragment: string): number => {
        const size = measure.measureTextSize({ textContent: fragment, constraintWidth: width,
          fontSize: fontSize, fontFamily: fontFamily, fontWeight: fontWeight, letterSpacing: letterSpacing,
          lineHeight: lineHeight, wordBreak: WordBreak.BREAK_WORD });
        return px2vp(Number(size.height));
      }));
  }

  private cacheReaderPages(key: string, entry: ReaderPreparedPages): void {
    this.preparedReaderPages.delete(key);
    this.preparedReaderPages.set(key, entry);
    if (this.preparedReaderPages.size > 3) {
      for (const oldest of this.preparedReaderPages.keys()) {
        this.preparedReaderPages.delete(oldest);
        break;
      }
    }
  }

  private cancelReaderPageWork(): void {
    clearTimeout(this.readerPageBufferTimer);
    clearTimeout(this.readerPaginationTimer);
    clearTimeout(this.readerPageCountTimer);
    this.readerPageBufferTimer = -1;
    this.readerPageCountTimer = -1;
    this.readerPageCountStartedAt = 0;
    this.readerPageCountWaiting = false;
    this.readerPaginationTimer = -1;
    this.readerPaginationWarmup++;
    this.readerPaginationAttempt = '';
  }

  private readerPageWorkAllowed(): boolean {
    return this.currentPage === 'reader' && this.appPageVisible && !this.contentLoading && !this.cacheClearing &&
      !this.readerConfigSaving && this.readerConfig.pageMode === 1 && this.chapterMedia === null &&
      this.readerPrepared?.cursor.complete === true;
  }

  private queueReaderPageBuffer(): void {
    if (!this.readerPageWorkAllowed() || this.readerFingerDown || this.readerTurnFrom >= 0 ||
      this.readerPageBufferTimer >= 0) return;
    const prepared = this.readerPrepared;
    if (prepared === null) return;
    const current = this.readerPageIndex;
    if (this.readerFaceReady(current - 1) && this.readerFaceReady(current + 1)) {
      this.queueReaderPaginationWarmup();
      return;
    }
    this.readerPageBufferTimer = setTimeout(() => {
      this.readerPageBufferTimer = -1;
      if (!this.readerPageWorkAllowed() || this.readerFingerDown || this.readerTurnFrom >= 0 ||
        this.readerPrepared !== prepared) return;
      try {
        const activePage = this.readerPageIndex;
        this.prepareReaderFace(activePage + 1);
        this.prepareReaderFace(activePage - 1);
        this.queueReaderPageBuffer();
      } catch (error) {
        hilog.warn(LOG_DOMAIN, LOG_TAG, 'Reader page buffer failed');
      }
    }, READER_PAGE_BUFFER_DELAY);
  }

  private queueReaderPaginationWarmup(): void {
    const prepared = this.readerPrepared;
    const chapter = this.currentChapter;
    const book = this.detailBook;
    if (!this.readerPageWorkAllowed() || this.readerFingerDown || this.readerPaginationTimer >= 0 ||
      this.readerConfig.prefetchChapters === false || prepared === null || !prepared.cursor.complete || this.readerPageIndex + 3 < this.readerPages.length ||
      prepared.layout !== this.readerPaginationLayout() || chapter === null || book === null) return;
    const nextIndex = this.findReadableChapterIndex(chapter.index + 1, 1);
    if (nextIndex < 0) return;
    const next = this.chapters[nextIndex];
    if (next.isVip && !next.isPay) return;
    const key = this.prefetchKey(book, next);
    if (this.readerPaginationAttempt === key) return;
    this.readerPaginationAttempt = key;
    const job = ++this.readerPaginationWarmup;
    const delay = Math.max(0, READER_NEIGHBOR_IDLE_DELAY - (Date.now() - this.readerLastInteraction));
    this.readerPaginationTimer = setTimeout(() => {
      this.readerPaginationTimer = -1;
      void this.warmReaderPagination(job, prepared.layout, book, next, key);
    }, delay);
  }

  private readerPaginationActive(job: number, layout: string): boolean {
    return job === this.readerPaginationWarmup && this.readerPageWorkAllowed() &&
      this.readerConfig.prefetchChapters !== false && !this.readerFingerDown && this.readerPageIndex + 3 >= this.readerPages.length &&
      this.readerPrepared?.layout === layout && layout === this.readerPaginationLayout();
  }

  /** A neighbor cursor is kept as soon as its first page is ready, then reused when the chapter opens. */
  private async warmReaderPagination(job: number, layout: string, book: Book, target: BookChapter,
    key: string): Promise<void> {
    let attempted = false;
    try {
      let prepared = this.preparedReaderPages.get(key);
      if (prepared?.layout === layout && (prepared.cursor.complete || prepared.cursor.pages.length >= READER_PAGE_BUFFER)) {
        attempted = true;
        return;
      }
      if (!this.readerPaginationActive(job, layout)) return;
      const initialDelay = READER_NEIGHBOR_IDLE_DELAY - (Date.now() - this.readerLastInteraction);
      if (initialDelay > 0) return;
      if (prepared === undefined || prepared.layout !== layout) {
        const content = WebBookStore.isWebBook(book) ? await this.getWebBookStore().getChapterContent(book, target) :
          this.isLocalBook(book) ? await this.getLocalBookService().getChapterContent(book, target) :
            this.getChapterCacheService().tryLoadChapter(book, target);
        if (content === null || content.media !== undefined) {
          attempted = true;
          return;
        }
        let text = content.text;
        let title = content.title;
        if (!this.readerPaginationActive(job, layout)) return;
        if (this.usesReplaceRules(book) && this.replaceRules.length > 0) {
          const rendered = await this.replaceService().applyChapter(this.replaceRules, book.name, book.origin, title, text);
          text = rendered.text;
          title = rendered.title;
        }
        if (!this.readerPaginationActive(job, layout)) return;
        const paragraphs = splitReaderParagraphs(text);
        if (paragraphs.length === 0) {
          attempted = true;
          return;
        }
        const heading = this.readerConfig.showChapterTitle === true ? formatReaderChapterTitle(title) : '';
        const headingGap = this.readerPaginationHeadingGap(heading);
        const cursor = this.createChapterPagination(paragraphs, headingGap.headingHeight + headingGap.gap);
        prepared = { layout: layout, text: text, heading: heading, cursor: cursor, headingGap: headingGap.gap };
      }
      while (this.readerPaginationActive(job, layout) &&
        Date.now() - this.readerLastInteraction >= READER_NEIGHBOR_IDLE_DELAY) {
        const complete = prepared.cursor.advance(1);
        this.cacheReaderPages(key, prepared);
        if (complete || prepared.cursor.pages.length >= READER_PAGE_BUFFER) {
          attempted = true;
          return;
        }
        await new Promise<void>((resolve) => { setTimeout(() => resolve(), READER_PAGE_BUFFER_DELAY); });
      }
    } catch (_) {
      attempted = true;
      // The foreground chapter remains usable if speculative work fails.
    } finally {
      if (job === this.readerPaginationWarmup && !attempted) {
        this.readerPaginationAttempt = '';
        this.queueReaderPaginationWarmup();
      }
    }
  }

  /** 直接测量正文区域，页眉页脚由外层布局自动扣除。 */
  private onReaderPagerAreaChange(width: number, height: number): void {
    const nextWidth: number = Math.max(0, width);
    const nextHeight: number = Math.max(0, height);
    if (Math.abs(nextWidth - this.readerPagerWidth) < 0.5 &&
      Math.abs(nextHeight - this.readerPagerHeight) < 0.5) {
      return;
    }
    this.readerPagerWidth = nextWidth;
    this.readerPagerHeight = nextHeight;
    this.rebuildReaderPages();
  }

  /** 页内翻页优先；跨章时下一章到首页，上一章到末页。 */
  private turnReaderPage(forward: boolean): void {
    this.readerLastInteraction = Date.now();
    if (this.readerConfig.pageMode !== 1 || this.currentChapter === null || this.contentLoading ||
      this.restoringReaderPosition || this.readerPrepared?.cursor.pages[0] !== this.readerPages[0] ||
      this.readerPages.length === 0 || this.readerPageError.length > 0) {
      return;
    }
    const step = forward ? 1 : -1;
    const nextPage = this.readerPageIndex + step;
    if (nextPage < 0 || nextPage >= this.readerPages.length) {
      this.openChapterAt(this.currentChapter.index + step, !forward);
      return;
    }
    this.presentPagedTurn(nextPage, step);
    this.readerPagedAnchor = this.readerPages[nextPage].startOffset;
    this.queueReaderPageBuffer();
    // Coalesce rapid page turns, then flush immediately on chapter change or exit.
    clearTimeout(this.pagedProgressTimer);
    this.pagedProgressTimer = setTimeout(() => { void this.saveCurrentReadingPosition(); }, 350);
  }

  private readerRefreshHit(x: number, y: number): boolean {
    const area = this.readerRefreshArea;
    if (area === null) return false;
    const left = Number(area.globalPosition.x) - 6;
    const top = Number(area.globalPosition.y) - 6;
    return x >= left && x < left + 44 && y >= top && y < top + 44;
  }

  private onReaderPageTap(x: number, y: number): void {
    if (this.reviewTarget !== null) return;
    if (this.readerTextSelection || this.readerTapWidth <= 0) return;
    const fraction = x / this.readerTapWidth;
    const zones = this.readerConfig.tapZoneActions;
    if (zones !== undefined && this.readerTapHeight > 0) {
      this.runReaderTapAction(readerGridTapAction(zones, fraction, y / this.readerTapHeight));
      return;
    }
    if (this.readerMixedChapter()) {
      if (fraction >= this.readerConfig.tapZoneLeft && fraction < 1 - this.readerConfig.tapZoneRight) this.onReaderCenterTap();
      return;
    }
    if (fraction < this.readerConfig.tapZoneLeft) this.turnReaderPage(false);
    else if (fraction >= 1 - this.readerConfig.tapZoneRight) this.turnReaderPage(true);
    else this.onReaderCenterTap();
  }

  private runReaderTapAction(action: number): void {
    if (action === READER_TAP_MENU) {
      this.onReaderCenterTap();
    } else if (action === READER_TAP_PREVIOUS || action === READER_TAP_NEXT) {
      if (this.contentLoading || this.readerContentFailure()) return;
      const next = action === READER_TAP_NEXT;
      if (this.readerConfig.pageMode === 1 && !this.readerMixedChapter()) this.turnReaderPage(next);
      else this.readerScroller.scrollPage({ next: next, animation: !this.reduceAppMotion() });
    }
  }

  private dismissReaderControls(): void {
    if (this.readerConfigSaving && this.readerLayoutRoute) return;
    if (this.reviewTarget !== null) this.closeSourceReviews();
    if (this.readerDownloadOpen) this.closeReaderDownloads();
    this.readerLayoutRoute = '';
    this.readerLayoutError = '';
    this.readerImmersivePanel = '';
    this.readerControlsVisible = false;
  }

  private onReaderCenterTap(): void {
    if (this.readerControlsVisible || this.readerImmersivePanel.length > 0) this.dismissReaderControls();
    else this.readerControlsVisible = true;
  }

  private readerToolbarTransition(offset: number): TransitionEffect {
    return this.appReveal(offset);
  }

  private syncReaderCatalog(): void {
    this.readerCatalog.replace(this.chapters);
  }

  private syncReaderEpubCatalog(): void {
    this.readerEpubCatalog.replace(this.epubToc);
  }

  private updateReaderTocLayoutIndex(first: number): void {
    if (first >= 0) this.readerTocLayoutFirstVisible = first;
  }

  private commitReaderTocScroll(): void {
    // Layout callbacks during rotation may briefly report index 0 for the outgoing list.
    this.readerTocFirstVisible = this.readerTocLayoutFirstVisible;
  }

  private currentReaderTocIndex(): number {
    const chapterIndex = this.currentChapter?.index ?? 0;
    return this.isEpubReader() ?
      this.epubToc.findIndex((entry: EpubTocEntry) => entry.spineIndex === chapterIndex) :
      this.chapters.findIndex((chapter: BookChapter) => chapter.index === chapterIndex);
  }

  private jumpToCurrentReaderChapter(): void {
    const index = this.currentReaderTocIndex();
    if (index < 0) return;
    if (this.readerImmersivePanel === 'toc') {
      this.readerTocFirstVisible = index;
      this.readerTocLayoutFirstVisible = index;
      this.readerTocScroller.scrollToIndex(index, false, ScrollAlign.START);
    } else {
      const hasEpisodes = this.episodeIndices(this.chapterMedia?.blocks ?? [], this.readerMediaKind).length > 1;
      this.mediaTocScroller.scrollToIndex(index + (hasEpisodes ? 2 : 1), false, ScrollAlign.START);
    }
  }

  private openReaderImmersivePanel(panel: string): void {
    this.readerControlsVisible = true;
    if (panel === 'toc' && this.readerImmersivePanel !== 'toc') {
      this.readerTocFirstVisible = Math.max(0, this.currentReaderTocIndex());
      this.readerTocLayoutFirstVisible = this.readerTocFirstVisible;
    }
    this.readerImmersivePanel = this.readerImmersivePanel === panel ? '' : panel;
    if (this.readerImmersivePanel === 'settings') this.refreshReaderSystemBrightness();
  }

  /** 记录正文触点的起止位置，原生长按选字仍由 Text 处理。 */
  private trackReaderPageSwipe(event: TouchEvent): void {
    if (event.type === TouchType.Cancel || event.touches.length > 1) {
      this.readerFingerDown = event.type !== TouchType.Cancel;
      this.readerSwipeRequest = -1;
      this.readerTouchMoved = true;
      if (!this.readerFingerDown) this.queueReaderPageBuffer();
      return;
    }
    if (event.type === TouchType.Down && event.touches.length === 1) {
      this.readerFingerDown = true;
      this.readerLastInteraction = Date.now();
      this.readerSwipeRequest = this.readerTextSelection ? -1 : this.contentRequestId;
      this.readerSwipeStartX = event.touches[0].x;
      this.readerSwipeStartY = event.touches[0].y;
      this.readerTouchMoved = false;
      return;
    }
    if (event.type === TouchType.Up) {
      this.readerFingerDown = false;
      this.readerLastInteraction = Date.now();
      this.queueReaderPageBuffer();
    }
    const touch = event.changedTouches[0];
    if (!touch || this.readerSwipeRequest < 0) return;
    const dx = touch.x - this.readerSwipeStartX;
    const dy = touch.y - this.readerSwipeStartY;
    if (Math.hypot(dx, dy) > 12) this.readerTouchMoved = true;
    if (event.type !== TouchType.Up) return;
    const request = this.readerSwipeRequest;
    this.readerSwipeRequest = -1;
    if (request !== this.contentRequestId || this.readerTextSelection || this.reviewTarget !== null) return;
    if (Math.abs(dx) >= 50 && Math.abs(dx) > Math.abs(dy)) this.turnReaderPage(dx < 0);
  }

  /** 打开真实章节；请求编号避免快速切换时旧响应覆盖新章节。 */
  private replaceService(): ReplaceRuleService {
    return new ReplaceRuleService(this.getUIContext().getHostContext() as common.UIAbilityContext);
  }

  private async loadReplaceRules(): Promise<void> {
    if (this.replaceRulesReady) return;
    if (this.replaceLoading !== null) return this.replaceLoading;
    this.replaceLoadError = '';
    this.replaceLoading = this.replaceService().load().then((rules: ReplaceRule[]): void => {
      this.replaceRules = rules;
      this.replaceRulesReady = true;
    }).catch((_error: Error): void => {
      this.replaceLoadError = '替换规则读取失败';
    }).finally((): void => { this.replaceLoading = null; });
    return this.replaceLoading;
  }

  private usesReplaceRules(book: Book | null): boolean {
    if (book === null) return false;
    return book.useReplaceRule ?? !LocalEpubService.isEpubBook(book);
  }

  private async openReaderRules(selection: string = ''): Promise<void> {
    const request = this.contentRequestId;
    await this.loadReplaceRules();
    if (this.currentPage !== 'reader' || request !== this.contentRequestId || this.readerRulesVisible) return;
    this.readerRuleSelection = selection;
    this.readerRulesAtOpen = this.replaceRules;
    this.readerRulesVisible = true;
  }

  private closeReaderRules(): void {
    this.readerRulesVisible = false;
    this.readerRuleSelection = '';
    this.readerTextSelection = false;
    const chapter = this.currentChapter;
    const original = this.originalChapterContent;
    if (this.readerRulesAtOpen !== this.replaceRules && chapter && original && this.usesReplaceRules(this.detailBook)) {
      this.openChapter(chapter, false, original);
    }
  }

  private readerTextMenu(text: string, paragraph: number = 0): EditMenuOptions {
    const replaceId = TextMenuItemId.of('legado.add-replacement');
    const reviewId = TextMenuItemId.of('legado.open-paragraph-reviews');
    return {
      onCreateMenu: (items: TextMenuItem[]): TextMenuItem[] => {
        const add: TextMenuItem = { content: '添加到替换规则', id: replaceId };
        const review: TextMenuItem = { content: '查看段评', id: reviewId };
        return paragraph > 0 && this.reviewEnabled(paragraph) && this.reviewTargets.has(paragraph) ? items.concat([add, review]) : items.concat([add]);
      },
      onMenuItemClick: (item: TextMenuItem, range: TextRange): boolean => {
        if (item.id.equals(reviewId)) {
          this.openSourceReviews(paragraph);
          return true;
        }
        if (!item.id.equals(replaceId)) return false;
        const selection = text.slice(range.start ?? 0, range.end ?? text.length).slice(0, 8192);
        if (selection.trim()) this.openReaderRules(selection);
        return true;
      }
    };
  }

  @Builder
  private buildReaderRulePanel() {
    Column({ space: 12 }) {
      this.buildPageBackHeader('替换规则', this.readerMenuPalette().title ?? this.readerMenuPalette().text, this.readerPanelColor(),
        () => this.closeReaderRules(), -1, this.readerMenuPalette().icon ?? '')
      Text('启停状态适用于符合规则范围的书籍。').width('100%').fontSize(13)
        .fontColor(this.readerMenuPalette().secondary)
      ReplaceRuleManager({ appColors: this.readerMenuPalette(), rules: $replaceRules, ready: this.replaceRulesReady,
        loadError: this.replaceLoadError, selectedText: this.readerRuleSelection, reduceMotion: this.reduceAppMotion() })
    }.width('100%').height('100%').padding({ left: 18, right: 18, top: this.mainPageTopPadding(), bottom: 12 + this.pageGestureInset() })
      .backgroundColor(this.readerBackgroundColor()).hitTestBehavior(HitTestMode.Default).zIndex(8)
      .transition(this.routeTransition('reader'))
  }

  private async setChapterReplacement(enabled: boolean): Promise<void> {
    const book = this.detailBook;
    const chapter = this.currentChapter;
    const original = this.originalChapterContent;
    if (book === null || chapter === null || original === null || this.contentLoading ||
      this.contentError.length > 0 || enabled === this.usesReplaceRules(book)) return;
    const updated = copyBook(book);
    updated.useReplaceRule = enabled;
    this.detailBook = updated;
    await this.openChapter(chapter, false, original);
  }

  private async openChapter(chapter: BookChapter, openAtEnd: boolean = false,
    existingText: ChapterContent | null = null, bookmark: ReaderBookmark | null = null,
    epubTarget: string = '', startChapterMedia: boolean = true, audioBlock: number = -1, seekFraction: number = -1): Promise<void> {
    // 分卷只用于目录分组；目录请求未结束时，由续读入口选择初始章节。
    if (chapter.isVolume || (this.currentPage === 'reader' && this.readerOpeningBook && this.tocLoading)) {
      return;
    }
    let book: Book | null = this.detailBook;
    const source: BookSource | null = this.readingSource;
    if (book === null) {
      this.tocError = '书籍尚未加载，无法读取正文';
      return;
    }
    if (LocalEpubService.isEpubBook(book)) {
      await this.openEpubChapter(book, chapter, openAtEnd, epubTarget);
      return;
    }
    // 切章前保存旧章位置；保存期间若已切换到其他书，则放弃本次旧请求。
    const requestedBook: Book = book;
    const originPage: string = this.currentPage;
    if (originPage === 'reader') this.saveCurrentReadingPosition();
    if (this.currentPage !== originPage || this.detailBook === null || !isSameBook(this.detailBook, requestedBook)) {
      return;
    }
    book = this.detailBook;
    const isLocal: boolean = this.isLocalBook(book);
    const matchedIndex = isLocal ? -1 : findSavedChapterIndex(book, this.chapters);
    const sameChapter: boolean = matchedIndex >= 0 ? this.chapters[matchedIndex].url === chapter.url :
      book.durChapterIndex === chapter.index;
    const restorePosition: number = sameChapter ? Math.max(0, book.durChapterPos) : 0;
    const textPosition = this.savedReaderTextPosition(sameChapter ? book : null, this.readerConfig.pageMode);
    const mixedPosition = sameChapter ? book.durChapterMixedPosition : undefined;
    const restoreAtEnd: boolean = openAtEnd && !sameChapter;
    const requestId: number = ++this.contentRequestId;
    this.resetChapterReviews();
    this.prefetchGeneration++;
    let loaded: boolean = false;
    this.cancelReaderRestore();
    this.restoringReaderPosition = true;
    this.readerScrollOffset = 0;
    this.readerResizeAnchor = 0;
    this.readerResizeAnchorAt = 0;
    this.clearChapterSearch();
    this.readerTextSelection = false;
    this.paragraphTops.clear();
    this.mixedBlockLayouts.clear();
    this.mixedResumePosition = null;
    // 旧章节高度不能用于新章节恢复，等待本次正文和视口重新上报布局。
    this.readerContentHeight = 0;
    this.readerScrollPercent = 0;
    this.readerViewportHeight = 0;
    this.readerViewportWidth = 0;
    const declaredMedia = isLocal ? '' : declaredChapterMedia(book.type, chapter.url) ||
      declaredChapterMedia(source?.bookSourceType ?? 0);
    this.readerMediaKind = declaredMedia;
    this.readerAudioKey = '';
    this.galleryPage = 0;
    this.galleryCount = 0;
    this.galleryHasPrevious = false;
    this.galleryHasNext = false;
    this.galleryFeedChapters.clear();
    this.activeMediaBlock = -1;
    this.galleryAtEnd = restoreAtEnd;
    this.currentChapter = chapter;
    this.contentTitle = chapter.title;
    this.originalChapterContent = null;
    this.replaceChapterError = '';
    this.chapterContent = '';
    this.contentParagraphs = [];
    this.resetPagedTurnVisual();
    this.clearReaderPages();
    this.readerPagedAnchor = -1;
    this.readerPageError = '';
    this.contentError = '';
    this.contentLoading = true;
    this.watchReaderLoad(requestId);
    this.contentFromCache = false;
    this.chapterMedia = null;
    this.visualChapter = null;
    this.videoCacheId = '';
    this.mediaBusy = false;
    this.currentPage = 'reader';
    if (originPage !== 'reader' || declaredMedia.length > 0) {
      this.readerPagerWidth = 0;
      this.readerPagerHeight = 0;
    }
    this.readerScroller.scrollEdge(Edge.Top);
    try {
      let content: ChapterContent;
      const cachedText = !isLocal && !declaredMedia && existingText === null ?
        this.getChapterCacheService().tryLoadChapter(book, chapter) : null;
      const probeMedia = !isLocal && existingText === null && cachedText === null;
      const cachedImages = probeMedia && startChapterMedia ?
        this.getChapterCacheService().loadImageChapterManifest(book, chapter) : null;
      const videoKey = probeMedia && startChapterMedia && (!declaredMedia || declaredMedia === 'video') ?
        videoCacheKey(book.origin, book.bookUrl, chapter.url) : '';
      const audioPath = probeMedia && (!declaredMedia || declaredMedia === 'audio') ?
        new VideoFileCache(this.appearanceContext()).localPath(this.chapterAudioCacheKey(book, chapter)) : '';
      if (cachedText !== null) {
        content = cachedText;
        this.contentFromCache = true;
      } else if (cachedImages !== null) {
        content = this.openCachedGallery(book, chapter, cachedImages);
      } else if (audioPath && source !== null) {
        const blocks: ChapterBlock[] = [{ kind: 'audio', url: chapter.url }];
        content = { title: chapter.title, text: '', media: { kind: 'audio', blocks: blocks } };
        this.contentFromCache = true;
      } else if (videoKey && new VideoFileCache(this.appearanceContext()).localPath(videoKey)) {
        this.videoCacheId = videoKey;
        NativeAudioService.shared.stop();
        this.visualChapter = {
          title: chapter.title, kind: 'video', pages: [],
          key: videoKey,
          loadImage: async () => { throw new Error('此章节没有图片'); },
          hasPrevious: this.findReadableChapterIndex(chapter.index - 1, -1) >= 0,
          hasNext: this.findReadableChapterIndex(chapter.index + 1, 1) >= 0
        };
        content = { title: chapter.title, text: '', media: { kind: 'video', blocks: [] } };
        this.contentFromCache = true;
      } else if (existingText !== null) {
        content = existingText;
      } else if (WebBookStore.isWebBook(book)) {
        content = await this.getWebBookStore().getChapterContent(book, chapter);
      } else if (isLocal) {
        content = await this.getLocalBookService().getChapterContent(book, chapter);
      } else {
        try {
          if (source === null || !this.jsReady) throw new Error('本章未缓存，网络书源尚未就绪');
          content = await this.loadOnlineChapter(source, book, chapter, this.chapters);
        } catch (error) {
          if (requestId !== this.contentRequestId || this.currentPage !== 'reader') return;
          const readImages = startChapterMedia ? this.getChapterCacheService().loadReadImageChapterManifest(book, chapter) : null;
          if (readImages === null) {
            const message: string = error instanceof Error ? error.message : String(error);
            throw new Error(`在线读取失败：${message}`);
          }
          content = this.openCachedGallery(book, chapter, readImages);
        }
      }
      if (requestId !== this.contentRequestId || this.currentPage !== 'reader') {
        return;
      }
      this.contentTitle = content.title;
      this.readerMediaKind = content.media?.kind === 'media' ? 'video' : content.media?.kind ?? '';
      if (content.media !== undefined && WebBookStore.isWebBook(book)) {
        this.capturedRestoreY = restoreAtEnd ? 10000000 : restorePosition;
        this.capturedPosition = restorePosition;
        this.chapterMedia = content.media;
      } else if (content.media !== undefined && source !== null) {
        this.chapterMedia = content.media;
        const blocks: ChapterBlock[] = content.media.blocks;
        const preferred = this.chapterPresentationKind(content.media, declaredMedia);
        const selectedAudio = !startChapterMedia && blocks[audioBlock]?.kind === 'audio';
        const indices = this.episodeIndices(blocks, preferred);
        const index: number = selectedAudio ? audioBlock : indices[restoreAtEnd ? indices.length - 1 : 0] ?? -1;
        if (index >= 0 && startChapterMedia) await this.openMediaBlock(index);
        if (index >= 0 && !startChapterMedia && preferred === 'audio') {
          this.readerMediaKind = 'audio';
          this.activeMediaBlock = index;
          this.readerAudioKey = this.chapterAudioItem(book, chapter, this.contentTitle, index,
            bookSourceCategory(source) === 4).key;
        }
        if (requestId !== this.contentRequestId || this.currentPage !== 'reader') return;
      }
      let displayText = content.text;
      if (content.media === undefined) {
        if (this.usesReplaceRules(book)) {
          await this.loadReplaceRules();
          if (requestId !== this.contentRequestId || this.currentPage !== 'reader') return;
          this.replaceChapterError = this.replaceLoadError;
          if (this.replaceRules.length > 0) {
            const rendered = await this.replaceService().applyChapter(this.replaceRules, book.name, book.origin,
              content.title, content.text);
            if (requestId !== this.contentRequestId || this.currentPage !== 'reader') return;
            this.contentTitle = rendered.title;
            displayText = rendered.text;
            this.replaceChapterError = rendered.error;
          }
        }
      }
      this.originalChapterContent = content;
      this.chapterContent = displayText;
      // ArkUI can coalesce the clear and refill on a fast chapter load. Scope reused nodes to the new content.
      this.readerBodyRequest = requestId;
      this.contentParagraphs = splitReaderParagraphs(displayText);
      let paragraphOffset = 0;
      this.paragraphOffsets = this.contentParagraphs.map((paragraph: string): number => {
        const start = paragraphOffset;
        paragraphOffset += paragraph.length;
        return start;
      });
      // 正文成功后保留同章位置；新章从首页开始，失败不覆盖上次阅读位置。
      if (!isLocal) {
        if (sameChapter && book.webChapterIndex === book.durChapterIndex) {
          book.webChapterIndex = chapter.index;
        } else {
          book.webChapterIndex = undefined;
          book.webChapterPosition = undefined;
        }
      }
      book.durChapterIndex = chapter.index;
      book.durChapterTitle = content.title;
      book.durChapterTocTitle = isLocal ? undefined : chapter.title;
      book.durChapterPos = restorePosition;
      if (!sameChapter || content.media !== undefined) book.durChapterTextOffset = undefined;
      if (!sameChapter || (content.media !== undefined && content.media.kind !== 'mixed')) {
        book.durChapterPageMode = undefined;
        book.durChapterMixedPosition = undefined;
      }
      book.durChapterTime = Date.now();
      if (!isLocal && content.media === undefined && !this.contentFromCache) {
        this.persistReadText(book, chapter, content);
      }
      this.detailBook = copyBook(book);
      // The new page can render while the serialized shelf/progress write completes.
      void this.saveBookProgress(this.detailBook, true, true);
      if (!isLocal && source !== null && content.media === undefined &&
        requestId === this.contentRequestId && this.currentPage === 'reader') {
        this.queueChapterPrefetch(source, book, chapter);
      }
      loaded = true;
      hilog.info(LOG_DOMAIN, LOG_TAG,
        'Content loaded');
    } catch (error) {
      if (requestId !== this.contentRequestId) {
        return;
      }
      const message: string = error instanceof Error ? error.message : JSON.stringify(error);
      this.contentError = `正文加载失败：${message}`;
    } finally {
      if (requestId === this.contentRequestId) {
        this.contentLoading = false;
        this.finishReaderLoad(requestId);
        if (loaded) this.loadChapterReviewMarkers();
        if (loaded && (this.chapterMedia === null || this.mixedScrollIsVisible())) {
          const fraction: number = seekFraction >= 0 ? seekFraction : restoreAtEnd ? 1 : -1;
          if (this.readerMixedChapter()) {
            this.restoreReaderPosition(restorePosition, requestId, fraction, -1, false,
              fraction < 0 ? mixedPosition : undefined);
          } else if (bookmark !== null && this.contentParagraphs.length > 0) {
            this.restoreBookmark(bookmark, requestId);
          } else if (this.readerConfig.pageMode === 1) {
            this.restorePagedReaderPosition(textPosition.position, requestId, fraction, fraction >= 0 ? -1 : textPosition.textOffset);
          } else {
            this.restoreReaderPosition(textPosition.position, requestId, fraction, fraction >= 0 ? -1 : textPosition.textOffset);
          }
        } else {
          this.restoringReaderPosition = false;
        }
      }
    }
  }

  private prefetchKey(book: Book, chapter: BookChapter): string {
    return JSON.stringify([book.origin, book.bookUrl, chapter.url]);
  }

  private openCachedGallery(book: Book, chapter: BookChapter, manifest: CachedImageChapter): ChapterContent {
    this.visualChapter = prepareCachedVisualChapter(this.appearanceContext(), book, chapter, manifest,
      this.findReadableChapterIndex(chapter.index - 1, -1) >= 0,
      this.findReadableChapterIndex(chapter.index + 1, 1) >= 0);
    this.contentFromCache = true;
    return { title: manifest.title, text: '', media: { kind: 'image', blocks: [] } };
  }

  private async loadOnlineChapter(source: BookSource, book: Book, chapter: BookChapter,
    chapters: BookChapter[]): Promise<ChapterContent> {
    const pending = this.pendingPrefetch.get(this.prefetchKey(book, chapter));
    if (pending !== undefined) {
      try {
        return await pending;
      } catch (_) {
        // 有些规则需要前台 ArkWeb，预取无法解析时仍允许正常打开。
      }
    }
    return this.contentService.getChapterContent(source, book, chapter, chapters, undefined, true, false, true);
  }

  private persistReadText(book: Book, chapter: BookChapter, content: ChapterContent): void {
    if (content.text.trim().length === 0) return;
    try {
      const cache = this.getChapterCacheService();
      book.cacheDir = cache.prepareCache(book);
      cache.saveChapter(book, chapter, content, 'automatic');
      this.markChapterCached(chapter.index);
    } catch (_) {
      // 磁盘写入失败不影响已经取得的正文。
    }
  }

  private queueChapterPrefetch(source: BookSource, book: Book, chapter: BookChapter): void {
    this.readerLastInteraction = Date.now();
    if (this.readerConfig.prefetchChapters === false || book.cacheDir === undefined ||
      declaredChapterMedia(source.bookSourceType) || declaredChapterMedia(book.type)) return;
    const generation: number = ++this.prefetchGeneration;
    const chapters: BookChapter[] = this.chapters.slice();
    const count = readerPrefetchCount(this.readerConfig.prefetchChapterCount);
    const neighbors = chapterPrefetchTargets(chapters, chapter.index, count);
    this.prefetchWork = this.prefetchWork.then(async () => {
      const cache: ChapterCacheService = this.getChapterCacheService();
      for (const target of neighbors) {
        if (!(await this.waitForChapterPrefetchIdle(generation))) return;
        if (cache.getTextChapterCacheKind(book, target) !== null) continue;
        const key = this.prefetchKey(book, target);
        const cancellation = new SourceRequestCancellation();
        this.chapterPrefetchRequest = cancellation;
        const pending = this.contentService.getChapterContent(source, book, target, chapters,
          undefined, true, true, true, cancellation);
        this.pendingPrefetch.set(key, pending);
        try {
          const content = await pending;
          if (!(await this.waitForChapterPrefetchIdle(generation))) return;
          if (content.media === undefined && content.text.trim().length > 0) {
            cache.saveChapter(book, target, content, 'automatic');
            this.markChapterCached(target.index);
            if (this.readerPaginationAttempt === key && this.readerPaginationTimer < 0) {
              this.readerPaginationAttempt = '';
              this.queueReaderPaginationWarmup();
            }
          }
        } catch (_) {
          // 本次失败后停止，避免授权到期或限流时继续请求邻章。
          return;
        } finally {
          this.pendingPrefetch.delete(key);
          if (this.chapterPrefetchRequest === cancellation) this.chapterPrefetchRequest = null;
        }
      }
    }).catch(() => {});
  }

  private cancelChapterPrefetch(): void {
    this.prefetchGeneration++;
    this.chapterPrefetchRequest?.cancel();
    this.chapterPrefetchRequest = null;
  }

  private async waitForChapterPrefetchIdle(generation: number): Promise<boolean> {
    while (this.chapterPrefetchActive(generation)) {
      const remaining = 800 - (Date.now() - this.readerLastInteraction);
      if (!this.contentLoading && !this.reviewBusy && !this.readerFingerDown && remaining <= 0) return true;
      const delay = Math.max(100, remaining);
      await new Promise<void>((resolve) => { setTimeout(() => resolve(), delay); });
    }
    return false;
  }

  private chapterPrefetchActive(generation: number): boolean {
    return generation === this.prefetchGeneration && this.appPageVisible &&
      this.currentPage === 'reader' && !this.cacheClearing && !this.downloading;
  }

  /** 媒体沿用当前目录和章节身份，播放器与图片查看器留在应用内。 */
  private async openMediaBlock(index: number, selectImage: boolean = false): Promise<void> {
    const source: BookSource | null = this.readingSource;
    const book: Book | null = this.detailBook;
    const chapter: BookChapter | null = this.currentChapter;
    const blocks: ChapterBlock[] | undefined = this.chapterMedia?.blocks;
    const block: ChapterBlock | undefined = blocks?.[index];
    if (this.mediaBusy || source === null || book === null || chapter === null ||
      blocks === undefined || !block?.url) return;
    if (this.mixedScrollIsVisible()) void this.saveCurrentReadingPosition();
    const generation: number = this.contentRequestId;
    this.mediaBusy = true;
    this.contentError = '';
    this.activeMediaBlock = index;
    if (block.kind === 'audio' || block.kind === 'video' || block.kind === 'media') {
      this.readerMediaKind = block.kind === 'audio' ? 'audio' : 'video';
    }
    try {
      if (block.kind === 'audio') {
        const localPath = index === this.episodeIndices(blocks, 'audio')[0] ?
          new VideoFileCache(this.appearanceContext()).localPath(this.chapterAudioCacheKey(book, chapter)) : '';
        const cacheKey = this.canCachePrimaryAudio(source, book, chapter, blocks, index) ? this.chapterAudioCacheKey(book, chapter) : '';
        const stream = localPath ? null : await resolveChapterStream(this.evaluator, source, block.url, true);
        if (generation !== this.contentRequestId || this.currentPage !== 'reader') return;
        const item = this.chapterAudioItem(book, chapter, this.episodeTitle(this.contentTitle, blocks, index), index,
          bookSourceCategory(source) === 4);
        const navigation = this.chapterAudioNavigation(source, copyBook(book), this.chapters.slice(), chapter, blocks, index);
        this.activeMediaBlock = index;
        this.visualChapter = null;
        this.readerAudioKey = item.key;
        NativeAudioService.shared.startStream(item, stream?.url ?? '', stream?.headers ?? {}, navigation, localPath, cacheKey);
      } else {
        const visual: VisualChapter = await prepareVisualChapter(this.evaluator, source, book, chapter,
          this.episodeTitle(this.contentTitle, blocks, index), blocks, index, selectImage,
          this.findReadableChapterIndex(chapter.index - 1, -1) >= 0,
          this.findReadableChapterIndex(chapter.index + 1, 1) >= 0, true, this.appearanceContext());
        if (generation !== this.contentRequestId || this.currentPage !== 'reader') return;
        if (visual.kind === 'video') {
          this.activeMediaBlock = index;
          NativeAudioService.shared.stop();
        }
        this.videoCacheId = visual.kind === 'video' &&
          (this.chapterMedia?.kind === 'video' || this.chapterMedia?.kind === 'media' ||
            declaredChapterMedia(source.bookSourceType) === 'video' || declaredChapterMedia(book.type, chapter.url) === 'video') &&
          index === this.episodeIndices(blocks, 'video')[0] ?
          videoCacheKey(book.origin, book.bookUrl, chapter.url) : '';
        this.visualChapter = visual;
      }
    } catch (error) {
      if (generation === this.contentRequestId) {
        this.contentError = error instanceof Error ? error.message : '媒体加载失败';
      }
    } finally {
      if (generation === this.contentRequestId) this.mediaBusy = false;
    }
  }

  private chapterAudioCacheKey(book: Book, chapter: BookChapter): string {
    return audioBookmarkKey(JSON.stringify([book.origin, book.bookUrl, chapter.url, 'offlineAudio']));
  }

  private canCachePrimaryAudio(source: BookSource, book: Book, chapter: BookChapter, blocks: ChapterBlock[],
    index: number): boolean {
    return index >= 0 && (declaredChapterMedia(book.type, chapter.url) === 'audio' ||
      declaredChapterMedia(source.bookSourceType) === 'audio' ||
      blocks.every((block: ChapterBlock): boolean => block.kind === 'audio')) && index === this.episodeIndices(blocks, 'audio')[0];
  }

  private canManageAudioCache(): boolean {
    const chapter = this.currentChapter;
    const book = this.detailBook;
    const source = this.readingSource;
    return chapter !== null && book !== null && source !== null &&
      this.canCachePrimaryAudio(source, book, chapter, this.chapterMedia?.blocks ?? [], this.activeMediaBlock);
  }

  private hasAudioCache(_revision: number): boolean {
    const book = this.detailBook;
    const chapter = this.currentChapter;
    return book !== null && chapter !== null && new VideoFileCache(this.appearanceContext())
      .localPath(this.chapterAudioCacheKey(book, chapter)).length > 0;
  }

  private async manageAudioCache(): Promise<void> {
    const book = this.detailBook;
    const chapter = this.currentChapter;
    const source = this.readingSource;
    const address = this.chapterMedia?.blocks[this.activeMediaBlock]?.url;
    if (!this.canManageAudioCache() || this.audioCacheBusy || book === null || chapter === null ||
      source === null || !address) return;
    const cache = new VideoFileCache(this.appearanceContext());
    const key = this.chapterAudioCacheKey(book, chapter);
    const generation = this.contentRequestId;
    this.audioCacheBusy = true;
    try {
      if (!cache.localPath(key)) {
        const stream = await resolveChapterStream(this.evaluator, source, address, true);
        await cache.download(key, stream, (_bytes: number): void => {}, 'audio');
        if (generation === this.contentRequestId) this.showOperationNotice('已缓存音频，下次可离线播放');
      } else {
        const selection = await this.getUIContext().getPromptAction().showActionMenu({ title: '离线音频',
          buttons: [{ text: '导出原音频', color: '#FF000000' }, { text: '删除离线缓存', color: '#FFB3261E' }] });
        if (generation !== this.contentRequestId) return;
        if (selection.index === 0) await cache.export(key, chapter.title, false, (_percent: number): void => {});
        if (selection.index === 1) {
          cache.remove(key);
          this.showOperationNotice('已删除音频缓存');
        }
      }
    } catch (error) {
      if (generation === this.contentRequestId && (error as BusinessError).code !== 100001) {
        this.showOperationNotice(error instanceof Error ? error.message : '音频缓存操作失败');
      }
    } finally {
      this.audioCacheRevision++;
      this.audioCacheBusy = false;
    }
  }

  private chapterAudioItem(book: Book, chapter: BookChapter, title: string, index: number,
    music: boolean): AudioPresentation {
    return { title: title, author: book.author || book.name, music: music,
      key: audioBookmarkKey(JSON.stringify([book.origin, book.bookUrl, chapter.index, 'playAudio', index])) };
  }

  private chapterPresentationKind(media: ChapterMedia, declared: string): string {
    if (media.kind === 'comic' || media.kind === 'image') return 'image';
    if (media.kind === 'media') return 'video';
    if (media.kind !== 'mixed') return media.kind;
    if (media.blocks.some((block: ChapterBlock) => block.kind === 'text') &&
      media.blocks.some((block: ChapterBlock) => block.kind !== 'text' && block.kind !== 'image')) return 'mixed';
    if (media.blocks.some((block: ChapterBlock) => block.kind === 'image') &&
      media.blocks.every((block: ChapterBlock) => block.kind === 'text' || block.kind === 'image')) return 'image';
    return declared;
  }

  private episodeIndices(blocks: ChapterBlock[], kind: string): number[] {
    const indices: number[] = [];
    for (let index = 0; index < blocks.length; index++) {
      const block = blocks[index];
      if (block.url && (block.kind === kind || (kind === 'video' && block.kind === 'media'))) indices.push(index);
    }
    return indices;
  }

  private episodeTitle(title: string, blocks: ChapterBlock[], index: number): string {
    const kind = blocks[index]?.kind === 'media' ? 'video' : blocks[index]?.kind;
    if (kind !== 'video' && kind !== 'audio') return title;
    const indices = this.episodeIndices(blocks, kind);
    return indices.length > 1 ? `${title} · 第 ${indices.indexOf(index) + 1} 集` : title;
  }

  private nearbyEpisode(blocks: ChapterBlock[], kind: string, index: number, direction: number): number {
    const indices = this.episodeIndices(blocks, kind);
    const current = indices.indexOf(index);
    if (current < 0) return -1;
    return indices[current + direction] ?? -1;
  }

  private chapterAudioNavigation(source: BookSource, book: Book, chapters: BookChapter[], active: BookChapter,
    blocks: ChapterBlock[], activeBlock: number): AudioStreamNavigation {
    const previous = chapters.slice().reverse().find((entry: BookChapter) => !entry.isVolume && entry.index < active.index);
    const next = chapters.find((entry: BookChapter) => !entry.isVolume && entry.index > active.index);
    return {
      hasPrevious: this.nearbyEpisode(blocks, 'audio', activeBlock, -1) >= 0 || previous !== undefined,
      hasNext: this.nearbyEpisode(blocks, 'audio', activeBlock, 1) >= 0 || next !== undefined,
      load: async (direction: number): Promise<AudioStream> => {
        const inline = this.nearbyEpisode(blocks, 'audio', activeBlock, direction);
        const target = inline >= 0 ? active : direction < 0 ? previous : next;
        if (target === undefined) throw new Error('没有相邻剧集');
        const audioPath = new VideoFileCache(this.appearanceContext()).localPath(this.chapterAudioCacheKey(book, target));
        const cachedContent: ChapterContent = { title: target.title, text: '',
          media: { kind: 'audio', blocks: [{ kind: 'audio', url: target.url }] } };
        const content = inline >= 0 ? null : audioPath ? cachedContent :
          await this.loadOnlineChapter(source, copyBook(book), target, chapters);
        const nextBlocks = content === null ? blocks : (content.media?.blocks ?? []);
        const indices = this.episodeIndices(nextBlocks, 'audio');
        const index = inline >= 0 ? inline : indices[direction < 0 ? indices.length - 1 : 0] ?? -1;
        if (index < 0) throw new Error('剧集没有可播放的音频');
        const localPath = index === indices[0] ? audioPath : '';
        const stream = localPath ? null : await resolveChapterStream(this.evaluator, source, nextBlocks[index].url ?? '', true);
        const title = this.episodeTitle(content?.title || target.title, nextBlocks, index);
        const item = this.chapterAudioItem(book, target, title, index, bookSourceCategory(source) === 4);
        return {
          item: item, address: stream?.url ?? '', headers: stream?.headers ?? {}, localPath: localPath,
          cacheKey: this.canCachePrimaryAudio(source, book, target, nextBlocks, index) ?
            this.chapterAudioCacheKey(book, target) : '',
          navigation: this.chapterAudioNavigation(source, book, chapters, target, nextBlocks, index),
          onStarted: (): void => {
            if (content !== null) this.followAudioChapter(book, active, target, content, index);
            else if (this.currentPage === 'reader' && this.detailBook !== null && isSameBook(this.detailBook, book) &&
              this.currentChapter?.url === active.url) {
              this.activeMediaBlock = index;
              this.readerAudioKey = item.key;
            }
          }
        };
      }
    };
  }

  private followAudioChapter(book: Book, previous: BookChapter, chapter: BookChapter, content: ChapterContent,
    index: number): void {
    if (this.currentPage === 'reader' && this.detailBook !== null && isSameBook(this.detailBook, book)) {
      if (!this.contentLoading && this.currentChapter?.url === previous.url) {
        this.openChapter(chapter, false, content, null, '', false, index).catch(() => {});
      }
      return;
    }
    const saved = this.findShelfBook(book);
    if (saved !== null) {
      const updated = copyBook(saved);
      updated.durChapterIndex = chapter.index;
      updated.durChapterTitle = content.title || chapter.title;
      updated.durChapterTocTitle = chapter.title;
      updated.durChapterTime = Date.now();
      updated.durChapterPos = 0;
      updated.durChapterTextOffset = undefined;
      updated.durChapterPageMode = undefined;
      updated.durChapterMixedPosition = undefined;
      this.saveBookProgress(updated, true).catch(() => {});
    }
  }

  private speechChapter(book: Book, chapter: BookChapter, title: string, paragraphs: string[], offset: number): SpeechChapter {
    return { item: { title: title, author: book.author || book.name,
      key: audioBookmarkKey(JSON.stringify([book.origin, book.bookUrl, chapter.index, 'readerSpeech'])) },
      bookKey: this.speechReaderKey, chapterIndex: chapter.index, paragraphs: paragraphs, offset: offset };
  }

  private readAloud(): void {
    const book = this.detailBook;
    const chapter = this.currentChapter;
    if (book === null || chapter === null || this.contentParagraphs.length === 0) return;
    const chapters = this.chapters.slice();
    const source = this.readingSource;
    const snapshot = copyBook(book);
    const rules = this.usesReplaceRules(book) ? this.replaceRules.slice() : [];
    const replacement = this.replaceService();
    const key = audioBookmarkKey(JSON.stringify([book.origin, book.bookUrl, 'readerSpeech']));
    const revision = ++this.speechReaderRevision;
    this.speechReaderBook = snapshot;
    this.speechReaderKey = key;
    this.speechFollowChapter = chapter.index;
    this.speechNextContent = null;
    const page = this.readerPages[this.readerPageIndex];
    const offset = this.readerConfig.pageMode === 1 ? page?.startOffset ?? 0 : this.currentBookmarkOffset();
    NativeAudioService.shared.startReaderSpeech(this.speechChapter(snapshot, chapter, this.contentTitle,
      this.contentParagraphs.slice(), offset), async (index: number): Promise<SpeechChapter | null> => {
      const next = chapters.find((entry: BookChapter) => !entry.isVolume && entry.index > index);
      if (next === undefined) return null;
      let text: ChapterContent;
      if (LocalEpubService.isEpubBook(snapshot)) {
        text = await this.getLocalEpubService().getChapterContent(snapshot, next);
      } else if (WebBookStore.isWebBook(snapshot)) {
        text = await this.getWebBookStore().getChapterContent(snapshot, next);
      } else if (this.isLocalBook(snapshot)) {
        text = await this.getLocalBookService().getChapterContent(snapshot, next);
      } else {
        const cached = this.getChapterCacheService().tryLoadChapter(snapshot, next);
        if (cached !== null) text = cached;
        else if (source !== null) text = await this.loadOnlineChapter(source, snapshot, next, chapters);
        else throw new Error('下一章未缓存，书源不可用');
      }
      if (text.media !== undefined) throw new Error('下一章不是文字章节');
      const raw = text;
      if (rules.length > 0) {
        const rendered = await replacement.applyChapter(rules, snapshot.name, snapshot.origin, text.title, text.text);
        text = { title: rendered.title, text: rendered.text };
      }
      if (this.speechReaderRevision !== revision) return null;
      this.speechNextContent = raw;
      return this.speechChapter(snapshot, next, text.title, splitReaderParagraphs(text.text), 0);
    });
  }

  private speechMatchesReader(): boolean {
    const book = this.detailBook;
    return this.currentPage === 'reader' && this.playback.speech && this.playback.speechBook === this.speechReaderKey &&
      book !== null && this.speechReaderBook !== null && isSameBook(book, this.speechReaderBook);
  }

  private followSpeech(): void {
    if (!this.speechMatchesReader() || this.contentLoading || this.readerTextSelection || this.chapterSearchVisible ||
      this.readerRulesVisible || this.playback.phase !== 'playing') return;
    const index = this.playback.speechChapter;
    const offset = this.playback.speechOffset;
    if (index === undefined || offset === undefined) return;
    if (this.currentChapter?.index !== index) {
      if (this.currentChapter?.index !== this.speechFollowChapter || this.speechNextContent === null) return;
      const next = this.chapters.find((chapter: BookChapter) => chapter.index === index && !chapter.isVolume);
      if (next === undefined) return;
      const content = this.speechNextContent;
      this.speechNextContent = null;
      this.speechFollowChapter = index;
      this.openChapter(next, false, content).then(() => this.followSpeech());
      return;
    }
    if (this.readerConfig.pageMode === 1) {
      this.showReaderOffset(offset);
    } else {
      const top = this.paragraphTops.get(paragraphForReaderOffset(this.contentParagraphs, offset));
      if (top !== undefined && (top < this.readerScrollOffset || top >= this.readerScrollOffset + this.readerViewportHeight)) {
        this.readerScroller.scrollTo({ xOffset: 0, yOffset: Math.max(0, top - 16), animation: false });
      }
    }
  }

  private openChapterAt(index: number, openAtEnd: boolean = false): void {
    if (this.contentLoading) {
      return;
    }
    const target: number = this.findReadableChapterIndex(index, openAtEnd ? -1 : 1);
    if (target >= 0) {
      this.openChapter(this.chapters[target], openAtEnd);
    }
  }

  private cacheOperationBlocked(): boolean {
    return this.downloading || this.contentLoading || this.tocLoading || this.bookDownloads.isActive();
  }

  private openSettingsPage(): void {
    this.settingsSection = '';
    this.currentPage = 'settings';
  }

  private async loadSpeechSettings(): Promise<void> {
    if (this.speechSettingsBusy) return;
    this.speechSettingsBusy = true;
    this.speechSettingsMessage = '';
    try {
      this.speechSettings = await NativeAudioService.shared.loadSpeechSettings();
    } catch (_) {
      this.speechSettingsMessage = '无法读取朗读设置';
    } finally {
      this.speechSettingsBusy = false;
    }
  }

  private async setSpeechSettings(voice: number, timerMinutes: number, speed: number = this.speechSettings.speed ?? 1,
    continuous: boolean = this.speechSettings.continuous ?? true, sourceId: string = this.speechSettings.sourceId ?? ''): Promise<void> {
    if (this.speechSettingsBusy) return;
    this.speechSettingsBusy = true;
    this.speechSettingsMessage = '';
    const next: SpeechSettings = { voice: voice, timerMinutes: timerMinutes, speed: speed, continuous: continuous,
      sourceId: sourceId || undefined };
    try {
      await NativeAudioService.shared.saveSpeechSettings(next);
      this.speechSettings = next;
    } catch (_) {
      this.speechSettingsMessage = '无法保存朗读设置，请重试';
    } finally {
      this.speechSettingsBusy = false;
    }
  }

  private speechSourceStore(): SpeechSourceStore {
    return new SpeechSourceStore(this.getUIContext().getHostContext() as common.UIAbilityContext);
  }

  private async openSpeechSources(): Promise<void> {
    this.settingsSection = 'speechSources';
    this.speechSourceInputMode = '';
    this.speechSourceInput = '';
    await this.updateSpeechSources(() => this.speechSourceStore().load(), '');
  }

  private async updateSpeechSources(operation: () => Promise<SpeechSource[]>, message: string): Promise<void> {
    if (this.speechSourceBusy) return;
    this.speechSourceBusy = true;
    this.speechSourceError = false;
    this.speechSourceMessage = '';
    try {
      this.speechSources = await operation();
      this.speechSourceInputMode = '';
      this.speechSourceInput = '';
      this.speechSourceMessage = message.length > 0 ? `${message}，当前共 ${this.speechSources.length} 个音源` : '';
    } catch (error) {
      this.speechSourceError = true;
      this.speechSourceMessage = error instanceof Error ? error.message : '音源操作失败，请重试';
    } finally {
      this.speechSourceBusy = false;
    }
  }

  private selectSpeechSource(id: string): Promise<void> {
    return this.setSpeechSettings(this.speechSettings.voice, this.speechSettings.timerMinutes,
      this.speechSettings.speed ?? 1, this.speechSettings.continuous ?? true, id);
  }

  private confirmRemoveSpeechSource(source: SpeechSource): void {
    this.getUIContext().showAlertDialog({
      title: '删除朗读音源',
      message: `删除「${source.name}」？如果正在使用，将切换到系统朗读。`,
      primaryButton: { value: '取消', action: () => {} },
      secondaryButton: { value: '删除', action: () => {
        this.updateSpeechSources(async () => {
          if (this.speechSettings.sourceId === source.id) {
            await this.selectSpeechSource('');
            if (this.speechSettings.sourceId === source.id) throw new Error('切换系统朗读失败');
          }
          return this.speechSourceStore().remove(source.id);
        }, '已删除音源');
      } }
    });
  }

  private speechSourceName(): string {
    const id = this.speechSettings.sourceId;
    if (!id) return '系统朗读';
    return this.speechSources.find(source => source.id === id)?.name ?? '网络音源';
  }

  /** 同步读取沙盒统计；任何失败都明确展示，不用 Preferences 中的旧数量代替实际文件。 */
  private refreshCacheManagement(): void {
    if (this.cacheClearing) {
      return;
    }
    this.cacheLoading = true;
    try {
      const cache: ChapterCacheService = this.getChapterCacheService();
      const items: BookCacheView[] = [];
      for (const book of this.shelfBooks) {
        if (this.isLocalBook(book)) {
          continue;
        }
        const stats: CacheStats = cache.getBookCacheStats(book);
        if (cacheStatsTotalBytes(stats) > 0 || stats.chapterCount > 0 || stats.tocCount > 0) {
          items.push({ book: copyBook(book), stats: stats });
        }
      }
      this.cacheSummary = cache.getNetworkCacheStats();
      this.cacheBookStats = items;
    } catch (error) {
      const message: string = error instanceof Error ? error.message : String(error);
      this.cacheMessage = `缓存统计失败：${message}`;
      this.cacheMessageIsError = true;
    } finally {
      this.cacheLoading = false;
    }
  }

  private confirmCacheClear(action: string, book?: Book): void {
    if (!this.shelfReady || this.shelfSaving || this.cacheClearing || this.cacheOperationBlocked()) {
      return;
    }
    let title: string = '清理缓存';
    let message: string = '';
    if (action === 'bookChapters' && book !== undefined) {
      title = '清理本书正文和图片';
      message = `删除《${book.name}》自动缓存和主动下载的正文与图片，保留目录、书架记录和阅读进度。`;
    } else if (action === 'bookToc' && book !== undefined) {
      title = '清理本书目录';
      message = `仅删除《${book.name}》的目录快照；正文保留，但离线目录需要联网重建。`;
    } else if (action === 'bookAll' && book !== undefined) {
      title = '清理本书全部缓存';
      message = `删除《${book.name}》的目录和正文缓存，保留书架记录、阅读进度及本地导入文件。`;
    } else if (action === 'allChapters') {
      title = '清理全部正文和图片';
      message = '删除自动缓存和主动下载的正文与图片，包括已移出书架的书籍。目录和阅读进度会保留。';
    } else if (action === 'allTocs') {
      title = '清理全部目录缓存';
      message = '删除所有网络目录快照，正文保留；离线目录需要联网重建。';
    } else if (action === 'allMedia') {
      title = '清理离线音视频';
      message = '删除自动保留和主动下载的离线音视频。已导出到系统文件的副本会保留。';
    } else if (action === 'allNetwork') {
      title = '清空全部网络缓存';
      message = '删除网络目录、正文、图片、离线音视频和残留文件。书架、书源、阅读进度和本地书籍会保留。';
    } else {
      return;
    }
    this.getUIContext().showAlertDialog({
      title: title,
      message: message,
      primaryButton: { value: '取消', action: () => {} },
      secondaryButton: {
        value: '确认清理',
        fontColor: '#FFC23B30',
        action: () => {
          this.clearCache(action, book);
        }
      }
    });
  }

  /** 文件先清理，再保存书架元数据；若后者失败，界面仍按实际文件状态更新并明确报警。 */
  private async clearCache(action: string, book?: Book): Promise<void> {
    if (!this.shelfReady || this.shelfStore === null || this.shelfSaving || this.cacheClearing ||
      this.cacheOperationBlocked()) {
      return;
    }
    this.cancelChapterPrefetch();
    this.cacheClearing = true;
    this.shelfSaving = true;
    this.cacheMessage = '正在清理网络缓存…';
    this.cacheMessageIsError = false;
    let nextBooks: Book[] = this.shelfBooks.map((item: Book) => item);
    try {
      const cache: ChapterCacheService = this.getChapterCacheService();
      if (action === 'allMedia') {
        const removed = await new VideoFileCache(this.appearanceContext()).clear();
        this.audioCacheRevision++;
        this.cacheMessage = '';
        this.showOperationNotice(`已清理 ${removed} 个离线音视频文件`);
        return;
      }
      if (book !== undefined) {
        const saved: Book | null = this.findShelfBook(book);
        if (saved === null) {
          throw new Error('该书已不在书架，不能按书清理；可使用全部网络缓存清理');
        }
        const target: Book = copyBook(saved);
        if (action === 'bookChapters') {
          cache.clearBookChapters(target);
        } else if (action === 'bookToc') {
          cache.clearBookToc(target);
        } else if (action === 'bookAll') {
          cache.clearBookCache(target);
        } else {
          throw new Error('未知的单书缓存清理类型');
        }
        nextBooks = this.shelfBooks.map((item: Book) => isSameBook(item, target) ? copyBook(target) : item);
      } else {
        if (action === 'allChapters') {
          cache.clearAllChapters();
        } else if (action === 'allTocs') {
          cache.clearAllTocs();
        } else if (action === 'allNetwork') {
          await new VideoFileCache(this.appearanceContext()).clear();
          this.audioCacheRevision++;
          cache.clearAllNetworkCaches();
        } else {
          throw new Error('未知的全部缓存清理类型');
        }
        if (action === 'allChapters' || action === 'allNetwork') {
          nextBooks = this.shelfBooks.map((item: Book) => {
            if (this.isLocalBook(item)) {
              return item;
            }
            const updated: Book = copyBook(item);
            updated.cachedChapterCount = 0;
            if (action === 'allNetwork') {
              updated.cacheDir = undefined;
            }
            return updated;
          });
        }
      }

      let persistenceError: string = '';
      if (action !== 'bookToc' && action !== 'allTocs') {
        try {
          const write = this.shelfStore.saveBooks(nextBooks, true);
          this.shelfWrite = write.then(() => {}, () => {});
          nextBooks = await write;
        } catch (error) {
          persistenceError = error instanceof Error ? error.message : String(error);
        }
      }
      // 即使元数据落盘失败，也不能继续显示已删除的正文和旧缓存路径。
      this.shelfBooks = nextBooks;
      if (this.detailBook !== null) {
        for (const item of nextBooks) {
          if (isSameBook(item, this.detailBook)) {
            this.detailBook = copyBook(item);
            break;
          }
        }
      }
      this.refreshCachedChapterIndexes();
      if (persistenceError.length > 0) {
        this.cacheMessage = `缓存文件已清理，但书架缓存信息保存失败：${persistenceError}`;
        this.cacheMessageIsError = true;
      } else {
        this.cacheMessage = '';
        this.showOperationNotice('缓存清理完成');
      }
    } catch (error) {
      const message: string = error instanceof Error ? error.message : String(error);
      this.cacheMessage = `缓存清理未完成：${message}；请刷新统计后重试`;
      this.cacheMessageIsError = true;
    } finally {
      this.shelfSaving = false;
      this.cacheClearing = false;
      this.refreshCacheManagement();
    }
  }

  private setError(message: string): void {
    this.status = message;
    this.statusIsError = true;
  }

  @Builder
  private buildSourceLinkImport() {
    Column({ space: 10 }) {
      TextInput({ text: this.sourceLink, placeholder: 'HTTP 或 HTTPS 书源 JSON 链接' })
        .width('100%')
        .type(InputType.URL)
        .enabled(!this.sourceImporting)
        .onChange((value: string) => { this.sourceLink = value; })
      Row({ space: 8 }) {
        Button(this.sourceImporting ? '读取中…' : '读取书源', { buttonStyle: ButtonStyleMode.NORMAL })
          .attributeModifier(this.actionGlass(true))
          .layoutWeight(1)
          .enabled(this.sourceReady && !this.sourceImporting && !this.sourceSaving &&
            !this.searching && !this.exploring && this.sourceLink.trim().length > 0)
          .onClick(() => this.importSourceLink())
        Button('取消链接导入', { buttonStyle: ButtonStyleMode.NORMAL })
          .attributeModifier(this.actionGlass())
          .enabled(!this.sourceImporting)
          .onClick(() => this.closeSourceLink())
      }
      .width('100%')
    }
    .width('100%').transition(this.appReveal(-6))
  }

  private canUseSourceBatchActions(): boolean {
    return !this.sourceSaving && !this.sourceChecking && !this.sourceExporting && !this.sourceFavoritesSaving;
  }

  private selectedSourcesAreFavorites(): boolean {
    if (this.selectedSourceUrls.length === 0) return false;
    const favorites = new Set<string>(this.favoriteSourceUrls);
    return this.selectedSourceUrls.every((url: string): boolean => favorites.has(url));
  }

  @Builder
  private buildSourceBatchControls() {
    Column({ space: 6 }) {
      Row({ space: 6 }) {
        Button('全选').layoutWeight(1).attributeModifier(this.actionGlass())
          .enabled(this.getFilteredImportedSources().length > 0).onClick(() => this.selectFilteredSources())
        Button('反选').layoutWeight(1).attributeModifier(this.actionGlass())
          .enabled(this.getFilteredImportedSources().length > 0).onClick(() => this.selectFilteredSources(true))
        Button(this.sourceExporting ? '导出中' : '导出').layoutWeight(1).attributeModifier(this.actionGlass())
          .enabled(this.selectedSourceUrls.length > 0 && !this.sourceImporting)
          .onClick(() => { void this.exportSelectedSources(); })
        Button('删除').layoutWeight(1).attributeModifier(this.actionGlass(false, true))
          .enabled(this.selectedSourceUrls.length > 0).onClick(() => this.confirmSourceBatchDelete())
      }.width('100%').constraintSize({ minHeight: 44 }).enabled(this.canUseSourceBatchActions())
      Row({ space: 6 }) {
        Button('置顶').layoutWeight(1).attributeModifier(this.actionGlass())
          .onClick(() => { void this.manageSelectedSources('top', '置顶'); })
        Button('置底').layoutWeight(1).attributeModifier(this.actionGlass())
          .onClick(() => { void this.manageSelectedSources('bottom', '置底'); })
        Button('分组').layoutWeight(1).attributeModifier(this.actionGlass()).onClick(() => {
          this.sourceGroupOpen = !this.sourceGroupOpen;
          this.sourceGroupInput = this.sourceGroupFilter ?? '';
          this.sourceCheckOpen = false;
        })
        Button(this.selectedSourcesAreFavorites() ? '取消收藏' : '收藏').layoutWeight(1)
          .attributeModifier(this.actionGlass()).padding({ left: 2, right: 2 })
          .enabled(this.canChangeSourceFavorites())
          .onClick(() => { void this.setSourceFavorites(this.selectedSourceUrls); })
      }.width('100%').constraintSize({ minHeight: 44 })
        .enabled(this.canUseSourceBatchActions() && this.selectedSourceUrls.length > 0)
      Row({ space: 6 }) {
        Button('启用').layoutWeight(1).attributeModifier(this.actionGlass())
          .enabled(this.selectedSourceUrls.length > 0).onClick(() => { void this.manageSelectedSources('enable', '启用'); })
        Button('禁用').layoutWeight(1).attributeModifier(this.actionGlass())
          .enabled(this.selectedSourceUrls.length > 0).onClick(() => { void this.manageSelectedSources('disable', '禁用'); })
        Button('校验').layoutWeight(1).attributeModifier(this.actionGlass())
          .enabled(this.getFilteredImportedSources().length > 0 || this.selectedSourceUrls.length > 0)
          .onClick(() => {
            this.sourceCheckOpen = !this.sourceCheckOpen;
            if (this.sourceCheckOpen) this.sourceCheckUseFilter = this.selectedSourceUrls.length === 0;
            this.refreshSourceCheckSelection();
            this.sourceGroupOpen = false;
            this.sourceMessage = '';
          })
      }.width('100%').constraintSize({ minHeight: 44 }).enabled(this.canUseSourceBatchActions())
      if (this.sourceGroupOpen) {
        Column({ space: 8 }) {
          TextInput({ text: this.sourceGroupInput, placeholder: '输入分组名，多个用逗号隔开' })
            .width('100%').maxLength(256).onChange((value: string) => { this.sourceGroupInput = value; })
          Row({ space: 8 }) {
            Button('添加分组', { buttonStyle: ButtonStyleMode.NORMAL }).attributeModifier(this.actionGlass()).layoutWeight(1)
              .onClick(() => this.updateSelectedSourceGroups(true))
            Button('移除分组', { buttonStyle: ButtonStyleMode.NORMAL }).attributeModifier(this.actionGlass()).layoutWeight(1)
              .onClick(() => this.updateSelectedSourceGroups(false))
          }.width('100%').enabled(this.selectedSourceUrls.length > 0 && !this.sourceSaving && !!this.sourceGroupInput.trim())
        }.width('100%').transition(this.appReveal(-6))
      }
      if (this.sourceCheckOpen) {
        Column({ space: 8 }) {
        Row({ space: 8 }) {
          Button(`当前筛选（${this.getFilteredImportedSources().length}）`, { buttonStyle: ButtonStyleMode.NORMAL })
            .attributeModifier(this.actionGlass(this.sourceCheckUseFilter)).layoutWeight(1)
            .accessibilitySelected(this.sourceCheckUseFilter)
            .onClick(() => { this.sourceCheckUseFilter = true; this.refreshSourceCheckSelection(); })
          Button(`已勾选（${this.selectedSourceUrls.length}）`, { buttonStyle: ButtonStyleMode.NORMAL })
            .attributeModifier(this.actionGlass(!this.sourceCheckUseFilter)).layoutWeight(1)
            .accessibilitySelected(!this.sourceCheckUseFilter)
            .onClick(() => { this.sourceCheckUseFilter = false; this.refreshSourceCheckSelection(); })
        }.width('100%').enabled(!this.sourceChecking && !this.sourceSaving)
        if (!this.sourceChecking) {
          Column({ space: 8 }) {
            Text('校验公开搜索。填两个不同的书名可复核失效，待复核项会保留。')
              .width('100%').fontSize(13).fontColor(this.activeAppColors().secondary)
            TextInput({ text: this.sourceCheckKeyword, placeholder: '输入用于搜索的书名' })
              .width('100%').maxLength(100).enabled(!this.sourceChecking)
              .onChange((value: string) => { this.sourceCheckKeyword = value; this.resetSourceChecks(); })
            TextInput({ text: this.sourceCheckRepeatKeyword, placeholder: '另一个书名（用于复核 HTTP 410）' })
              .width('100%').maxLength(100).enabled(!this.sourceChecking)
              .onChange((value: string) => { this.sourceCheckRepeatKeyword = value; this.resetSourceChecks(); })
          }.width('100%').transition(this.appReveal(-6))
        }
        Row({ space: 8 }) {
          if (this.sourceChecking) {
            Button(this.sourceCheckPaused ? '继续校验' : '暂停校验', { buttonStyle: ButtonStyleMode.NORMAL })
              .attributeModifier(this.actionGlass()).constraintSize({ minHeight: 44 }).layoutWeight(1)
              .enabled(!this.sourceCheckStop).onClick(() => { this.sourceCheckPaused = !this.sourceCheckPaused; })
            Button(this.sourceCheckStop ? '正在取消…' : '取消校验', { buttonStyle: ButtonStyleMode.NORMAL })
              .attributeModifier(this.actionGlass()).constraintSize({ minHeight: 44 }).layoutWeight(1)
              .enabled(!this.sourceCheckStop).onClick(() => { this.sourceCheckStop = true; })
          } else {
            Button(this.sourceCheckReport.checked > 0 ? (this.sourceCheckReport.pending > 0 ? '继续校验' : '重新校验') :
              this.sourceCheckUseFilter ? '校验当前筛选' : '校验已勾选书源', { buttonStyle: ButtonStyleMode.NORMAL })
              .attributeModifier(this.actionGlass(true)).constraintSize({ minHeight: 44 }).layoutWeight(1)
              .enabled((this.sourceCheckUseFilter ? this.getFilteredImportedSources().length > 0 : this.selectedSourceUrls.length > 0) &&
                this.jsReady && !this.sourceSaving &&
                !!this.sourceCheckKeyword.trim() && (!this.sourceCheckRepeatKeyword.trim() ||
                  this.sourceCheckRepeatKeyword.trim().toLowerCase() !== this.sourceCheckKeyword.trim().toLowerCase()))
              .onClick(() => this.checkSelectedSource())
          }
        }.width('100%')
        if (this.sourceChecking) {
          Text(`${this.sourceCheckPaused ? '已暂停' : '正在校验'} · ${this.sourceCheckProgress} / ${this.sourceCheckTotal}`)
            .width('100%').fontSize(13).fontColor(this.activeAppColors().text)
        } else if (this.sourceCheckReport.checked > 0 || this.sourceCheckReport.pending > 0) {
          this.buildSourceCheckReport()
        }
        }.width('100%').transition(this.appReveal(-6))
      }
    }.width('100%')
  }

  @Builder
  private buildSourceManagerFilters() {
    Row({ space: 4 }) {
      Row({ space: 2 }) {
        Text('状态').fontSize(12).fontColor(this.activeAppColors().text)
        Select(SOURCE_STATUS_OPTIONS).attributeModifier(this.optionGlass()).layoutWeight(1)
          .font({ size: 12 }).space(2).selected(this.sourceStatusFilter)
          .value(this.sourceStatusFilter === 0 ? '全部' : SOURCE_STATUS_LABELS[this.sourceStatusFilter])
          .accessibilityText('状态').onSelect((index: number) => {
            this.sourceStatusFilter = index;
            this.updateSourceManagerFilters();
          })
      }.layoutWeight(1)
      Row({ space: 2 }) {
        Text('类型').fontSize(12).fontColor(this.activeAppColors().text)
        Select(BOOK_SOURCE_CATEGORIES.map((label: string): SelectOption => ({ value: label })))
          .attributeModifier(this.optionGlass()).layoutWeight(1).font({ size: 12 }).space(2)
          .selected(this.sourceCategory).value(BOOK_SOURCE_CATEGORIES[this.sourceCategory])
          .accessibilityText('类型').onSelect((index: number) => {
            this.sourceCategory = index;
            this.updateSourceManagerFilters();
          })
      }.layoutWeight(1)
      Row({ space: 2 }) {
        Text('分组').fontSize(12).fontColor(this.activeAppColors().text)
        Select(this.pickerGroupOptions).attributeModifier(this.optionGlass()).layoutWeight(1).font({ size: 12 }).space(2)
          .selected(this.sourceGroupIndex()).value(this.sourceGroupFilter === null ? '全部' : this.sourceGroupFilter === '' ?
            '未分组' : this.sourceGroupLabel(this.sourceGroupFilter))
          .accessibilityText('分组').onSelect((index: number) => {
            this.sourceGroupFilter = index === 0 ? null : index === 1 ? '' : this.sourceGroups[index - 2];
            this.updateSourceManagerFilters();
          })
      }.layoutWeight(1)
    }.width('100%').constraintSize({ minHeight: 44 }).enabled(this.canUseSourceBatchActions())
  }

  @Builder
  private buildSourceManagerSearch() {
    TextInput({ text: this.sourceKeyword, placeholder: '搜索书源名称、分组、地址或备注' })
      .width('100%')
      .height(46)
      .enabled(!this.sourceChecking && !this.sourceSaving)
      .fontSize(14)
      .fontColor(this.shelfFilterForeground(false)).placeholderColor(this.shelfFilterForeground(false))
      .attributeModifier(this.appNavigationGlass<TextInputAttribute>(this.activeAppColors().panel)).borderRadius(24).clip(true)
      .cancelButton({ style: CancelButtonStyle.INPUT })
      .onChange((value: string) => {
        this.sourceKeyword = value;
        this.updateSourceManagerFilters();
      })
  }

  @Builder
  private buildSourceCheckGroup(label: string, count: number, tab: number) {
    Button(`${label} ${count}`, { buttonStyle: ButtonStyleMode.NORMAL })
      .attributeModifier(this.actionGlass(this.sourceCheckTab === tab)).layoutWeight(1)
      .constraintSize({ minHeight: 44 }).fontSize(12).accessibilitySelected(this.sourceCheckTab === tab)
      .onClick(() => { this.sourceCheckTab = tab; this.sourceCheckPage = 0; })
  }

  @Builder
  private buildSourceCheckReport() {
    Column({ space: 8 }) {
      Text(`校验结果 · 已检查 ${this.sourceCheckReport.checked} 个 · 未检查 ${this.sourceCheckReport.pending} 个`)
        .width('100%').fontSize(14).fontWeight(FontWeight.Medium).fontColor(this.activeAppColors().text)
      Button(`管理问题书源（${this.sourceCheckReport.failed.length}）`, { buttonStyle: ButtonStyleMode.NORMAL })
        .attributeModifier(this.actionGlass(this.sourceCheckTab === 1)).width('100%').constraintSize({ minHeight: 44 })
        .enabled(!this.sourceSaving)
        .onClick(() => { this.sourceCheckTab = 1; this.sourceCheckPage = 0; })
      Row({ space: 6 }) {
        this.buildSourceCheckGroup('没问题', this.sourceCheckReport.passed.length, 0)
        this.buildSourceCheckGroup('有问题', this.sourceCheckReport.failed.length, 1)
        this.buildSourceCheckGroup('待复核', this.sourceCheckReport.review.length, 2)
      }.width('100%')
      if (this.sourceCheckGroupRows().length === 0) {
        Text(this.sourceCheckTab === 1 ? '没有确认失效的书源' : '此分组暂无书源')
          .width('100%').fontSize(13).fontColor(this.activeAppColors().secondary)
      }
      if (this.sourceCheckTab === 1 && this.sourceCheckReport.failed.length > 0) {
        Button(`一键删除有问题的书源（${this.sourceCheckReport.failed.length}）`, { buttonStyle: ButtonStyleMode.NORMAL })
          .attributeModifier(this.actionGlass(false, true)).width('100%').constraintSize({ minHeight: 44 })
          .enabled(!this.sourceSaving).onClick(() => this.confirmCheckedSourceDelete())
      }
      if (this.sourceCheckTab === 2 && this.sourceCheckReport.review.length > 0) {
        Button(`归入「待复核」并管理（${this.sourceCheckReport.review.length}）`, { buttonStyle: ButtonStyleMode.NORMAL })
          .attributeModifier(this.actionGlass(true)).width('100%').constraintSize({ minHeight: 44 })
          .enabled(!this.sourceSaving && !this.backupBusy)
          .onClick(() => { void this.manageReviewSourceGroup(); })
      }
      ForEach(this.sourceCheckVisibleRows(), (row: BookSourceCheckRow) => {
        Row({ space: 8 }) {
          Column({ space: 3 }) {
            Text(row.name).width('100%').fontSize(15).fontWeight(FontWeight.Medium).fontColor(this.activeAppColors().text)
            Text(row.host ? `${row.host} · ${row.reason}` : row.reason)
              .width('100%').fontSize(12).fontColor(this.activeAppColors().secondary)
          }.layoutWeight(1)
          if (this.sourceCheckTab === 2) {
            Button('编辑', { buttonStyle: ButtonStyleMode.NORMAL })
              .attributeModifier(this.actionGlass()).constraintSize({ minHeight: 44 })
              .accessibilityText(`编辑书源 ${row.name}`)
              .enabled(!this.sourceSaving && !this.sourceImporting && !this.searching && !this.exploring)
              .onClick(() => this.editReviewSource(row.id))
          }
        }.width('100%').padding(8).borderRadius(10).backgroundColor(this.activeAppColors().background)
      }, (row: BookSourceCheckRow): string => JSON.stringify([row.id, row.name, row.reason]))
    }.width('100%').padding(10).borderRadius(APP_CARD_RADIUS).backgroundColor(this.activeAppColors().panel)
  }

  @Builder
  private buildSourceCount() {
    Text(`共 ${this.importedSources.length} 个书源 · 符合筛选 ${this.getFilteredImportedSources().length} 个` +
      (this.sourceManaging ? ` · 已选 ${this.selectedSourceUrls.length} 个` : ''))
      .width('100%').fontSize(12).fontColor(this.activeAppColors().secondary)
  }

  @Builder
  private buildSourceListFeedback() {
    if (this.sourceMessage.length > 0) {
      Text(this.sourceMessage).width('100%').fontSize(13).lineHeight(19)
        .fontColor(this.sourceMessageIsError ? '#FFC23B30' : this.appAccentForeground())
        .padding(12).borderRadius(10).backgroundColor(this.contentGroupTint())
    }
    if (!this.sourceReady && !this.sourceMessageIsError) {
      Row({ space: 10 }) {
        LoadingProgress().width(24).height(24)
        Text('正在读取书源…').fontSize(14).fontColor(this.activeAppColors().secondary)
      }.width('100%').justifyContent(FlexAlign.Center).padding(24)
    } else if (this.sourceReady && this.importedSources.length === 0) {
      Text('尚未导入书源。点击右上角「+」导入。').width('100%').fontSize(14)
        .fontColor(this.activeAppColors().secondary).padding(18)
        .borderRadius(APP_CARD_RADIUS).backgroundColor(this.contentGroupTint())
    } else if (this.sourceReady && this.getFilteredImportedSources().length === 0) {
      Text('没有符合当前筛选条件的书源。').width('100%').fontSize(14)
        .fontColor(this.activeAppColors().secondary).padding(18)
        .borderRadius(APP_CARD_RADIUS).backgroundColor(this.contentGroupTint())
    }
  }

  @Builder
  private buildSourceManagementList() {
    List({ scroller: this.sourceManagementScroller, space: SOURCE_PAGE_SPACING }) {
      ListItem() {
        Column({ space: SOURCE_PAGE_SPACING }) {
          this.buildSourceManagerFilters()
          this.buildSourceBatchControls()
          this.buildSourceListFeedback()
          this.buildSourceCount()
        }.width('100%')
      }
      LazyForEach(this.sourceManagementRows, (source: BookSource) => {
        ListItem() { this.buildSelectableSourceRow(source) }.width('100%')
      }, (source: BookSource): string => source.bookSourceUrl)
        .onMove(this.canUseSourceBatchActions() && !this.sourceCheckOpen ?
          (from: number, to: number): void => { void this.moveVisibleSource(from, to); } : undefined)
    }.width('100%').layoutWeight(1).cachedCount(2)
      .attributeModifier(new AppScrollBar<ListAttribute>(this.useDarkAppearance())).padding({ right: APP_SCROLL_BAR_GUTTER })
      .contentEndOffset(20 + this.settingsGestureInset())
      .onDidScroll((offset: number, state: ScrollState) => {
        this.trackScrollingFrost('sources', offset, state);
        if (offset > 0 && state === ScrollState.Scroll && this.sourceCheckOpen &&
          this.sourceManagementScroller.isAtEnd() && this.sourceCheckVisibleRows().length < this.sourceCheckGroupRows().length) {
          this.sourceCheckPage++;
        }
      })
  }

  @Builder
  private buildSourceBrowseList() {
    Row({ space: 8 }) {
      Button('管理', { buttonStyle: ButtonStyleMode.NORMAL }).layoutWeight(1)
        .attributeModifier(this.actionGlass()).constraintSize({ minHeight: 44 })
        .enabled(this.sourceReady && this.importedSources.length > 0 && !this.sourceImporting && !this.sourceSaving)
        .onClick(() => {
          this.sourceMessage = '';
          this.closeSourceLink();
          this.sourceManagementRows.replace(this.getFilteredImportedSources());
          this.sourceManaging = true;
        })
      Button({ type: ButtonType.Circle, buttonStyle: ButtonStyleMode.NORMAL }) {
        AppSymbol({ icon: this.sourceFiltersOpen ? $r('sys.symbol.chevron_up') : $r('sys.symbol.chevron_down'),
          glyphSize: 18, color: this.appIconColor() })
      }.width(44).height(44).padding(0).attributeModifier(this.actionGlass(this.sourceFiltersOpen))
        .accessibilityText(this.sourceFiltersOpen ? '收起筛选' : '展开筛选')
        .onClick(() => { this.sourceFiltersOpen = !this.sourceFiltersOpen; })
    }.width('100%')
    if (this.sourceFiltersOpen) {
      Column() { this.buildSourceManagerFilters() }.width('100%').transition(this.appReveal(-6))
    }
    List({ scroller: this.sourcesScroller, space: SOURCE_PAGE_SPACING }) {
      ListItem() {
        Column({ space: SOURCE_PAGE_SPACING }) {
          if (this.sourceLinkOpen) this.buildSourceLinkImport()
          this.buildSourceCount()
          this.buildSourceListFeedback()
        }.width('100%')
      }
      LazyForEach(this.sourceBrowseRows, (source: BookSource) => {
        ListItem() { this.buildSourceCard(source) }.width('100%')
      }, (source: BookSource): string => `${source.bookSourceUrl}|${source.enabled}|${source.enabledExplore}|` +
        `${source.bookSourceName}|${source.bookSourceGroup}|${source.bookSourceComment}|${source.lastUpdateTime}`)
    }.width('100%').layoutWeight(1).cachedCount(2)
      .attributeModifier(new AppScrollBar<ListAttribute>(this.useDarkAppearance())).padding({ right: APP_SCROLL_BAR_GUTTER })
      .contentEndOffset(20 + this.settingsGestureInset())
      .onAppear(() => {
        if (this.sourcesOffset > 0) this.sourcesScroller.scrollTo({ xOffset: 0, yOffset: this.sourcesOffset });
      })
      .onDidScroll((y: number, state: ScrollState) => {
        this.sourcesOffset = Math.max(0, this.sourcesScroller.currentOffset().yOffset);
        this.trackScrollingFrost('sources', y, state);
      })
      .onScrollIndex((_first: number, last: number) => this.loadNextSourceBatch(last))
  }

  @Builder
  private buildSourcesPage() {
    Column({ space: SOURCE_PAGE_SPACING }) {
      this.buildSourcePageHeader('书源管理', true)
      this.buildSourceManagerSearch()
      if (this.sourceManaging) this.buildSourceManagementList()
      else this.buildSourceBrowseList()
    }.width('100%').height('100%')
      .padding({ left: contentInset(this.availableWidth), right: contentInset(this.availableWidth),
        top: this.mainPageTopPadding() })
    .bindSheet(this.sourceImportOpen, this.buildSourceImportSheet(), {
      height: SheetSize.LARGE, showClose: false, backgroundColor: this.activeAppColors().panel,
      onWillDismiss: (action: DismissSheetAction) => {
        if (this.sourceSaving) return;
        action.dismiss();
        this.sourceImportOpen = false;
      },
      onDisappear: () => {
        if (this.sourceImportOpen) return;
        this.sourceImportPreview = [];
        this.sourceImportSelected = [];
        this.sourceImportDuplicates.clear();
      }
    })
  }

  @Builder
  private buildSourceImportSheet() {
    Column({ space: 12 }) {
      Text('选择要导入的书源').width('100%').fontSize(20).fontWeight(FontWeight.Bold)
        .fontColor(this.activeAppColors().text)
      Text(`已选 ${this.sourceImportSelected.length} / ${this.sourceImportPreview.length}`)
        .width('100%').fontColor(this.activeAppColors().secondary)
      if (this.sourceImportDuplicates.size > 0) {
        Text(`${this.sourceImportDuplicates.size} 个书源已存在。选中后覆盖规则，保留登录信息和 Cookie。`)
          .width('100%').fontSize(13).fontColor(this.activeAppColors().secondary)
      }
      Row({ space: 8 }) {
        Button('全选', { buttonStyle: ButtonStyleMode.NORMAL }).attributeModifier(this.actionGlass()).layoutWeight(1)
          .onClick(() => this.selectImportSources(false))
        Button('反选', { buttonStyle: ButtonStyleMode.NORMAL }).attributeModifier(this.actionGlass()).layoutWeight(1)
          .onClick(() => this.selectImportSources(true))
      }.width('100%').enabled(!this.sourceSaving)
      List({ space: 4, scroller: this.sourceImportScroller }) {
        ForEach(this.sourceImportPreview.slice(0, (this.sourceImportPage + 1) * EXPLORE_PAGE_SIZE),
          (source: BookSource) => {
            ListItem() {
              Row({ space: 8 }) {
                Checkbox({ name: source.bookSourceUrl })
                  .select(this.sourceImportSelected.includes(source.bookSourceUrl))
                  .accessibilityText(source.bookSourceName)
                  .onChange((checked: boolean) => this.toggleImportSource(source.bookSourceUrl, checked))
                Column({ space: 4 }) {
                  Text(source.bookSourceName).fontSize(15).fontColor(this.activeAppColors().text).maxLines(2)
                  Text(source.bookSourceUrl).fontSize(12).fontColor(this.activeAppColors().secondary).maxLines(1)
                    .textOverflow({ overflow: TextOverflow.Ellipsis })
                }.alignItems(HorizontalAlign.Start).layoutWeight(1)
                  .onClick(() => this.toggleImportSource(source.bookSourceUrl,
                    !this.sourceImportSelected.includes(source.bookSourceUrl)))
                if (this.sourceImportDuplicates.has(source.bookSourceUrl)) {
                  Text('已存在').fontSize(12).fontColor(this.activeAppColors().secondary)
                }
              }.width('100%').constraintSize({ minHeight: 52 })
            }
          }, (source: BookSource) => source.bookSourceUrl)
      }.width('100%').layoutWeight(1)
        .attributeModifier(new AppScrollBar<ListAttribute>(this.useDarkAppearance())).padding({ right: APP_SCROLL_BAR_GUTTER }).enabled(!this.sourceSaving)
        .onDidScroll((offset: number, state: ScrollState) => {
          if (offset > 0 && state === ScrollState.Scroll && this.sourceImportScroller.isAtEnd() &&
            (this.sourceImportPage + 1) * EXPLORE_PAGE_SIZE < this.sourceImportPreview.length) this.sourceImportPage++;
        })
      if (this.sourceMessageIsError) {
        Text(this.sourceMessage).width('100%').fontSize(13).fontColor('#FFC23B30')
      }
      Row({ space: 8 }) {
        Button('取消', { buttonStyle: ButtonStyleMode.NORMAL }).attributeModifier(this.actionGlass()).layoutWeight(1)
          .enabled(!this.sourceSaving).onClick(() => { this.sourceImportOpen = false; })
        Button(this.sourceSaving ? '正在导入…' : '导入', { buttonStyle: ButtonStyleMode.NORMAL })
          .attributeModifier(this.actionGlass(true)).layoutWeight(1)
          .enabled(!this.sourceSaving && this.sourceImportSelected.length > 0)
          .onClick(() => { void this.confirmSourceImport(); })
      }.width('100%')
    }.width('100%').height('100%').padding({ left: 16, right: 16, top: 12, bottom: 16 + this.settingsGestureInset() })
  }

  private async moveVisibleSource(from: number, to: number): Promise<void> {
    if (!this.sourceManaging || !this.canUseSourceBatchActions() || this.sourceCheckOpen || from === to) return;
    const visible = this.getFilteredImportedSources();
    if (from < 0 || to < 0 || from >= visible.length || to >= visible.length) return;
    const ordered = sourceOrderAfterDrag(this.importedSources, visible[from].bookSourceUrl, visible[to].bookSourceUrl, from < to);
    if (ordered === this.importedSources) return;
    const next = ordered.map((source: BookSource, index: number) => {
      if (source.customOrder === index) return source;
      const copy = copyBookSource(source);
      copy.customOrder = index;
      return copy;
    });
    const visibleOrder = visible.slice();
    visibleOrder.splice(to, 0, visibleOrder.splice(from, 1)[0]);
    this.sourceManagementRows.replace(visibleOrder);
    if (!await this.saveImportedSources(next, '已保存书源顺序')) {
      this.sourceManagementRows.replace(this.getFilteredImportedSources());
    }
  }

  @Builder
  private buildSelectableSourceRow(source: BookSource) {
     Row({ space: 8 }) {
       Checkbox({ name: source.bookSourceUrl })
         .select(this.selectedSourceUrls.includes(source.bookSourceUrl))
         .accessibilityText(`选择${source.bookSourceName}`)
         .enabled(!this.sourceExporting && !this.sourceSaving && !this.sourceChecking)
         .onChange((checked: boolean) => {
           if (checked !== this.selectedSourceUrls.includes(source.bookSourceUrl)) {
             this.toggleSourceSelection(source.bookSourceUrl);
           }
         })
       Column({ space: 4 }) {
         Text(source.bookSourceName)
           .fontSize(16)
           .fontColor(this.activeAppColors().text)
         Text(source.bookSourceUrl)
           .fontSize(11)
           .maxLines(2)
           .fontColor(this.activeAppColors().secondary)
       }
       .alignItems(HorizontalAlign.Start)
       .layoutWeight(1)
       .onClick(() => this.toggleSourceSelection(source.bookSourceUrl))
     }
     .padding(12)
     .width('100%')
     .borderRadius(APP_CARD_RADIUS)
     .backgroundColor(this.contentGroupTint())
  }

  @Builder
  private buildSourceFavoriteButton(source: BookSource) {
    Button({ type: ButtonType.Circle, buttonStyle: ButtonStyleMode.NORMAL }) {
      AppSymbol({ icon: this.favoriteSourceUrls.includes(source.bookSourceUrl) ? $r('sys.symbol.star_fill') :
        $r('sys.symbol.star'), glyphSize: 20,
        color: this.favoriteSourceUrls.includes(source.bookSourceUrl) ? this.activeAppColors().accent :
          this.activeAppColors().text })
    }.width(44).height(44).padding(0).backgroundColor(Color.Transparent)
      .accessibilityText(`${this.favoriteSourceUrls.includes(source.bookSourceUrl) ? '取消收藏' : '收藏'}：${source.bookSourceName}`)
      .accessibilitySelected(this.favoriteSourceUrls.includes(source.bookSourceUrl))
      .enabled(this.canChangeSourceFavorites())
      .onClick(() => {
        void this.setSourceFavorites([source.bookSourceUrl], !this.favoriteSourceUrls.includes(source.bookSourceUrl));
      })
  }

  @Builder
  private buildSourceCard(source: BookSource) {
    Column() {
      Row({ space: 4 }) {
        this.buildSourceFavoriteButton(source)
        Text(source.bookSourceName).layoutWeight(1).fontSize(16).fontWeight(FontWeight.Medium)
          .fontColor(this.activeAppColors().text).maxLines(2).textOverflow({ overflow: TextOverflow.Ellipsis })
        Button({ type: ButtonType.Circle, buttonStyle: ButtonStyleMode.NORMAL }) {
          if (this.sourceRefreshingUrl === source.bookSourceUrl) {
            LoadingProgress().width(20).height(20).accessibilityLevel('no')
          } else {
            AppSymbol({ icon: $r('sys.symbol.arrow_clockwise'), glyphSize: 20, color: this.appIconColor() })
          }
        }.width(44).height(44).padding(0).backgroundColor(Color.Transparent)
          .accessibilityText(`刷新书源信息与登录状态：${source.bookSourceName}`)
          .enabled(this.sourceRefreshingUrl.length === 0)
          .onClick(() => { this.refreshSourceInfo(source); })
        Button({ type: ButtonType.Circle, buttonStyle: ButtonStyleMode.NORMAL }) {
          AppSymbol({ icon: this.expandedSourceUrl === source.bookSourceUrl ? $r('sys.symbol.chevron_up') :
             $r('sys.symbol.chevron_down'), glyphSize: 18,
            color: this.appIconColor() })
        }.width(44).height(44).padding(0).backgroundColor(Color.Transparent)
          .accessibilityText(`${this.expandedSourceUrl === source.bookSourceUrl ? '收起' : '展开'}：${source.bookSourceName}`)
          .onClick(() => {
            this.animateSourceDisclosure(() => {
              this.expandedSourceUrl = this.expandedSourceUrl === source.bookSourceUrl ? '' : source.bookSourceUrl;
            });
            this.refreshSourceAuthLabels();
          })
      }.width('100%').constraintSize({ minHeight: 52 })
      if (this.expandedSourceUrl === source.bookSourceUrl) {
        Column() {
          Divider().color(this.activeAppColors().background)
          this.buildExpandedSourceDetails(source)
        }.width('100%').transition(this.sourceDisclosureTransition())
      }
    }.width('100%').padding({ left: 16, right: 8 }).borderRadius(APP_CARD_RADIUS)
      .backgroundColor(this.activeAppColors().panel)
  }

  @Builder
  private buildExpandedSourceDetails(source: BookSource) {
    Column({ space: 10 }) {
      Row({ space: 12 }) {
        Text(source.enabled ? '搜索已启用' : '搜索已禁用')
          .fontSize(12)
          .fontColor(source.enabled ? this.appAccentForeground() : '#FFC23B30')
        Text(!bookSourceHasExplore(source) ? '无探索规则' :
          source.enabledExplore ? '探索已启用' : '探索已禁用')
          .fontSize(12)
          .fontColor(bookSourceHasExplore(source) && source.enabledExplore ? this.appAccentForeground() : '#FFC23B30')
      }
      .width('100%')
      if (source.bookSourceGroup && source.bookSourceGroup.trim().length > 0) {
        Text(`分组：${source.bookSourceGroup}`)
          .width('100%')
          .fontSize(12)
          .fontColor(this.appAccentForeground())
      }
      Text(source.bookSourceUrl)
        .width('100%')
        .fontSize(11)
        .lineHeight(17)
        .maxLines(2)
        .fontColor(this.activeAppColors().secondary)
      if (source.bookSourceComment && source.bookSourceComment.trim().length > 0) {
        Text(source.bookSourceComment)
          .width('100%')
          .fontSize(12)
          .lineHeight(18)
          .maxLines(3)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
          .fontColor(this.activeAppColors().secondary)
      }
      // 状态标签不包含账号、Cookie 或源变量的实际内容。
      Text(this.sourceAuthLabel(source))
        .width('100%')
        .fontSize(12)
        .fontColor(this.appAccentForeground())
      Row({ space: 8 }) {
        Button('编辑书源', { buttonStyle: ButtonStyleMode.NORMAL })
          .attributeModifier(this.actionGlass())
          .fontColor(this.activeAppColors().text)
          .layoutWeight(1)
          .constraintSize({ minHeight: 44 })
          .fontSize(13)
          .enabled(!this.sourceSaving && !this.sourceImporting && !this.searching && !this.exploring)
          .onClick(() => this.openSourceEditor(source))
        Button('登录与源变量', { buttonStyle: ButtonStyleMode.NORMAL })
          .attributeModifier(this.actionGlass())
          .fontColor(this.activeAppColors().text)
          .layoutWeight(1)
          .constraintSize({ minHeight: 44 })
          .fontSize(13)
          .enabled(!this.sourceSaving && !this.sourceImporting && !this.searching && !this.exploring)
          .onClick(() => this.openSourceLogin(source))
      }
      .width('100%')
      Row({ space: 10 }) {
        if (source.enabled) {
          Button('用此源搜索', { buttonStyle: ButtonStyleMode.NORMAL })
            .attributeModifier(this.actionGlass())
            .fontColor(this.activeAppColors().text)
            .layoutWeight(1)
            .constraintSize({ minHeight: 44 })
            .fontSize(14)
            .enabled(!this.searching)
            .onClick(() => {
              this.selectImportedSource(source);
            })
        }
        if (source.enabled && source.enabledExplore && bookSourceHasExplore(source)) {
          Button('用此源探索', { buttonStyle: ButtonStyleMode.NORMAL })
            .attributeModifier(this.actionGlass())
            .fontColor(this.activeAppColors().text)
            .layoutWeight(1)
            .constraintSize({ minHeight: 44 })
            .fontSize(14)
            .enabled(!this.exploring)
            .onClick(() => {
              this.selectImportedExploreSource(source);
            })
        }
      }
      .width('100%')
      Row({ space: 8 }) {
        Button(source.enabled ? '禁用搜索' : '启用搜索', { buttonStyle: ButtonStyleMode.NORMAL })
          .attributeModifier(this.actionGlass())
          .fontColor(this.activeAppColors().text)
          .layoutWeight(1)
          .constraintSize({ minHeight: 44 })
          .fontSize(12)
          .enabled(!this.sourceSaving && !this.sourceImporting && !this.searching && !this.exploring)
          .onClick(() => {
            this.toggleImportedSource(source);
          })
        Button(source.enabledExplore ? '禁用探索' : '启用探索', { buttonStyle: ButtonStyleMode.NORMAL })
          .attributeModifier(this.actionGlass())
          .fontColor(this.activeAppColors().text)
          .layoutWeight(1)
          .constraintSize({ minHeight: 44 })
          .fontSize(12)
          .enabled(bookSourceHasExplore(source) && !this.sourceSaving && !this.sourceImporting &&
            !this.searching && !this.exploring)
          .onClick(() => {
            this.toggleImportedSourceExplore(source);
          })
        Button('删除', { buttonStyle: ButtonStyleMode.NORMAL })
          .attributeModifier(this.actionGlass(false, true))
          .layoutWeight(1)
          .constraintSize({ minHeight: 44 })
          .fontSize(12)
          .enabled(!this.sourceSaving && !this.sourceImporting && !this.searching && !this.exploring)
          .onClick(() => {
            this.confirmDeleteImportedSource(source);
          })
      }
      .width('100%')
    }.width('100%').padding({ top: 12, bottom: 16, right: 8 })
  }

  @Builder
  private buildSourceRefreshHeader(title: string, source: BookSource | null) {
    Row({ space: 8 }) {
      this.buildHeaderBackButton(this.appIconColor(), this.activeAppColors().panel,
        () => this.goBack(), this.appIconBlur())
      Text(title).layoutWeight(1).fontSize('22fp').fontWeight(FontWeight.Medium).fontColor(this.activeAppColors().text)
      if (source !== null) {
        Button({ type: ButtonType.Circle, buttonStyle: ButtonStyleMode.NORMAL }) {
          if (this.sourceRefreshingUrl === source.bookSourceUrl) {
            LoadingProgress().width(20).height(20)
          } else {
            AppSymbol({ icon: $r('sys.symbol.arrow_clockwise'), glyphSize: 20, color: this.appIconColor() })
          }
        }.width(44).height(44).padding(0).backgroundColor(Color.Transparent)
          .accessibilityText('刷新书源信息与登录状态')
          .enabled(this.sourceRefreshingUrl.length === 0 && !this.sourceLoginBusy && !this.sourceSaving && !this.sourceVerificationActive)
          .onClick(() => { void this.refreshSourceInfo(source); })
      }
    }.width('100%').constraintSize({ minHeight: 48 })
  }

  @Builder
  private buildSourceEditPage() {
    Column({ space: 14 }) {
      this.buildSourceRefreshHeader('编辑书源', this.findImportedSource(this.editingSourceId))
      BookSourceEditor({ appColors: this.activeAppColors(), glassLevel: this.appNavBlur(),
         reduceMotion: this.reduceAppMotion(),
        initialJson: this.editingSourceJson,
        sourceId: this.editingSourceId, bottomInset: 20 + this.settingsGestureInset(),
        onSave: (json: string): Promise<void> => this.saveSourceEdit(json),
        onDirty: () => { this.sourceEditDirty = true; }
      })
    }
    .width('100%')
    .height('100%')
    .padding({ left: contentInset(this.availableWidth), right: contentInset(this.availableWidth),
        top: this.mainPageTopPadding() })
  }

  private shelfSearchTerms(): string[] {
    return this.shelfSearchInput.trim().toLowerCase().split(/\s+/);
  }

  private matchesShelfSearch(book: Book, terms: string[]): boolean {
    if (terms.length === 0 || (terms.length === 1 && !terms[0])) return true;
    const fields = `${book.name} ${book.author} ${this.visibleSourceKind(book.kind)} ${book.customTag ?? ''}`.toLowerCase();
    return terms.every((term: string): boolean => fields.includes(term));
  }

  private matchingShelfBooks(): Book[] {
    const input = this.shelfBooks;
    const layout = this.shelfLayout;
    const category = this.shelfFilter;
    const query = this.shelfSearchInput;
    if (input === this.filteredShelfInput && layout === this.filteredShelfLayout &&
      category === this.filteredShelfCategory && query === this.filteredShelfQuery) {
      return this.filteredShelfBooks;
    }
    const terms = this.shelfSearchTerms();
    const localOnly = category === 1 && this.shelfActiveGroup() === null;
    const books: Book[] = [];
    for (const book of this.shelfBooksForDisplay()) {
      if (category === 2 && this.isLocalBook(book)) continue;
      if (localOnly && !this.isLocalBook(book)) continue;
      if (!this.matchesShelfSearch(book, terms)) continue;
      books.push(book);
    }
    this.filteredShelfInput = input;
    this.filteredShelfLayout = layout;
    this.filteredShelfCategory = category;
    this.filteredShelfQuery = query;
    this.filteredShelfBooks = books;
    return books;
  }

  private shelfReadingEntry(): Book[] {
    let recent: Book | null = null;
    for (const book of this.shelfBooks) {
      if (book.durChapterTime > (recent?.durChapterTime ?? 0)) recent = book;
    }
    return recent === null ? [] : [recent];
  }

  private shelfReadAction(book: Book): string {
    const started = book.durChapterTime > 0;
    if (!this.isLocalBook(book) && [1, 4].includes(book.type)) {
      return started ? '继续播放' : '开始播放';
    }
    return started ? '继续阅读' : '开始阅读';
  }

  private shelfProgress(book: Book): string {
    if (book.durChapterTime > 0 && book.durChapterTitle) return `读到 ${book.durChapterTitle}`;
    return book.totalChapterNum > 0 ? `共 ${book.totalChapterNum} 章` : '尚未开始阅读';
  }

  private showImportedShelfBooks(): void {
    this.shelfFilter = 0;
    this.shelfSearchInput = '';
    this.resetShelfScroll();
    this.shelfListRevision++;
  }

  private resetShelfScroll(): void {
    this.shelfOffset = 0;
    this.shelfCarouselScroll = 0;
    this.shelfPullState = RefreshStatus.Inactive;
    this.setShelfHeaderCollapsed(false);
    this.shelfScroller.scrollTo({ xOffset: 0, yOffset: 0 });
  }

  private setShelfHeaderCollapsed(collapsed: boolean): void {
    if (collapsed === this.shelfHeaderCollapsed) return;
    if (this.reduceAppMotion()) {
      this.shelfHeaderCollapsed = collapsed;
      return;
    }
    this.getUIContext().animateTo(appLayoutAnimation(false), () => {
      this.shelfHeaderCollapsed = collapsed;
    });
  }

  private onShelfScroll(): void {
    this.shelfOffset = Math.max(0, this.shelfScroller.currentOffset().yOffset);
    if (this.showsShelfCarousel()) {
      const offset = Math.min(this.shelfCarouselExtent(), Math.max(0, Math.floor(this.shelfOffset) - this.shelfTitleHeight()));
      if (offset !== this.shelfCarouselScroll) this.shelfCarouselScroll = offset;
    }
    // A wider gap between the two thresholds keeps the header stable during a short scroll or a pull to refresh.
    if (this.shelfOffset >= 36) this.setShelfHeaderCollapsed(true);
    else if (this.shelfOffset <= 8) this.setShelfHeaderCollapsed(false);
  }

  private shelfTitleFontSize(): number {
    return this.isCompactLandscape() ? 25 : 30;
  }

  private shelfDrawingEdges(): SafeAreaEdge[] {
    if (mainPageExtendsBottom()) return [];
    return this.keyboardVisible ? [SafeAreaEdge.TOP] : [SafeAreaEdge.TOP, SafeAreaEdge.BOTTOM];
  }

  private shelfTitleHeight(): number {
    return this.isCompactLandscape() ? 56 : 60;
  }

  private shelfToolbarHeight(): number {
    return (this.shelfToolbarInline() ? 46 : 100) + APP_SCROLL_BAR_GUTTER;
  }

  private showsShelfCarousel(): boolean {
    return this.shelfDisplay.recentCarousel !== false && this.shelfReady && !this.shelfDisplayLoading &&
      this.recentReading.length > 0 && this.shelfSearchInput.trim().length === 0 && !this.keyboardVisible;
  }

  private shelfCarouselExtent(): number {
    return this.showsShelfCarousel() ? shelfCarouselHeight(this.shelfUsableWidth(), this.isCompactLandscape()) : 0;
  }

  private shelfContentTop(): number {
    // The initial clearance scrolls with the books and is independent of the collapsing toolbar.
    return this.mainPageTopPadding() + this.shelfTitleHeight() + this.shelfToolbarHeight() + this.shelfCarouselExtent() +
      (this.isCompactLandscape() ? 12 : 16);
  }

  private openExploreSourceSearch(source: BookSource): void {
    if (!this.getSearchSources().some((item: BookSource) => item.bookSourceUrl === source.bookSourceUrl)) {
      this.showOperationNotice('此书源未提供在线搜索');
      return;
    }
    this.cancelPendingOnlineBookSearch();
    if (this.searching) {
      this.searchSuperseded = true;
      this.searchStopRequested = true;
    }
    this.resetSearchResults();
    this.status = '';
    this.statusIsError = false;
    this.searchLockedSource = source.bookSourceUrl;
    this.searchReturnPage = 'explore';
    this.searchOffset = 0;
    this.currentPage = 'search';
    this.refreshSearchScope();
    this.scheduleOnlineBookSearch();
  }

  private openOnlineBookSearch(): void {
    if (this.searchLockedSource) {
      this.resetSearchResults();
      this.status = '';
      this.statusIsError = false;
    }
    if (this.getSearchSources().length === 0) this.searchSourcesExpanded = null;
    this.searchLockedSource = '';
    this.searchReturnPage = 'shelf';
    this.searchOffset = 0;
    this.currentPage = 'search';
  }

  @Builder
  private shelfFilterButton(label: string, index: number) {
    Button(label, { buttonStyle: ButtonStyleMode.NORMAL })
      .constraintSize({ minWidth: 60, minHeight: 44 }).padding({ left: 12, right: 12 }).fontSize(14)
      .attributeModifier(this.appControlGlass<ButtonAttribute>(this.shelfFilterSurface(this.shelfFilter === index)))
      .fontColor(this.shelfFilterForeground(this.shelfFilter === index))
      .accessibilitySelected(this.shelfFilter === index)
      .onClick(() => { this.shelfFilter = index; this.resetShelfScroll(); })
      .gesture(LongPressGesture({ repeat: false, duration: 450 }).onAction(() => {
        if (index < 3) { this.openShelfManagement(); this.shelfSelectScope(index); }
      }))
  }

  private async loadShelfDisplay(): Promise<void> {
    try {
      const context = this.getUIContext().getHostContext() as common.UIAbilityContext;
      this.shelfDisplay = await new ShelfDisplayStore(context).load();
    } catch (_) {
      this.shelfDisplayError = '读取书架展示设置失败，当前使用默认展示';
    } finally {
      this.shelfDisplayLoading = false;
    }
  }

  private async setShelfDisplay(grid: boolean, columns: number, smartReach?: boolean, recentCarousel?: boolean): Promise<void> {
    if (this.shelfDisplayLoading || this.shelfDisplaySaving) return;
    this.shelfDisplaySaving = true;
    this.shelfDisplayError = '';
    const next = normalizeShelfDisplay({ grid: grid, columns: columns,
      smartReach: smartReach ?? this.shelfDisplay.smartReach, recentCarousel: recentCarousel ?? this.shelfDisplay.recentCarousel });
    try {
      const context = this.getUIContext().getHostContext() as common.UIAbilityContext;
      if (smartReach === true && !await requestShelfSmartReach(context)) {
        this.shelfDisplayError = '智感握姿需要授权，续读按钮保持靠右。';
        return;
      }
      await new ShelfDisplayStore(context).save(next);
      if (next.grid !== this.shelfDisplay.grid || next.columns !== this.shelfDisplay.columns ||
        next.recentCarousel !== this.shelfDisplay.recentCarousel) this.resetShelfScroll();
      this.shelfDisplay = next;
    } catch (_) {
      this.shelfDisplayError = '保存书架展示设置失败，请重试';
    } finally {
      this.shelfDisplaySaving = false;
    }
  }

  private shelfUsableWidth(): number {
    return shelfContentWidth(this.availableWidth || 360, this.mainRailVisible() ? this.navigationRailWidth() : 0);
  }

  private shelfTileWidth(): number {
    const width = this.shelfUsableWidth();
    return shelfCoverWidth(width, shelfGridColumns(width, this.shelfDisplay.columns));
  }

  private shelfToolbarInline(): boolean {
    return this.shelfUsableWidth() >= 580 && !this.showsShelfCarousel();
  }

  private async readShelfLayout(): Promise<ShelfLayoutData | null> {
    try {
      return await this.shelfLayoutStore?.loadLayout() ?? null;
    } catch (error) {
      this.shelfLayoutMessageIsError = true;
      this.shelfLayoutMessage = `书架布局读取失败：${error instanceof Error ? error.message : String(error)}`;
      return null;
    }
  }

  private async persistShelfLayout(next: ShelfLayoutData, successMessage: string = ''): Promise<boolean> {
    if (!this.shelfLayoutReady || this.shelfLayoutStore === null || this.shelfLayoutSaving) return false;
    this.shelfLayoutSaving = true;
    this.shelfLayoutMessageIsError = false;
    try {
      await this.shelfLayoutStore.saveLayout(next);
      const sortChanged = this.shelfLayout.sortMode !== next.sortMode;
      this.shelfLayout = next;
      if (sortChanged) {
        this.filteredShelfLayout = null;
        this.shelfRowInput = [];
        this.shelfListRevision++;
      }
      this.shelfLayoutMessage = '';
      this.showOperationNotice(successMessage);
      return true;
    } catch (error) {
      this.shelfLayoutMessageIsError = true;
      this.shelfLayoutMessage = error instanceof Error ? error.message : '书架布局保存失败';
      return false;
    } finally {
      this.shelfLayoutSaving = false;
    }
  }

  private markShelfBooksAdded(books: Book[]): void {
    if (books.length === 0 || !this.shelfLayoutReady) return;
    let next: ShelfLayoutData = cloneShelfLayout(this.shelfLayout);
    const now: number = Date.now();
    for (const book of books) next = markShelfBookAdded(next, book, now);
    this.persistShelfLayout(next);
  }

  private shelfLayoutKeysOutside(books: Book[]): string[] {
    const live: Set<string> = new Set<string>(books.map((book: Book): string => shelfBookKey(book)));
    const stale: string[] = [];
    for (const key of Object.keys(this.shelfLayout.addedAt)) if (!live.has(key)) stale.push(key);
    for (const key of this.shelfLayout.manualOrder) {
      if (!live.has(key) && !stale.includes(key)) stale.push(key);
    }
    return stale;
  }

  private shelfActiveGroup(): ShelfGroup | null {
    if (this.shelfLayout.selectedGroupId.length === 0) return null;
    for (const group of this.shelfLayout.groups) {
      if (group.id === this.shelfLayout.selectedGroupId) return group;
    }
    return null;
  }

  private shelfScopeLabel(): string {
    const group: ShelfGroup | null = this.shelfActiveGroup();
    return group === null ? '本机书籍' : group.name;
  }

  private shelfBooksForDisplay(): Book[] {
    const group: ShelfGroup | null = this.shelfFilter === 1 ? this.shelfActiveGroup() : null;
    const books: Book[] = group === null ? this.shelfBooks :
      shelfBooksInGroup(this.shelfBooks, this.shelfLayout, group.id);
    return shelfBooksSorted(books, this.shelfLayout);
  }

  private shelfManageBooks(): Book[] {
    const books: Book[] = [];
    for (const book of shelfBooksSorted(this.shelfBooks, this.shelfLayout)) {
      if (this.shelfManageScope === 1 && !this.isLocalBook(book)) continue;
      if (this.shelfManageScope === 2 && this.isLocalBook(book)) continue;
      books.push(book);
    }
    return books;
  }

  private shelfBookSelected(book: Book): boolean {
    return this.shelfManageSelected.includes(shelfBookKey(book));
  }

  private toggleShelfManageBook(book: Book): void {
    const key: string = shelfBookKey(book);
    if (this.shelfManageSelected.includes(key)) {
      this.shelfManageSelected = this.shelfManageSelected.filter((item: string): boolean => item !== key);
    } else {
      this.shelfManageSelected = this.shelfManageSelected.concat([key]);
    }
  }

  private selectAllShelfManageBooks(select: boolean): void {
    this.shelfManageSelected = select ? this.shelfManageBooks().map((book: Book): string => shelfBookKey(book)) : [];
  }

  private invertShelfManageSelection(): void {
    const selected: string[] = [];
    for (const book of this.shelfManageBooks()) {
      if (!this.shelfBookSelected(book)) selected.push(shelfBookKey(book));
    }
    this.shelfManageSelected = selected;
  }

  private openShelfManagement(): void {
    if (!this.shelfReady) return;
    if (this.currentPage !== 'shelf') this.selectMainPage('shelf');
    if (this.shelfManageOpen || this.shelfSelectingBooks || this.shelfActionBook !== null) return;
    this.shelfGroupPickerOpen = false;
    this.shelfManageOpen = true;
    this.shelfManageScope = this.shelfFilter === 1 || this.shelfFilter === 2 ? this.shelfFilter : 0;
    this.shelfManageSelected = [];
    this.shelfManageMessage = '';
    this.shelfManageMessageIsError = false;
    this.shelfNewGroupOpen = false;
    this.shelfMoveGroupOpen = false;
  }

  private closeShelfManagement(): void {
    this.shelfManageOpen = false;
    this.shelfManageSelected = [];
    this.shelfNewGroupOpen = false;
    this.shelfMoveGroupOpen = false;
  }

  private async setShelfSortMode(mode: string): Promise<void> {
    if (this.shelfLayoutSaving) return;
    let next: ShelfLayoutData = cloneShelfLayout(this.shelfLayout);
    if (mode === SHELF_SORT_MANUAL) next = syncShelfManualOrder(next, shelfBooksSorted(this.shelfBooks, this.shelfLayout));
    next.sortMode = mode;
    await this.persistShelfLayout(next, `排序已切换为${shelfSortLabel(mode)}`);
  }

  private async moveShelfBookManually(from: number, to: number): Promise<void> {
    const list: Book[] = this.shelfManageBooks();
    if (this.shelfLayout.sortMode !== SHELF_SORT_MANUAL || list.length === 0) return;
    to = Math.min(to, list.length - 1);
    if (from < 0 || to < 0 || from >= list.length || from === to) return;
    if (this.shelfLayoutSaving) return;
    const movingKey: string = shelfBookKey(list[from]);
    const targetKey: string = shelfBookKey(list[to]);
    let order: string[] = this.shelfLayout.sortMode === SHELF_SORT_MANUAL ? this.shelfLayout.manualOrder.slice() :
      shelfBooksSorted(this.shelfBooks, this.shelfLayout).map((book: Book): string => shelfBookKey(book));
    order = order.filter((key: string): boolean => key !== movingKey);
    const target: number = order.indexOf(targetKey);
    if (target < 0) order.push(movingKey);
    else order.splice(to > from ? target + 1 : target, 0, movingKey);
    const next: ShelfLayoutData = cloneShelfLayout(this.shelfLayout);
    next.sortMode = SHELF_SORT_MANUAL;
    next.manualOrder = order;
    await this.persistShelfLayout(next, '已调整手动顺序');
  }

  private openShelfGroupPicker(): void {
    if (!this.shelfLayoutReady) return;
    this.shelfGroupPickerOpen = true;
  }

  private async chooseShelfGroup(groupId: string): Promise<void> {
    const next: ShelfLayoutData = cloneShelfLayout(this.shelfLayout);
    next.selectedGroupId = groupId;
    this.shelfGroupPickerOpen = false;
    this.shelfFilter = 1;
    this.resetShelfScroll();
    await this.persistShelfLayout(next, groupId.length === 0 ? '已显示全部分组' : '已切换到所选分组');
  }

  private openNewShelfGroup(): void {
    this.shelfMoveGroupOpen = false;
    this.shelfNewGroupOpen = true;
    this.shelfNewGroupName = '';
  }

  private async createShelfGroupFromSelection(useAutoName: boolean): Promise<void> {
    if (this.shelfManageSelected.length === 0) {
      this.shelfManageMessageIsError = true;
      this.shelfManageMessage = '请先勾选要放进分组的书籍';
      return;
    }
    if (this.shelfLayoutSaving) return;
    const name: string = useAutoName ? '' : this.shelfNewGroupName.trim();
    const next: ShelfLayoutData = createShelfGroup(cloneShelfLayout(this.shelfLayout), name,
      this.shelfManageSelected.slice(), Date.now());
    const group: ShelfGroup | null = this.shelfActiveGroupOf(next);
    const ok: boolean = await this.persistShelfLayout(next, group === null ? '已创建分组' : `已创建分组「${group.name}」`);
    if (!ok) return;
    this.shelfNewGroupOpen = false;
    this.shelfNewGroupName = '';
    this.shelfMoveGroupOpen = false;
    this.shelfFilter = 1;
  }

  private shelfActiveGroupOf(layout: ShelfLayoutData): ShelfGroup | null {
    for (const group of layout.groups) {
      if (group.id === layout.selectedGroupId) return group;
    }
    return null;
  }

  private confirmDeleteShelfGroup(groupId: string): void {
    const group: ShelfGroup | null = this.shelfActiveGroupOf(cloneShelfLayout(this.shelfLayout));
    let name: string = '该分组';
    for (const item of this.shelfLayout.groups) if (item.id === groupId) name = item.name;
    this.getUIContext().showAlertDialog({
      title: `删除分组「${name}」？`,
      message: '只删除分组，书籍仍保留在书架。',
      primaryButton: { value: '取消', action: (): void => {} },
      secondaryButton: { value: '删除分组', action: (): void => { void this.deleteShelfGroup(groupId); } }
    });
  }

  private async deleteShelfGroup(groupId: string): Promise<void> {
    if (this.shelfLayoutSaving) return;
    const next: ShelfLayoutData = removeShelfGroup(cloneShelfLayout(this.shelfLayout), groupId);
    await this.persistShelfLayout(next, '已删除分组');
    this.shelfFilter = 0;
  }

  private async moveSelectedShelfBooksToGroup(groupId: string): Promise<void> {
    if (this.shelfManageSelected.length === 0 || this.shelfLayoutSaving) return;
    const next: ShelfLayoutData = addShelfBooksToGroup(cloneShelfLayout(this.shelfLayout), groupId,
      this.shelfManageSelected.slice());
    const ok: boolean = await this.persistShelfLayout(next, `已把 ${this.shelfManageSelected.length} 本书移入分组`);
    if (ok) this.shelfMoveGroupOpen = false;
  }

  private openShelfBookActions(book: Book): void {
    if (this.currentPage === 'shelf' && !this.shelfSelectingBooks && !this.shelfManageOpen) {
      this.shelfActionBook = book;
    }
  }

  private startShelfSelection(book: Book): void {
    this.shelfActionBook = null;
    if (this.findShelfBook(book) === null) return;
    if (this.shelfFilter === 3) {
      this.shelfFilter = 0;
      this.resetShelfScroll();
    }
    this.shelfSelectedBooks = new Set<string>([shelfBookKey(book)]);
    this.shelfSelectingBooks = true;
  }

  private closeShelfSelection(): void {
    this.shelfSelectionGroupsOpen = false;
    this.shelfSelectingBooks = false;
    this.shelfSelectedBooks = new Set<string>();
  }

  private toggleShelfSelection(book: Book): void {
    if (this.shelfSelectionDeleting) return;
    const key = shelfBookKey(book);
    const selection = new Set<string>(this.shelfSelectedBooks);
    if (selection.has(key)) selection.delete(key);
    else selection.add(key);
    this.shelfSelectedBooks = selection;
  }

  /** Apply bulk operations to the visible filter while retaining choices made in other filters. */
  private selectShelfFilterBooks(invert: boolean): void {
    const keys = this.matchingShelfBooks().map((book: Book): string => shelfBookKey(book));
    const previous = this.shelfSelectedBooks;
    const selection = new Set<string>(previous);
    for (const key of keys) selection.delete(key);
    for (const key of keys) {
      if (!invert || !previous.has(key)) selection.add(key);
    }
    this.shelfSelectedBooks = selection;
  }

  private async addShelfSelectionToGroup(groupId: string): Promise<void> {
    if (this.shelfSelectedBooks.size === 0 || this.shelfLayoutSaving || !this.shelfLayoutReady) return;
    const keys = Array.from(this.shelfSelectedBooks);
    const current = cloneShelfLayout(this.shelfLayout);
    const next = groupId ? addShelfBooksToGroup(current, groupId, keys) :
      createShelfGroup(current, this.shelfSelectionGroupName.trim(), keys, Date.now());
    // Creating a group here must not switch the visible filter.
    next.selectedGroupId = this.shelfLayout.selectedGroupId;
    if (await this.persistShelfLayout(next, `已将 ${keys.length} 本书添加到分组`)) {
      this.shelfSelectionGroupsOpen = false;
    }
  }

  private confirmShelfSelectionDelete(keys: string[]): void {
    if (keys.length === 0 || this.shelfSelectionDeleting || this.shelfSaving) return;
    this.getUIContext().showAlertDialog({
      title: `删除 ${keys.length} 本书？`,
      message: '移除书架条目并清理可清理的自动缓存。下载任务、主动下载内容和本地导入文件会保留。',
      primaryButton: { value: '取消', action: (): void => {} },
      secondaryButton: { value: '删除', fontColor: '#FFC23B30',
        action: (): void => { void this.deleteShelfSelection(keys); } }
    });
  }

  private async deleteShelfSelection(keys: string[]): Promise<boolean> {
    if (this.shelfSelectionDeleting || this.shelfSaving || this.shelfRefreshing || this.cacheClearing) return false;
    this.shelfSelectionDeleting = true;
    try {
      await this.restoreBookDownloads();
      await this.readerProgressWrite;
      const selected = new Set<string>(keys);
      const books = this.shelfBooks.filter((book: Book): boolean => selected.has(shelfBookKey(book)));
      if (books.length === 0 || this.shelfSaving || this.shelfRefreshing || this.cacheClearing) return false;
      if (!this.bookDownloadsRestored && books.some((book: Book): boolean => !this.isLocalBook(book))) {
        this.showOperationNotice('暂时无法确认下载记录，请稍后重试删除');
        return false;
      }
      // Store a book snapshot with existing jobs before removing the shelf row used by older plans.
      const booksByDownloadKey = new Map<string, Book>();
      if (this.savedBookDownloads.length > 0) {
        for (const book of books) if (!this.isLocalBook(book)) booksByDownloadKey.set(this.downloadBookKey(book), book);
      }
      let hasPlans = false;
      this.savedBookDownloads = this.savedBookDownloads.map((plan: SavedBookDownload): SavedBookDownload => {
        const book = booksByDownloadKey.get(plan.bookKey);
        if (book === undefined) return plan;
        hasPlans = true;
        const snapshot = copyBook(book);
        snapshot.infoHtml = undefined;
        snapshot.tocHtml = undefined;
        return { bookKey: plan.bookKey, chapterKey: plan.chapterKey, chapterKeys: plan.chapterKeys, book: snapshot };
      });
      if (hasPlans && !await this.saveBookDownloadPlans()) {
        this.showOperationNotice('下载任务未能保存，请稍后重试删除');
        return false;
      }
      if (this.shelfRefreshing || this.cacheClearing ||
        !await this.saveShelfBooks(this.shelfBooks.filter((book: Book): boolean => !selected.has(shelfBookKey(book))), '')) return false;
      this.shelfActionBook = null;
      this.closeShelfSelection();
      let failures = 0;
      for (const book of books) {
        try {
          if (!this.clearUnprotectedShelfCache(book)) failures++;
        } catch (_) { failures++; }
      }
      this.showOperationNotice(failures > 0 ? `已移除 ${books.length} 本，${failures} 本缓存未能清理` :
        `已移除 ${books.length} 本书`);
      return true;
    } finally {
      this.shelfSelectionDeleting = false;
    }
  }

  private clearUnprotectedShelfCache(book: Book): boolean {
    if (this.isLocalBook(book) || this.isOnShelf(book) || this.hasProtectedBookDownload(book)) return true;
    if (!this.bookDownloadsRestored) return false;
    const cache = this.getChapterCacheService();
    const snapshot = copyBook(book);
    if (!cache.hasManualChapterCache(snapshot)) cache.clearBookCache(snapshot);
    return true;
  }

  private confirmDeleteSelectedShelfBooks(): void {
    if (this.shelfManageSelected.length === 0 || this.shelfSaving) return;
    const count: number = this.shelfManageSelected.length;
    this.getUIContext().showAlertDialog({
      title: `从书架删除 ${count} 本书？`,
      message: '移除书架条目并清理可清理的自动缓存。下载任务、主动下载内容和本地导入文件会保留。',
      primaryButton: { value: '取消', action: (): void => {} },
      secondaryButton: { value: '删除', fontColor: '#FFC23B30',
        action: (): void => { void this.deleteSelectedShelfBooks(); } }
    });
  }

  private async deleteSelectedShelfBooks(): Promise<void> {
    const keys: string[] = this.shelfManageSelected.slice();
    if (keys.length === 0 || this.shelfSaving) return;
    if (await this.deleteShelfSelection(keys)) this.shelfManageSelected = [];
  }

  private timestampForFileName(): string {
    const now: Date = new Date();
    const pad = (value: number): string => value < 10 ? `0${value}` : `${value}`;
    return `${now.getFullYear()}${pad(now.getMonth() + 1)}${pad(now.getDate())}-${pad(now.getHours())}${pad(now.getMinutes())}`;
  }

  private async readUserTextFile(uri: string): Promise<string> {
    const file = await fileIo.open(uri, fileIo.OpenMode.READ_ONLY);
    try {
      const stat = await fileIo.stat(file.fd);
      if (stat.size > 8 * 1024 * 1024) throw new Error('书单文件超过 8MB');
      const buffer: ArrayBuffer = new ArrayBuffer(stat.size);
      const read: number = await fileIo.read(file.fd, buffer);
      return util.TextDecoder.create('utf-8').decodeToString(new Uint8Array(buffer, 0, read));
    } finally {
      await fileIo.close(file);
    }
  }

  private async saveUserBytesFile(fileName: string, bytes: ArrayBuffer): Promise<boolean> {
    const context: common.UIAbilityContext = this.getUIContext().getHostContext() as common.UIAbilityContext;
    const options = new picker.DocumentSaveOptions();
    options.newFileNames = [fileName];
    const selected: string[] = await new picker.DocumentViewPicker(context).save(options);
    if (selected.length === 0) return false;
    const output = await fileIo.open(selected[0], fileIo.OpenMode.WRITE_ONLY | fileIo.OpenMode.TRUNC);
    try {
      if (await fileIo.write(output.fd, bytes) !== bytes.byteLength) throw new Error('文件写入不完整');
    } finally {
      await fileIo.close(output);
    }
    return true;
  }

  private async saveUserTextFile(fileName: string, text: string): Promise<boolean> {
    const bytes: Uint8Array = util.TextEncoder.create().encodeInto(text);
    const buffer: ArrayBuffer = new ArrayBuffer(bytes.byteLength);
    new Uint8Array(buffer).set(bytes);
    return await this.saveUserBytesFile(fileName, buffer);
  }

  private async importShelfBookList(): Promise<void> {
    this.shelfManageMessage = '';
    try {
      const context: common.UIAbilityContext = this.getUIContext().getHostContext() as common.UIAbilityContext;
      const options = new picker.DocumentSelectOptions();
      options.maxSelectNumber = 1;
      options.fileSuffixFilters = ['.json'];
      options.selectMode = picker.DocumentSelectMode.FILE;
      const uris: string[] = await new picker.DocumentViewPicker(context).select(options);
      if (uris.length === 0) return;
      const text: string = await this.readUserTextFile(uris[0]);
      const parsed: Book[] = parseShelfBookList(text);
      if (parsed.length === 0) throw new Error('书单里没有可导入的书籍');
      const merged: Book[] = this.shelfBooks.slice();
      const added: Book[] = [];
      for (const book of parsed) {
        if (merged.some((saved: Book): boolean => isSameBook(saved, book))) continue;
        merged.push(book);
        added.push(book);
      }
      if (added.length === 0) {
        this.shelfManageMessage = '书单里的书都已在书架中';
        this.shelfManageMessageIsError = false;
        return;
      }
      if (await this.saveShelfBooks(merged, `已从书单导入 ${added.length} 本书`, true)) {
        this.shelfManageMessage = '';
        this.queueImportedBookDetails(added);
      }
    } catch (error) {
      this.shelfManageMessageIsError = true;
      this.shelfManageMessage = error instanceof Error ? error.message : '导入书单失败';
    }
  }

  private queueImportedBookDetails(books: Book[]): void {
    for (const book of books) this.importedDetailsQueue.set(shelfBookKey(book), book);
    void this.fillImportedBookDetails();
  }

  private async fillImportedBookDetails(): Promise<void> {
    if (this.importingDetails || this.importedDetailsQueue.size === 0 || !this.appPageVisible ||
      this.currentPage === 'reader' || !this.jsReady || !this.sourceReady || this.backupBusy) return;
    this.importingDetails = true;
    try {
      const details = new Map<string, Book>();
      const sources = new Map<string, BookSource>();
      for (const entry of Array.from(this.importedDetailsQueue.entries())) {
        const key = entry[0];
        const imported = entry[1];
        if (!this.appPageVisible || this.backupBusy || this.currentPage === 'reader') break;
        this.importedDetailsQueue.delete(key);
        const book = this.findShelfBook(imported);
        if (book === null || !/^https?:\/\//i.test(book.bookUrl) || this.isLocalBook(book)) continue;
        const source = this.findImportedSource(book.origin, true);
        if (source === null || !this.hasMissingImportedDetails(book, source) ||
          !this.canFetchImportedBookDetails(book, source)) continue;
        const draft = copyBook(book);
        try {
          await this.infoService.refreshBookInfo(source, draft, undefined, true);
          details.set(key, draft);
          sources.set(key, source);
        } catch (_) {
          // Keep imported metadata when the detail request fails.
        }
        if (details.size >= 6) {
          await this.saveImportedBookDetails(details, sources);
          details.clear();
          sources.clear();
        }
      }
      if (details.size > 0) await this.saveImportedBookDetails(details, sources);
    } finally {
      this.importingDetails = false;
      // A backup may have completed while the last request or write was pending.
      if (this.importedDetailsQueue.size > 0 && this.appPageVisible && !this.backupBusy && this.currentPage !== 'reader') {
        void this.fillImportedBookDetails();
      }
    }
  }

  private canFetchImportedBookDetails(book: Book, source: BookSource): boolean {
    // A book list can supply any URL. Keep automatic requests with source credentials on the source site.
    const address = parseWebBookUrl(sourceRequestAddress(book.bookUrl));
    const origin = parseWebBookUrl(sourceRequestAddress(source.bookSourceUrl));
    if (!address || !origin) return false;
    const target = url.URL.parseURL(address);
    const base = url.URL.parseURL(origin);
    return target.origin === base.origin || (base.protocol === 'http:' && target.protocol === 'https:' &&
      !base.port && !target.port && target.hostname === base.hostname);
  }

  private hasMissingImportedDetails(book: Book, source: BookSource): boolean {
    const rule = source.ruleBookInfo;
    return rule !== undefined && (
      (!book.customCoverUrl?.trim() && !book.coverUrl?.trim() && !!rule.coverUrl?.trim()) ||
      (!book.customIntro?.trim() && !book.intro?.trim() && !!rule.intro?.trim()) ||
      ((!book.author.trim() || book.author === '作者未知') && !!rule.author?.trim()) ||
      (!book.kind?.trim() && !!rule.kind?.trim()) || (!book.wordCount?.trim() && !!rule.wordCount?.trim()) ||
      (!book.latestChapterTitle?.trim() && !!rule.lastChapter?.trim()));
  }

  private async saveImportedBookDetails(details: Map<string, Book>, sources: Map<string, BookSource>): Promise<void> {
    await this.readerProgressWrite;
    if (this.shelfSaving) await this.shelfWrite;
    if (this.backupBusy || this.shelfSaving || !this.appPageVisible) {
      if (this.backupBusy || this.shelfSaving) {
        details.forEach((book: Book, key: string) => { this.importedDetailsQueue.set(key, book); });
      }
      return;
    }
    let changed = false;
    const next = this.shelfBooks.map((book: Book): Book => {
      const key = shelfBookKey(book);
      const draft = details.get(key);
      const source = sources.get(key);
      if (draft === undefined || source === undefined || this.findImportedSource(book.origin, true) !== source) return book;
      const updated = copyBook(book);
      if (!book.customCoverUrl?.trim() && !book.coverUrl?.trim()) updated.coverUrl = draft.coverUrl;
      if (!book.customIntro?.trim() && !book.intro?.trim()) updated.intro = draft.intro;
      if (!book.author.trim() || book.author === '作者未知') updated.author = draft.author || book.author;
      if (!book.kind?.trim()) updated.kind = draft.kind;
      if (!book.rating) updated.rating = draft.rating;
      if (!book.wordCount?.trim()) updated.wordCount = draft.wordCount;
      if (!book.latestChapterTitle?.trim()) updated.latestChapterTitle = draft.latestChapterTitle;
      if (updated.coverUrl === book.coverUrl && updated.intro === book.intro && updated.author === book.author &&
        updated.kind === book.kind && updated.rating === book.rating && updated.wordCount === book.wordCount &&
        updated.latestChapterTitle === book.latestChapterTitle) return book;
      changed = true;
      return updated;
    });
    if (changed) await this.saveShelfBooks(next, '');
  }

  private async exportShelfBookList(): Promise<void> {
    this.shelfManageMessage = '';
    const books: Book[] = this.shelfManageBooks();
    if (books.length === 0) {
      this.shelfManageMessageIsError = true;
      this.shelfManageMessage = '当前分类没有可导出的书籍';
      return;
    }
    try {
      const text: string = serializeShelfBookList(books);
      const saved: boolean = await this.saveUserTextFile(`书架书单-${this.timestampForFileName()}.json`, text);
      if (saved) {
        this.showOperationNotice(`已按当前排序导出 ${books.length} 本书单`);
        this.shelfManageMessageIsError = false;
      }
    } catch (error) {
      this.shelfManageMessageIsError = true;
      this.shelfManageMessage = error instanceof Error ? error.message : '导出书单失败';
    }
  }

  private async exportBookCache(book: Book, destination?: GallerySaveDestination): Promise<void> {
    if (book.type === 2 && destination === undefined && !this.isLocalBook(book)) {
      this.getUIContext().showAlertDialog({ title: '导出图片', message: '请选择原图保存位置',
        buttonDirection: DialogButtonDirection.VERTICAL, buttons: [
          { value: '保存到系统图库', action: (): void => { void this.exportBookCache(book, 'gallery'); } },
          { value: '保存到文件夹', action: (): void => { void this.exportBookCache(book, 'file'); } },
          { value: '取消', action: (): void => {} }
        ] });
      return;
    }
    if (this.shelfExportingKey.length > 0) return;
    this.shelfExportingKey = shelfBookKey(book);
    this.shelfManageMessage = '';
    this.shelfManageMessageIsError = false;
    try {
      if (this.isLocalBook(book) || WebBookStore.isWebBook(book) || LocalEpubService.isEpubBook(book)) {
        await this.exportLocalBookFile(book);
      } else if (book.type === 2) {
        await this.exportCachedImages(book, destination ?? 'file');
      } else if (book.type === 1 || book.type === 4) {
        await this.exportCachedMedia(book);
      } else {
        await this.exportCachedText(book);
      }
    } catch (error) {
      this.shelfManageMessageIsError = true;
      this.shelfManageMessage = error instanceof Error ? error.message : '导出缓存失败';
    } finally {
      this.shelfExportingKey = '';
    }
  }

  private async exportLocalBookFile(book: Book): Promise<void> {
    if (!fileIo.accessSync(book.bookUrl)) throw new Error('本机文件已不存在');
    const input = await fileIo.open(book.bookUrl, fileIo.OpenMode.READ_ONLY);
    const stat = await fileIo.stat(input.fd);
    if (stat.size > 64 * 1024 * 1024) throw new Error('本机文件超过 64MB，请直接在文件管理器中复制');
    const buffer: ArrayBuffer = new ArrayBuffer(stat.size);
    try {
      if (await fileIo.read(input.fd, buffer) !== stat.size) throw new Error('读取本机文件不完整');
    } finally {
      await fileIo.close(input);
    }
    const extension: string = book.bookUrl.endsWith('.epub') ? '.epub' : '.txt';
    const name: string = sanitizeShelfFileName(book.name, '本机书籍') + extension;
    if (await this.saveUserBytesFile(name, buffer)) this.showOperationNotice(`已导出《${book.name}》原文件`);
  }

  private async exportCachedText(book: Book): Promise<void> {
    const cache: ChapterCacheService = this.getChapterCacheService();
    const chapters: BookChapter[] = cache.tryLoadToc(book).filter((chapter: BookChapter): boolean => !chapter.isVolume);
    if (chapters.length === 0) throw new Error('这本书还没有离线目录，请先下载章节');
    const indexes: number[] = cache.getCachedChapterIndexes(book, chapters);
    if (indexes.length === 0) throw new Error('这本书还没有缓存的正文');
    let text: string = `${book.name}\n作者：${book.author}\n\n`;
    let count: number = 0;
    for (const index of indexes) {
      const chapter = chapters.find((item: BookChapter): boolean => item.index === index);
      if (chapter === undefined) continue;
      const content = cache.tryLoadChapter(book, chapter);
      if (content === null) continue;
      text = `${text}${chapter.title}\n\n${content.text}\n\n`;
      count++;
    }
    if (count === 0) throw new Error('缓存正文读取失败');
    const name: string = sanitizeShelfFileName(`${book.name}-${book.author}`, '书架缓存') + '.txt';
    if (await this.saveUserTextFile(name, text)) {
      this.showOperationNotice(`已导出《${book.name}》${count} 章到 TXT`);
      this.shelfManageMessageIsError = false;
    }
  }

  private async exportCachedImages(book: Book, destination: GallerySaveDestination): Promise<void> {
    const cache = this.getChapterCacheService();
    const chapters = cache.tryLoadToc(book).filter((chapter: BookChapter): boolean => !chapter.isVolume);
    const context = this.appearanceContext();
    let saved = 0;
    for (const chapter of chapters) {
      const manifest = cache.loadImageChapterManifest(book, chapter);
      if (manifest === null) continue;
      const visual = prepareCachedVisualChapter(context, book, chapter, manifest, false, false);
      for (let page = 0; page < visual.pages.length; page++) {
        if (visual.pages[page].kind !== 'image') continue;
        const bytes = visual.readCachedOriginalImage?.(page);
        if (bytes === undefined || bytes === null) continue;
        const cancellation = new SourceRequestCancellation();
        if (!await saveVisualOriginal(context, `${book.name}-${chapter.title}`, page, bytes, cancellation, destination)) {
          this.showOperationNotice(`已导出 ${saved} 张原图，已取消后续保存`);
          return;
        }
        saved++;
      }
    }
    if (saved > 0) this.showOperationNotice(`已导出 ${saved} 张原图`);
    else this.shelfManageMessage = '没有完整的图片章节，请在下载管理器中下载或补齐';
    this.shelfManageMessageIsError = saved === 0;
  }

  private async exportCachedMedia(book: Book): Promise<void> {
    const mediaCache = new VideoFileCache(this.appearanceContext());
    const chapters = this.getChapterCacheService().tryLoadToc(book).filter((chapter: BookChapter): boolean => !chapter.isVolume);
    let saved: number = 0;
    for (const chapter of chapters) {
      const keys = [videoCacheKey(book.origin, book.bookUrl, chapter.url), this.chapterAudioCacheKey(book, chapter)];
      for (const key of keys) {
        if (!mediaCache.localPath(key)) continue;
        if (!await mediaCache.export(key, `${book.name}-${chapter.title}`, false, (_percent: number): void => {})) {
          this.showOperationNotice(`已导出 ${saved} 个媒体文件，已取消后续保存`);
          return;
        }
        saved++;
      }
    }
    if (saved > 0) this.showOperationNotice(`已导出 ${saved} 个音频/视频文件`);
    else this.shelfManageMessage = '没有可导出的媒体缓存';
    this.shelfManageMessageIsError = saved === 0;
  }

  private shelfSelectScope(scope: number): void {
    this.shelfManageScope = scope;
    this.shelfManageSelected = [];
  }

  private shelfManageScopeActive(scope: number): boolean {
    return this.shelfManageScope === scope;
  }

  private recentStore(): RecentReadingStore {
    if (this.recentStoreRef === null) {
      const context = this.getUIContext().getHostContext() as common.UIAbilityContext;
      this.recentStoreRef = new RecentReadingStore(context, (book: Book): void => {
        if (this.shelfReady && !this.isOnShelf(book) && !this.isLocalBook(book)) {
          void this.restoreBookDownloads().then((): void => {
            this.clearUnprotectedShelfCache(book);
          }).catch(() => {});
        }
      });
    }
    return this.recentStoreRef;
  }

  private async loadRecentReading(): Promise<void> {
    try {
      this.recentReading = await this.recentStore().load();
    } catch (_) {
      this.recentReading = [];
    }
  }

  private isOnShelf(book: Book): boolean {
    return this.shelfBooks.some((entry: Book) => isSameBook(entry, book));
  }

  private async recordRecentReading(book: Book): Promise<void> {
    try {
      this.recentReading = await this.recentStore().record(book, this.isOnShelf(book));
    } catch (_) {
      // 最近阅读失败不影响正文阅读。
    }
  }

  private async addRecentToShelf(book: Book): Promise<void> {
    if (!this.isOnShelf(book)) {
      await this.readerProgressWrite;
      const recent = await this.recentStore().find(book);
      const current = recent === null ? book : this.mergeReadingProgress(book, recent.book);
      if (!await this.saveShelfBooks([copyBook(current), ...this.shelfBooks], `已加入书架：${book.name}`)) return;
    }
    await this.recentStore().setShelved(book, true);
    await this.recentStore().markPrompted(book);
    await this.loadRecentReading();
  }

  private async promptFirstShelfAddition(book: Book, targetPage: string): Promise<void> {
    try {
      await this.readerProgressWrite;
      if (this.currentPage !== targetPage || this.isOnShelf(book) || this.detailBook === null ||
        !isSameBook(this.detailBook, book)) return;
      if (!await this.recentStore().claimFirstPrompt(book)) return;
      if (this.currentPage !== targetPage || this.isOnShelf(book)) return;
      this.getUIContext().showAlertDialog({ title: '加入书架', message: `是否将《${book.name}》加入书架？`,
        primaryButton: { value: '暂不加入', action: (): void => {} },
        secondaryButton: { value: '加入书架', action: (): void => { void this.addRecentToShelf(book); } } });
    } catch (_) {
      // 最近阅读存储失败不阻碍返回详情。
    }
  }

  private async clearTemporaryReading(): Promise<void> {
    if (this.bookDownloads.isActive()) {
      this.shelfMessage = '请先暂停下载，再清理临时阅读记录';
      this.shelfMessageIsError = true;
      return;
    }
    try {
      this.recentReading = await this.recentStore().clearTemporary();
      this.shelfMessage = '';
      this.showOperationNotice('已清理未加入书架书籍的临时阅读记录');
      this.shelfMessageIsError = false;
    } catch (error) {
      this.shelfMessage = error instanceof Error ? error.message : '清理临时阅读记录失败';
      this.shelfMessageIsError = true;
    }
  }

  private shelfCarouselBooks(): Book[] {
    return this.recentReading.slice(0, SHELF_CAROUSEL_LIMIT).map((entry: RecentReadingEntry): Book =>
      this.shelfBooks.find((book: Book): boolean => isSameBook(book, entry.book)) ?? entry.book);
  }

  private recentDisplayBooks(): Book[] {
    const terms = this.shelfSearchTerms();
    const books: Book[] = [];
    for (const entry of this.recentReading) {
      const shelfBook = this.shelfBooks.find((book: Book): boolean => isSameBook(book, entry.book));
      const book = shelfBook ?? entry.book;
      if (this.matchesShelfSearch(book, terms)) books.push(book);
    }
    return books;
  }

  @Builder
  private buildRecentReadingPanel() {
    Column({ space: 12 }) {
      Row({ space: 8 }) {
        Text(`最近阅读 · ${this.recentReading.length} / ${RECENT_READING_LIMIT}`).layoutWeight(1).fontSize(20)
          .fontWeight(FontWeight.Medium).fontColor(this.activeAppColors().text)
        Button('清理', { buttonStyle: ButtonStyleMode.NORMAL }).fontSize(13).constraintSize({ minHeight: 32 })
          .attributeModifier(this.appControlGlass<ButtonAttribute>(this.activeAppColors().panel))
          .accessibilityText('清理未加入书架书籍的临时阅读记录')
          .onClick(() => { void this.clearTemporaryReading(); })
      }.width('100%')
      if (this.recentReading.length === 0) {
        Column({ space: 12 }) {
          Text('最近阅读还是空的').fontSize(18).fontWeight(FontWeight.Medium)
            .fontColor(this.activeAppColors().text)
          Text('开始阅读后，最近读过的书会按阅读顺序出现在这里。').fontSize(16)
            .fontColor(this.activeAppColors().secondary).textAlign(TextAlign.Center)
          Button('在线搜书', { buttonStyle: ButtonStyleMode.NORMAL }).constraintSize({ minHeight: 46 })
            .attributeModifier(this.appControlGlass<ButtonAttribute>(this.activeAppColors().accent))
            .fontColor(colorOn(this.activeAppColors().accent)).onClick(() => this.openOnlineBookSearch())
        }.width('100%').padding(20)
      } else if (this.recentDisplayBooks().length === 0) {
        Text('没有匹配的书籍').width('100%').padding(20).textAlign(TextAlign.Center)
          .fontSize(16).fontColor(this.activeAppColors().secondary)
      } else if (this.shelfDisplay.grid) {
        Flex({ wrap: FlexWrap.Wrap, alignItems: ItemAlign.Start,
          space: { main: LengthMetrics.vp(SHELF_COVER_GAP), cross: LengthMetrics.vp(16) } }) {
          ForEach(this.recentDisplayBooks(), (book: Book) => {
            this.buildRecentCover(book)
          }, (book: Book): string => `${book.origin}|${book.bookUrl}|${book.durChapterTime > 0}`)
        }.width('100%')
      } else {
        Flex({ wrap: FlexWrap.Wrap, space: { main: LengthMetrics.vp(12), cross: LengthMetrics.vp(12) } }) {
          ForEach(this.recentDisplayBooks(), (book: Book) => {
            this.buildRecentCard(book)
          }, (book: Book): string => `${book.origin}|${book.bookUrl}|${book.durChapterTime > 0}`)
        }.width('100%')
      }
    }.width('100%')
  }

  @Builder
  private buildRecentCoverMenu(book: Book) {
    Menu() {
      MenuItem({ content: this.shelfReadAction(book) }).onChange(() => this.openSavedBook(book, 'reader'))
      MenuItem({ content: '书籍详情' }).onChange(() => this.openSavedBook(book, 'detail'))
      MenuItem({ content: '章节目录' }).onChange(() => this.openSavedBook(book, 'toc'))
      if (this.isOnShelf(book)) {
        MenuItem({ content: '移出书架' }).enabled(this.shelfReady && !this.shelfSaving)
          .onChange(() => this.removeFromShelf(book))
      } else {
        MenuItem({ content: '加入书架' }).onChange(() => { void this.addRecentToShelf(book); })
      }
    }
  }

  /** 最近阅读复用书架封面与缓存渲染。 */
  @Builder
  private buildRecentCover(book: Book) {
    Button({ type: ButtonType.Normal, buttonStyle: ButtonStyleMode.NORMAL }) {
      Column({ space: 6 }) {
        BookArtwork({ book: book, source: this.findSourceByOrigin(book.origin), persistCover: true, artworkWidth: this.shelfTileWidth(),
          artworkHeight: Math.round(this.shelfTileWidth() * 1.44), paper: this.activeAppColors().panel,
          ink: this.activeAppColors().secondary, localArtwork: (entry: Book) => this.localBookArtwork(entry) })
        Text(book.name).width('100%').fontSize(14).fontWeight(FontWeight.Medium)
          .fontColor(this.activeAppColors().text).textAlign(TextAlign.Center)
          .maxLines(2).textOverflow({ overflow: TextOverflow.Ellipsis })
      }.width('100%')
    }.width(this.shelfTileWidth()).padding(0).backgroundColor(Color.Transparent)
      .accessibilityText(book.name)
      .accessibilityDescription(`${this.shelfReadAction(book)}，长按查看书籍操作`)
      .onClick(() => this.openSavedBook(book, 'reader'))
      .bindContextMenu(this.buildRecentCoverMenu(book), ResponseType.LongPress)
  }

  /** 最近阅读列表视图：与书架卡片同样使用缓存封面和进度。 */
  @Builder
  private buildRecentCard(book: Book) {
    Column({ space: 8 }) {
      Button({ type: ButtonType.Normal, buttonStyle: ButtonStyleMode.NORMAL }) {
        Row({ space: 12 }) {
          BookArtwork({ book: book, source: this.findSourceByOrigin(book.origin), persistCover: true, artworkWidth: 56, artworkHeight: 80,
            paper: this.activeAppColors().background, ink: this.activeAppColors().secondary,
            localArtwork: (entry: Book) => this.localBookArtwork(entry) })
          Column({ space: 4 }) {
            Text(book.name).width('100%').fontSize(17).fontWeight(FontWeight.Medium).fontColor(this.activeAppColors().text)
              .maxLines(2).textOverflow({ overflow: TextOverflow.Ellipsis })
            Text(`${book.author || '未知作者'} · ${book.originName}`).width('100%').fontSize(14)
              .fontColor(this.activeAppColors().secondary).maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
            Text(this.shelfProgress(book)).width('100%').fontSize(14).fontColor(this.activeAppColors().secondary)
              .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
          }.layoutWeight(1).alignItems(HorizontalAlign.Start)
        }.width('100%')
      }.width('100%').padding(0).backgroundColor(Color.Transparent)
        .accessibilityText(`${book.name}，书籍详情`).accessibilityDescription(this.shelfProgress(book))
        .onClick(() => this.openSavedBook(book, 'detail'))
      Row({ space: 6 }) {
        Button(this.shelfReadAction(book), { buttonStyle: ButtonStyleMode.NORMAL })
          .layoutWeight(1).constraintSize({ minHeight: 44 }).fontSize(14)
          .fontColor(this.activeAppColors().text).backgroundColor(this.activeAppColors().background)
          .accessibilityDescription(book.name).onClick(() => this.openSavedBook(book, 'reader'))
        Button('章节', { buttonStyle: ButtonStyleMode.NORMAL }).layoutWeight(1).constraintSize({ minHeight: 44 })
          .fontSize(14).fontColor(this.activeAppColors().text).backgroundColor(this.activeAppColors().background)
          .accessibilityDescription(book.name).onClick(() => this.openSavedBook(book, 'toc'))
        if (this.isOnShelf(book)) {
          Button('移出', { buttonStyle: ButtonStyleMode.NORMAL }).layoutWeight(1).constraintSize({ minHeight: 44 })
            .fontSize(14).fontColor(this.activeAppColors().text).backgroundColor(this.activeAppColors().background)
            .accessibilityText(`移出书架：${book.name}`).enabled(this.shelfReady && !this.shelfSaving)
            .onClick(() => this.removeFromShelf(book))
        } else {
          Button('加入', { buttonStyle: ButtonStyleMode.NORMAL }).layoutWeight(1).constraintSize({ minHeight: 44 })
            .fontSize(14).fontColor(this.activeAppColors().text).backgroundColor(this.activeAppColors().background)
            .accessibilityText(`加入书架：${book.name}`).enabled(this.shelfReady && !this.shelfSaving)
            .onClick(() => { void this.addRecentToShelf(book); })
        }
      }.width('100%')
    }.width(this.shelfCardWidth()).padding(12).borderRadius(APP_CARD_RADIUS).backgroundColor(this.activeAppColors().panel)
  }

  @Builder
  private buildShelfPage() {
    Stack({ alignContent: Alignment.Top }) {
      if (this.showsShelfCarousel() && this.shelfCarouselBackdrop !== null) {
        Stack() {
          Image(this.shelfCarouselBackdrop).width('100%').height('100%').fitOriginalSize(false).objectFit(ImageFit.Cover)
          Column().width('100%').height('100%').backgroundColor(
            colorWithAlpha(this.activeAppColors().background, this.useDarkAppearance() ? 0.80 : 0.70))
        }.width('100%').height('100%').hitTestBehavior(HitTestMode.None).accessibilityLevel('no-hide-descendants')
          .expandSafeArea([SafeAreaType.SYSTEM, SafeAreaType.CUTOUT], [SafeAreaEdge.TOP, SafeAreaEdge.BOTTOM])
      }
      if (this.shelfDisplayLoading || this.availableWidth <= 0 || !this.shelfReady) {
        Column({ space: 16 }) {
          this.buildShelfStatus()
          if (this.shelfReady) {
            LoadingProgress().width(28).height(28).accessibilityText('正在准备书架布局')
          }
        }.width('100%').padding({ left: contentInset(this.availableWidth),
          right: contentInset(this.availableWidth), top: this.shelfContentTop() })
      } else {
        Stack({ alignContent: Alignment.Top }) {
          if (this.shelfFilter === 3) {
            this.buildShelfScroll(true)
          } else {
            ForEach([this.shelfListRevision], (_revision: number) => {
              Refresh({ refreshing: $$this.shelfRefreshing, builder: this.emptyShelfRefreshIndicator() }) {
                this.buildShelfScroll(false)
              }.width('100%').height('100%')
                .onRefreshing(() => { void this.refreshShelfCatalogsFromPull(); })
                .onStateChange((state: RefreshStatus) => {
                  this.shelfPullState = state;
                })
                .refreshOffset(64)
                .pullToRefresh(!this.shelfSaving && !this.shelfGroupPickerOpen && !this.shelfSelectingBooks)
                .expandSafeArea(mainPageExtendsBottom() ? [] : [SafeAreaType.SYSTEM], this.shelfDrawingEdges())
            }, (revision: number): string => revision.toString())
          }
        }.width('100%').height('100%')
      }
      this.buildShelfHeader()
    }.width('100%').height('100%')
  }

  @Builder
  private emptyShelfRefreshIndicator() {
    // Refresh owns the gesture threshold. The visible indicator belongs below the floating toolbar.
    Blank().height(1).accessibilityLevel('no')
  }

  @Builder
  private buildShelfScroll(recent: boolean) {
    List({ scroller: this.shelfScroller }) {
      // A dedicated list item reserves space under the floating toolbar even when no status is shown.
      ListItem() {
        Column().width('100%').height(this.shelfContentTop()).accessibilityLevel('no')
      }
      if (this.shelfMessage.length > 0) {
        ListItem() { this.buildShelfStatus() }
      }
      if (recent) {
        ListItem() { this.buildRecentReadingPanel() }
      } else {
        this.buildShelfBooks(this.matchingShelfBooks())
      }
      this.buildBookListEnd(this.shelfBottomPadding())
    }.width('100%').height('100%').attributeModifier(new AppScrollBar<ListAttribute>(this.useDarkAppearance()))
      .padding({ left: contentInset(this.availableWidth), right: contentInset(this.availableWidth) })
      .cachedCount(1)
      .onAppear(() => {
        if (this.shelfOffset > 0) this.shelfScroller.scrollTo({ xOffset: 0, yOffset: this.shelfOffset });
      })
      .onDidScroll((y: number, state: ScrollState) => {
        this.onShelfScroll();
        this.trackScrollingFrost('shelf', y, state);
      })
      .clipContent(mainPageExtendsBottom() ? ContentClipMode.BOUNDARY : ContentClipMode.SAFE_AREA)
      .expandSafeArea(mainPageExtendsBottom() ? [] : [SafeAreaType.SYSTEM], this.shelfDrawingEdges())
  }

  @Builder
  private buildShelfStatus() {
    if (!this.shelfReady && !this.shelfMessageIsError) {
      LoadingProgress().width(28).height(28).accessibilityText('正在读取本机书架')
    }
    if (this.shelfMessage.length > 0) {
      Column({ space: 8 }) {
        Text(this.shelfMessage).width('100%').fontSize(14).fontColor(this.activeAppColors().text)
        if (this.shelfMessageIsError && !this.shelfReady) {
          Button('重新读取书架', { buttonStyle: ButtonStyleMode.NORMAL })
            .constraintSize({ minHeight: 44 }).onClick(() => this.loadShelf())
        }
      }.width('100%').padding(12).borderRadius(APP_CARD_RADIUS).backgroundColor(this.activeAppColors().panel)
    }
  }

  @Builder
  private buildShelfBooks(books: Book[]) {
    if (books.length === 0) {
      ListItem() {
        Column({ space: 12 }) {
          Text(this.shelfBooks.length === 0 ? '书架还是空的' : '没有匹配的书籍')
            .fontSize(18).fontWeight(FontWeight.Medium).fontColor(this.activeAppColors().text)
          Text(this.shelfBooks.length === 0 ? '在线找书后可加入书架，也可用「+」导入本地书籍。' :
            this.shelfSearchInput.trim() ? '试试其他书名或作者。' : '当前分类没有书籍。')
            .fontSize(16).fontColor(this.activeAppColors().secondary).textAlign(TextAlign.Center)
          if (this.shelfBooks.length === 0 || this.shelfSearchInput.trim().length === 0) {
            Button(this.shelfBooks.length === 0 ? '在线搜书' : '显示全部书籍', { buttonStyle: ButtonStyleMode.NORMAL })
              .constraintSize({ minHeight: 46 })
              .attributeModifier(this.appControlGlass<ButtonAttribute>(this.activeAppColors().accent))
              .fontColor(colorOn(this.activeAppColors().accent)).onClick(() => {
                if (this.shelfBooks.length === 0) this.openOnlineBookSearch();
                else { this.shelfFilter = 0; this.resetShelfScroll(); }
              })
          }
        }.width('100%').padding(20)
      }
    } else {
      Repeat(this.shelfBookRows(books)).each((row: RepeatItem<Book[]>) => {
        ListItem() {
          Row({ space: SHELF_COVER_GAP }) {
            ForEach(row.item, (book: Book) => {
              if (this.shelfDisplay.grid) this.buildShelfCover(book)
              else this.buildShelfCard(book)
            }, (book: Book): string => shelfBookKey(book))
          }.width('100%').alignItems(VerticalAlign.Top)
            .padding({ bottom: this.shelfDisplay.grid ? 16 : 12 })
        }
      }).key((row: Book[]): string => JSON.stringify(row.map((book: Book) => [book.origin, book.bookUrl,
        book.durChapterTime > 0, book.coverUrl, book.customCoverUrl, book.author, book.kind, book.latestChapterTitle])))
        .virtualScroll()
    }
  }

  private shelfBookRows(books: Book[]): Book[][] {
    const width = this.shelfUsableWidth();
    const fitting = Math.max(1, Math.floor((width + SHELF_COVER_GAP) / (64 + SHELF_COVER_GAP)));
    const columns = this.shelfDisplay.grid ? Math.min(fitting, shelfGridColumns(width, this.shelfDisplay.columns)) :
      width >= 960 ? 3 : width >= 552 ? 2 : 1;
    if (books === this.shelfRowInput && columns === this.shelfRowColumns) return this.shelfRows;
    const rows: Book[][] = [];
    for (let start = 0; start < books.length; start += columns) rows.push(books.slice(start, start + columns));
    this.shelfRowInput = books;
    this.shelfRowColumns = columns;
    this.shelfRows = rows;
    return rows;
  }

  @Builder
  private buildShelfHeader() {
    Column() {
      Stack({ alignContent: Alignment.Top }) {
        Row({ space: 8 }) {
          Text(this.shelfSelectingBooks ? `已选 ${this.shelfSelectedBooks.size} 本` : $r('app.string.app_name'))
            .layoutWeight(1).fontSize(this.shelfTitleFontSize()).fontWeight(FontWeight.Bold).maxLines(1)
            .textOverflow({ overflow: TextOverflow.Ellipsis }).fontColor(this.appTitleColor())
          Button({ type: ButtonType.Circle, buttonStyle: ButtonStyleMode.NORMAL }) {
            AppSymbol({ icon: $r('sys.symbol.magnifyingglass'), glyphSize: 20, color: this.activeAppColors().icon ?? this.shelfFilterForeground(false) })
          }.width(36).height(36).padding(0)
            .responseRegion({ x: -4, y: -4, width: 44, height: 44 })
            .attributeModifier(this.appNavigationGlass<ButtonAttribute>(this.activeAppColors().panel)).borderRadius(18).clip(true)
            .accessibilityText('在线搜书').onClick(() => this.openOnlineBookSearch())
          Button({ type: ButtonType.Circle, buttonStyle: ButtonStyleMode.NORMAL }) {
            AppSymbol({ icon: $r('sys.symbol.plus'), glyphSize: 20, color: this.activeAppColors().icon ?? this.shelfFilterForeground(false) })
          }.width(36).height(36).padding(0)
            .responseRegion({ x: -4, y: -4, width: 44, height: 44 })
            .attributeModifier(this.appNavigationGlass<ButtonAttribute>(this.activeAppColors().panel)).borderRadius(18).clip(true)
            .accessibilityText('添加书籍')
            .enabled(this.shelfReady && !this.localImporting && !this.epubImporting && !this.shelfSaving)
            .bindMenu([
              { value: '导入本地 TXT', action: () => { this.importLocalTxt(); } },
              { value: '导入本地 EPUB', action: () => { this.importLocalEpub(); } },
              { value: '网页转书', action: () => {
                 this.webBookBrowserPage = null;
                 this.webBookBrowserAddress = '';
                 this.webBookPreview = false;
                 this.currentPage = 'webBook';
               } }
            ], appMenuOptions(this.appNavBlur(), this.activeAppColors().background, this.reduceAppMotion()))
        }.width('100%').height(44).hitTestBehavior(HitTestMode.Default)
      }.width('100%').height(this.shelfHeaderCollapsed ? 0 : this.shelfTitleHeight())
        .clip(true).opacity(this.shelfHeaderCollapsed ? 0 : 1)
        .hitTestBehavior(this.shelfHeaderCollapsed ? HitTestMode.None : HitTestMode.Default)
        .accessibilityLevel(this.shelfHeaderCollapsed ? 'no-hide-descendants' : 'auto')

      Flex({ direction: this.shelfToolbarInline() ? FlexDirection.Row : FlexDirection.Column,
        justifyContent: FlexAlign.SpaceBetween, alignItems: this.shelfToolbarInline() ? ItemAlign.Center : ItemAlign.Start,
        space: { main: LengthMetrics.vp(8) } }) {
        if (this.shelfToolbarInline()) {
          this.buildShelfSearchField(false)
          if (this.shelfResumeVisible()) this.buildShelfResumeInline()
          this.buildShelfFilterStrip(this.shelfResumeVisible() ? '38%' : '45%')
        } else {
          Row({ space: 8 }) {
            this.buildShelfSearchField(true)
            if (this.shelfResumeVisible()) this.buildShelfResumeInline()
          }.width('100%').height(46).flexShrink(0)
          if (!this.showsShelfCarousel()) this.buildShelfFilterStrip('100%')
        }
      }.width('100%').height(this.showsShelfCarousel() ? 46 : this.shelfToolbarHeight())
        .flexShrink(0).hitTestBehavior(HitTestMode.Default)
      // Keep the covers mounted while the carousel is temporarily hidden.
      if (this.shelfDisplay.recentCarousel !== false && this.recentReading.length > 0) {
        this.buildShelfRecentCarousel()
      }
      if (this.showsShelfCarousel()) {
        this.buildShelfFilterStrip('100%')
      }
      if (this.shelfGroupPickerOpen) {
        Scroll() { this.buildShelfGroupPicker() }.attributeModifier(new AppScrollBar<ScrollAttribute>(this.useDarkAppearance()))
          .padding({ right: APP_SCROLL_BAR_GUTTER })
          .width('100%').constraintSize({ maxHeight: Math.max(80,
            (this.availableHeight || this.windowHeight) - this.shelfContentTop() - this.shelfBottomPadding()) })
          .align(Alignment.Top).margin({ top: 8 }).transition(this.appReveal(-6))
      } else if (this.shelfRefreshing && !this.shelfManageOpen) {
        this.buildShelfRefreshProgress()
      } else if (this.shelfFilter !== 3 && !this.shelfManageOpen &&
        (this.shelfPullState === RefreshStatus.Drag || this.shelfPullState === RefreshStatus.OverDrag)) {
        Row({ space: 8 }) {
          AppSymbol({ icon: $r('sys.symbol.arrow_clockwise'), glyphSize: 16, color: this.activeAppColors().icon ?? this.activeAppColors().secondary })
          Text(this.shelfPullState === RefreshStatus.OverDrag ? '松手更新书籍信息与目录' : '下拉更新书籍信息与目录')
            .fontSize(13).fontColor(this.activeAppColors().secondary)
        }.height(28).justifyContent(FlexAlign.Center).hitTestBehavior(HitTestMode.None)
      }
    }.width('100%').padding({ left: contentInset(this.availableWidth), right: contentInset(this.availableWidth),
      top: this.shelfHeaderCollapsed ? this.pageLayoutTopInset() + 6 : this.mainPageTopPadding() })
      .zIndex(1).hitTestBehavior(HitTestMode.Default)
      .gesture(PanGesture({ fingers: 1, direction: PanDirection.Vertical })
        .onActionStart((): void => { this.shelfHeaderPanY = 0; })
        .onActionUpdate((event: GestureEvent): void => {
          if (this.shelfManageOpen || this.shelfGroupPickerOpen || this.shelfSaving) return;
          const delta = event.offsetY - this.shelfHeaderPanY;
          this.shelfHeaderPanY = event.offsetY;
          if (delta !== 0) this.shelfScroller.scrollBy(0, -delta);
        }))
  }

  @Builder
  private buildShelfRecentCarousel() {
    Stack({ alignContent: Alignment.Bottom }) {
      ForEach([this.shelfCarouselBooks()], (books: Book[]) => {
        ShelfRecentCarousel({ books: books, viewportWidth: this.shelfUsableWidth(), compact: this.isCompactLandscape(),
          reduceMotion: this.reduceAppMotion(), motionDamping: this.appMotionDamping(),
          paper: this.activeAppColors().panel, ink: this.activeAppColors().text, secondary: this.activeAppColors().secondary,
          sourceFor: (book: Book): BookSource | null => this.findSourceByOrigin(book.origin),
          localArtwork: (book: Book): string => this.localBookArtwork(book),
          openBook: (book: Book): void => { void this.openSavedBook(book, 'reader'); },
          trackTouch: (event: TouchEvent): void => this.trackMainChildSwipe(event),
          onBackdrop: (next: image.PixelMap | null, previous: image.PixelMap | null): void => {
            if (next !== null || this.shelfCarouselBackdrop === previous) {
              this.shelfCarouselBackdrop = next;
            }
          } })
      }, (books: Book[]): string => JSON.stringify(books.map((book: Book) => shelfBookKey(book))))
    }.width('100%').height(Math.max(0, this.shelfCarouselExtent() - this.shelfCarouselScroll)).clip(true)
      .visibility(this.showsShelfCarousel() ? Visibility.Visible : Visibility.Hidden)
      .hitTestBehavior(this.shelfCarouselScroll >= this.shelfCarouselExtent() ? HitTestMode.None : HitTestMode.Default)
      .accessibilityLevel(this.shelfCarouselScroll >= this.shelfCarouselExtent() ? 'no-hide-descendants' : 'auto')
  }

  /** 书架搜索框与「继续阅读」同一行，保持同高和相同圆角。 */
  @Builder
  private buildShelfSearchField(grow: boolean) {
    TextInput({ text: this.shelfSearchInput, placeholder: '搜索书名、作者或标签' })
      .layoutWeight(grow ? 1 : 0)
      .width(grow ? '100%' : this.shelfResumeVisible() ? '40%' : '53%')
      .height(46).flexShrink(0).fontSize(16).maxLength(120)
      .fontColor(this.shelfFilterForeground(false)).placeholderColor(this.shelfFilterForeground(false))
      .attributeModifier(this.appNavigationGlass<TextInputAttribute>(this.activeAppColors().panel)).borderRadius(24).clip(true)
      .cancelButton({ style: CancelButtonStyle.INPUT })
      .enterKeyType(EnterKeyType.Search).accessibilityText('搜索书架')
      .onChange((value: string) => {
        this.shelfSearchInput = value;
        if (this.shelfOffset > 0) this.resetShelfScroll();
      })
  }

  /** 搜索框右侧的继续阅读：尺寸、圆角、玻璃材质都和搜索框一致，只保留最近一本书。 */
  @Builder
  private buildShelfResumeInline() {
    ForEach(this.shelfReadingEntry().slice(0, 1), (book: Book) => {
      Button({ type: ButtonType.Normal, buttonStyle: ButtonStyleMode.NORMAL }) {
        Row({ space: 6 }) {
          AppSymbol({ icon: $r('sys.symbol.book_pages'), glyphSize: 18, color: this.appIconColor() })
          Text(this.shelfReadAction(book)).fontSize(15).maxLines(1)
            .textOverflow({ overflow: TextOverflow.Ellipsis }).fontColor(this.activeAppColors().text)
        }
      }
      .height(46).padding({ left: 14, right: 14 }).flexShrink(0)
      .attributeModifier(this.appNavigationGlass<ButtonAttribute>(this.activeAppColors().panel))
      .borderRadius(24).clip(true)
      .accessibilityText(`${this.shelfReadAction(book)}《${book.name}》`)
      .onClick(() => { this.openSavedBook(book, 'reader'); })
    }, (book: Book): string => `${book.origin}|${book.bookUrl}|${book.durChapterTime}`)
  }

  @Builder
  private buildShelfFilterStrip(width: string) {
    Scroll() {
      Row({ space: 6 }) {
        this.shelfFilterButton('全部', 0)
        this.buildShelfLocalFilter()
        this.shelfFilterButton('在线书籍', 2)
        this.shelfFilterButton('最近阅读', 3)
        ForEach(this.shelfLayout.groups, (group: ShelfGroup) => {
          this.buildShelfGroupFilter(group)
        }, (group: ShelfGroup): string => group.id)
      }
    }.scrollable(ScrollDirection.Horizontal)
      .attributeModifier(new AppScrollBar<ScrollAttribute>(this.useDarkAppearance())).padding({ bottom: APP_SCROLL_BAR_GUTTER })
      .width(width).height(46 + APP_SCROLL_BAR_GUTTER).flexShrink(0).align(Alignment.Start)
  }

  /** 书架分类里的「本机书籍／分组」按钮：固定宽度、长按切换分组。 */
  @Builder
  private buildShelfLocalFilter() {
    Button({ type: ButtonType.Normal, buttonStyle: ButtonStyleMode.NORMAL }) {
      Text('本机书籍')
        .fontSize(14).maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
        .fontColor(this.shelfFilterForeground(this.shelfFilter === 1 && this.shelfActiveGroup() === null))
    }
    .constraintSize({ minHeight: 44, minWidth: 88, maxWidth: 112 }).padding({ left: 12, right: 12 })
    .attributeModifier(this.appControlGlass<ButtonAttribute>(this.shelfFilterSurface(this.shelfFilter === 1 && this.shelfActiveGroup() === null)))
    .accessibilitySelected(this.shelfFilter === 1 && this.shelfActiveGroup() === null)
    .accessibilityText(this.shelfActiveGroup() === null ? '本机书籍，长按切换分组' :
      `本机书籍，当前分组${this.shelfScopeLabel()}，长按切换分组`)
    .onClick(() => { void this.chooseShelfGroup(''); })
    .gesture(LongPressGesture({ repeat: false, duration: 450 }).onAction(() => { this.openShelfGroupPicker(); }))
  }

  @Builder
  private buildShelfGroupFilter(group: ShelfGroup) {
    Button({ type: ButtonType.Normal, buttonStyle: ButtonStyleMode.NORMAL }) {
      Text(group.name).fontSize(14).maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
        .fontColor(this.shelfFilterForeground(this.shelfFilter === 1 && this.shelfLayout.selectedGroupId === group.id))
    }.constraintSize({ minHeight: 44, minWidth: 88, maxWidth: 112 }).padding({ left: 10, right: 10 })
      .attributeModifier(this.appControlGlass<ButtonAttribute>(this.shelfFilterSurface(
        this.shelfFilter === 1 && this.shelfLayout.selectedGroupId === group.id)))
      .accessibilityText(group.name)
      .accessibilitySelected(this.shelfFilter === 1 && this.shelfLayout.selectedGroupId === group.id)
      .onClick(() => { void this.chooseShelfGroup(group.id); })
      .bindContextMenu(this.buildShelfGroupMenu(group), ResponseType.LongPress)
  }

  @Builder
  private buildShelfGroupMenu(group: ShelfGroup) {
    Menu() {
      MenuItem({ content: '管理书架' }).onChange(() => { this.openShelfManagement(); this.shelfSelectScope(0); })
      MenuItem({ content: '删除分组' }).onChange(() => { this.confirmDeleteShelfGroup(group.id); })
    }
  }

  @Builder
  private buildShelfGroupPicker() {
    Column({ space: 10 }) {
      Row({ space: 8 }) {
        Text('切换分组').layoutWeight(1).fontSize(17).fontWeight(FontWeight.Medium)
          .fontColor(this.activeAppColors().text)
        Button('管理', { buttonStyle: ButtonStyleMode.TEXTUAL }).fontSize(14)
          .fontColor(this.appAccentForeground()).onClick(() => {
            this.shelfGroupPickerOpen = false; this.openShelfManagement(); this.shelfSelectScope(1);
          })
        Button('关闭', { buttonStyle: ButtonStyleMode.TEXTUAL }).fontSize(14)
          .fontColor(this.appAccentForeground()).onClick(() => { this.shelfGroupPickerOpen = false; })
      }.width('100%')
      Button({ type: ButtonType.Normal, buttonStyle: ButtonStyleMode.NORMAL }) {
        Text('全部分组').fontSize(15).fontColor(this.activeAppColors().text)
      }.width('100%').constraintSize({ minHeight: 44 }).padding({ left: 12, right: 12 })
        .attributeModifier(this.appControlGlass<ButtonAttribute>(this.activeAppColors().background))
        .accessibilitySelected(this.shelfLayout.selectedGroupId.length === 0)
        .onClick(() => { void this.chooseShelfGroup(''); })
      ForEach(this.shelfLayout.groups, (group: ShelfGroup) => {
        Row({ space: 8 }) {
          Button({ type: ButtonType.Normal, buttonStyle: ButtonStyleMode.NORMAL }) {
            Column({ space: 2 }) {
              Text(group.name).fontSize(15).maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
                .fontColor(this.activeAppColors().text)
              Text(`${shelfBooksInGroup(this.shelfBooks, this.shelfLayout, group.id).length} 本`)
                .fontSize(12).fontColor(this.activeAppColors().secondary)
            }.alignItems(HorizontalAlign.Start).width('100%')
          }.layoutWeight(1).constraintSize({ minHeight: 48 }).padding({ left: 12, right: 12 })
            .attributeModifier(this.appControlGlass<ButtonAttribute>(this.activeAppColors().background))
            .accessibilitySelected(this.shelfLayout.selectedGroupId === group.id)
            .onClick(() => { void this.chooseShelfGroup(group.id); })
          Button('删除', { buttonStyle: ButtonStyleMode.TEXTUAL }).fontSize(13)
            .fontColor('#FFC23B30').onClick(() => { this.confirmDeleteShelfGroup(group.id); })
        }.width('100%')
      }, (group: ShelfGroup): string => group.id)
      if (this.shelfNewGroupOpen) {
        this.buildShelfNewGroupEditor()
      } else {
        Button('新建分组', { buttonStyle: ButtonStyleMode.NORMAL })
          .width('100%').constraintSize({ minHeight: 42 }).fontSize(14)
          .attributeModifier(this.appControlGlass<ButtonAttribute>(this.activeAppColors().accent))
          .fontColor(this.activeAppColors().text).onClick(() => { this.openNewShelfGroup(); })
      }
      if (this.shelfLayoutMessage.length > 0) {
        Text(this.shelfLayoutMessage).width('100%').fontSize(13)
          .fontColor(this.shelfLayoutMessageIsError ? '#FFC23B30' : this.activeAppColors().secondary)
      }
    }.width('100%').padding(14).borderRadius(APP_CARD_RADIUS).backgroundColor(this.activeAppColors().panel)
  }

  @Builder
  private buildShelfNewGroupEditor() {
    Column({ space: 8 }) {
      TextInput({ text: this.shelfNewGroupName, placeholder: '分组名称，留空自动命名' })
        .width('100%').constraintSize({ minHeight: 42 }).fontSize(14).maxLength(40)
        .fontColor(this.activeAppColors().text).placeholderColor(this.activeAppColors().secondary)
        .onChange((value: string) => { this.shelfNewGroupName = value; })
      Row({ space: 8 }) {
        Button('自动命名', { buttonStyle: ButtonStyleMode.NORMAL }).layoutWeight(1)
          .constraintSize({ minHeight: 40 }).fontSize(13)
          .attributeModifier(this.appControlGlass<ButtonAttribute>(this.activeAppColors().background))
          .fontColor(this.activeAppColors().text)
          .onClick(() => { void this.createShelfGroupFromSelection(true); })
        Button('创建分组', { buttonStyle: ButtonStyleMode.NORMAL }).layoutWeight(1)
          .constraintSize({ minHeight: 40 }).fontSize(13)
          .attributeModifier(this.appControlGlass<ButtonAttribute>(this.activeAppColors().accent))
          .fontColor(this.activeAppColors().text)
          .enabled(!this.shelfLayoutSaving)
          .onClick(() => { void this.createShelfGroupFromSelection(false); })
      }.width('100%')
    }.width('100%').transition(this.appReveal(-6))
  }

  @Builder
  private buildShelfManageScopeButton(label: string, scope: number) {
    Button(label, { buttonStyle: ButtonStyleMode.NORMAL })
      .constraintSize({ minHeight: 32 }).fontSize(12).padding({ left: 10, right: 10 })
      .attributeModifier(this.appControlGlass<ButtonAttribute>(
        this.shelfManageScope === scope ? this.activeAppColors().accent : this.activeAppColors().background))
      .fontColor(this.shelfManageScope === scope ? colorOn(this.activeAppColors().accent) : this.activeAppColors().text)
      .onClick(() => { this.shelfManageScope = scope; this.shelfManageSelected = []; })
  }

  @Builder
  private buildShelfManageRow(book: Book) {
    Row({ space: 10 }) {
      Checkbox({ name: shelfBookKey(book), group: 'shelfManage' })
        .select(this.shelfBookSelected(book))
        .onChange((value: boolean): void => {
          if (value !== this.shelfBookSelected(book)) this.toggleShelfManageBook(book);
        })
      Column({ space: 3 }) {
        Text(book.name).fontSize(15).maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
          .fontColor(this.activeAppColors().text)
        Text(`${book.author.length > 0 ? book.author : '未知作者'} · ${this.isLocalBook(book) ? '本机' : '在线'}`)
          .fontSize(12).fontColor(this.activeAppColors().secondary)
        Text((book.durChapterTitle ?? '').length > 0 ? `读到 ${book.durChapterTitle}` :
          (book.totalChapterNum > 0 ? `共 ${book.totalChapterNum} 章` : '尚未开始阅读'))
          .fontSize(12).fontColor(this.activeAppColors().secondary).maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
      }.layoutWeight(1).alignItems(HorizontalAlign.Start)
      Button(this.shelfExportingKey === shelfBookKey(book) ? '导出中' : '导出缓存',
        { buttonStyle: ButtonStyleMode.TEXTUAL }).fontSize(12)
        .fontColor(this.appAccentForeground())
        .enabled(this.shelfExportingKey.length === 0)
        .onClick(() => { void this.exportBookCache(book); })
    }.width('100%').padding(10).borderRadius(12).backgroundColor(this.activeAppColors().background)
      .accessibilityText(`${book.name}，${this.shelfBookSelected(book) ? '已勾选' : '未勾选'}`)
  }

  @Builder
  private buildShelfDragPreview(book: Book) {
    Text(book.name).fontSize(15).maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
      .padding(12).borderRadius(APP_CARD_RADIUS).backgroundColor(this.activeAppColors().panel)
      .fontColor(this.activeAppColors().text).shadow({ radius: 8, color: '#33000000', offsetY: 2 })
  }

  private shelfManagementBottom(): number {
    const floating = this.floatingMainNavVisible();
    const playback = floating && this.playbackBarVisible() ? this.mainPlaybackHeight || 64 : 0;
    const systemInset = mainPageExtendsBottom() && !this.keyboardVisible ?
      Math.max(this.pageBottomInset, this.readerNavigationInset) : 0;
    return mainScrollTail(floating, playback) + systemInset;
  }

  private shelfManagementHeight(): number {
    const height = this.availableHeight || this.windowHeight;
    return Math.max(0, Math.min(height * 0.82, height - this.shelfManagementBottom() - this.mainPageTopPadding() - 8));
  }

  @Builder
  private buildShelfRefreshProgress() {
    Row({ space: 8 }) {
      LoadingProgress().width(20).height(20).color(this.activeAppColors().accent).accessibilityLevel('no')
      Text(`正在更新书籍信息 ${this.shelfRefreshProgress}`).layoutWeight(1).fontSize(13)
        .fontColor(this.activeAppColors().secondary)
      Button('取消', { buttonStyle: ButtonStyleMode.TEXTUAL }).fontSize(13)
        .fontColor(this.appAccentForeground()).constraintSize({ minHeight: 36 }).enabled(!this.shelfSaving)
        .onClick(() => this.cancelShelfCatalogRefresh())
    }.width('100%')
  }

  @Builder
  private buildShelfRefreshNotice() {
    Row() {
      Text(this.shelfRefreshNotice).fontSize(14).maxLines(3).textOverflow({ overflow: TextOverflow.Ellipsis })
        .fontColor(this.activeAppColors().text).textAlign(TextAlign.Center)
    }.constraintSize({ maxWidth: Math.min(340, Math.max(160, this.availableWidth - 40)) })
      .padding({ left: 18, right: 18, top: 12, bottom: 12 })
      .attributeModifier(new AppNavigationGlass<RowAttribute>(2, this.activeAppColors().panel, this.useDarkAppearance()))
      .borderRadius(20).margin({ bottom: this.shelfManagementBottom() + (this.shelfManageOpen ? 16 : 72) })
      .zIndex(2).hitTestBehavior(HitTestMode.None).accessibilityText(this.shelfRefreshNotice)
      .transition(appNoticeTransition(this.reduceAppMotion()))
  }

  @Builder
  private buildShelfManagementOverlay() {
    Stack({ alignContent: Alignment.Bottom }) {
      Column().width('100%').height('100%').backgroundColor('#66000000')
        .onClick(() => { this.closeShelfManagement(); })
        .transition(appNoticeTransition(this.reduceAppMotion()))
      Column({ space: 10 }) {
        Row({ space: 8 }) {
          Text('书架管理').layoutWeight(1).fontSize(20).fontWeight(FontWeight.Bold)
            .fontColor(this.activeAppColors().text)
          Button('完成', { buttonStyle: ButtonStyleMode.TEXTUAL }).fontSize(15)
            .fontColor(this.appAccentForeground()).onClick(() => { this.closeShelfManagement(); })
        }.width('100%')
        Row({ space: 6 }) {
          ForEach(SHELF_SORT_VALUES, (mode: string, index: number) => {
            Button(SHELF_SORT_LABELS[index], { buttonStyle: ButtonStyleMode.NORMAL }).layoutWeight(1)
              .constraintSize({ minHeight: 38 }).fontSize(12).padding({ left: 2, right: 2 })
              .attributeModifier(this.appControlGlass<ButtonAttribute>(
                this.shelfLayout.sortMode === mode ? this.activeAppColors().accent : this.activeAppColors().background))
              .fontColor(this.shelfLayout.sortMode === mode ? colorOn(this.activeAppColors().accent) :
                this.activeAppColors().text)
              .onClick(() => { void this.setShelfSortMode(mode); })
          }, (mode: string): string => mode)
        }.width('100%')
        Row({ space: 6 }) {
          this.buildShelfManageScopeButton('全部', 0)
          this.buildShelfManageScopeButton('本机', 1)
          this.buildShelfManageScopeButton('在线', 2)
          Button('新建分组', { buttonStyle: ButtonStyleMode.TEXTUAL }).fontSize(12)
            .fontColor(this.appAccentForeground()).onClick(() => { this.openNewShelfGroup(); })
        }.width('100%')
        Row({ space: 8 }) {
          Text(`已选 ${this.shelfManageSelected.length} 本`).layoutWeight(1).fontSize(13)
            .fontColor(this.activeAppColors().secondary)
          Button('更新选中书籍', { buttonStyle: ButtonStyleMode.TEXTUAL }).fontSize(13)
            .fontColor(this.appAccentForeground()).constraintSize({ minHeight: 40 }).padding({ left: 6, right: 6 })
            .enabled(this.shelfManageSelected.length > 0 && !this.shelfRefreshing && !this.shelfSaving)
            .onClick(() => { void this.refreshShelfCatalogsFromPull(this.shelfManageSelected.slice()); })
          Button(this.shelfMoveGroupOpen ? '收起分组' : '移入分组', { buttonStyle: ButtonStyleMode.TEXTUAL })
            .fontSize(13).fontColor(this.appAccentForeground())
            .enabled(this.shelfManageSelected.length > 0 && !this.shelfLayoutSaving)
            .onClick(() => {
              this.shelfMoveGroupOpen = !this.shelfMoveGroupOpen;
              if (this.shelfMoveGroupOpen) this.shelfNewGroupOpen = false;
            })
        }.width('100%')
        if (this.shelfNewGroupOpen) {
          Column() { this.buildShelfNewGroupEditor() }.width('100%').transition(this.appReveal(-6))
        }
        if (this.shelfRefreshing) this.buildShelfRefreshProgress()
        if (this.shelfMoveGroupOpen) {
          Scroll() {
            Column({ space: 6 }) {
              ForEach(this.shelfLayout.groups, (group: ShelfGroup) => {
                Button(group.name, { buttonStyle: ButtonStyleMode.NORMAL }).width('100%')
                  .constraintSize({ minHeight: 38 }).fontSize(13)
                  .attributeModifier(this.appControlGlass<ButtonAttribute>(this.activeAppColors().background))
                  .fontColor(this.activeAppColors().text)
                  .onClick(() => { void this.moveSelectedShelfBooksToGroup(group.id); })
              }, (group: ShelfGroup): string => group.id)
              if (this.shelfLayout.groups.length === 0) {
                Text('还没有分组，先新建一个分组').fontSize(13).fontColor(this.activeAppColors().secondary)
              }
            }.width('100%')
          }.width('100%').constraintSize({ maxHeight: Math.min(150, this.shelfManagementHeight() * 0.24) })
            .align(Alignment.Top).attributeModifier(new AppScrollBar<ScrollAttribute>(this.useDarkAppearance()))
            .padding({ right: APP_SCROLL_BAR_GUTTER }).transition(this.appReveal(-6))
        }
        if (this.shelfManageMessage.length > 0 || this.shelfLayoutMessage.length > 0) {
          Text(this.shelfManageMessage.length > 0 ? this.shelfManageMessage : this.shelfLayoutMessage)
            .width('100%').fontSize(13)
            .fontColor(this.shelfManageMessageIsError ? '#FFC23B30' : this.activeAppColors().secondary)
        }
        List({ space: 8 }) {
          ForEach(this.shelfManageBooks(), (book: Book) => {
            ListItem() {
              this.buildShelfManageRow(book)
            }
          }, (book: Book): string => shelfBookKey(book))
        }.width('100%').layoutWeight(1).attributeModifier(new AppScrollBar<ListAttribute>(this.useDarkAppearance()))
          .padding({ right: APP_SCROLL_BAR_GUTTER })
          .editMode(this.shelfLayout.sortMode === SHELF_SORT_MANUAL)
          .onItemDragStart((event: ItemDragInfo, itemIndex: number) => {
            this.shelfDragIndex = itemIndex;
            return this.buildShelfDragPreview(this.shelfManageBooks()[itemIndex]);
          })
          .onItemDrop((event: ItemDragInfo, itemIndex: number, insertIndex: number, isSuccess: boolean) => {
            if (!isSuccess) return;
            void this.moveShelfBookManually(itemIndex, insertIndex);
          })
        Row({ space: 8 }) {
          Button('全选', { buttonStyle: ButtonStyleMode.NORMAL }).layoutWeight(1)
            .constraintSize({ minHeight: 40 }).fontSize(13)
            .attributeModifier(this.appControlGlass<ButtonAttribute>(this.activeAppColors().background))
            .fontColor(this.activeAppColors().text)
            .onClick(() => { this.selectAllShelfManageBooks(true); })
          Button('反选', { buttonStyle: ButtonStyleMode.NORMAL }).layoutWeight(1)
            .constraintSize({ minHeight: 40 }).fontSize(13)
            .attributeModifier(this.appControlGlass<ButtonAttribute>(this.activeAppColors().background))
            .fontColor(this.activeAppColors().text)
            .onClick(() => { this.invertShelfManageSelection(); })
          Button('删除', { buttonStyle: ButtonStyleMode.NORMAL }).layoutWeight(1)
            .constraintSize({ minHeight: 40 }).fontSize(13).backgroundColor('#FFC23B30')
            .fontColor('#FFFFFFFF')
            .enabled(this.shelfManageSelected.length > 0 && !this.shelfSaving)
            .onClick(() => { this.confirmDeleteSelectedShelfBooks(); })
        }.width('100%')
        Row({ space: 8 }) {
          Button('导入书单', { buttonStyle: ButtonStyleMode.NORMAL }).layoutWeight(1)
            .constraintSize({ minHeight: 40 }).fontSize(13)
            .attributeModifier(this.appControlGlass<ButtonAttribute>(this.activeAppColors().background))
            .fontColor(this.activeAppColors().text)
            .onClick(() => { void this.importShelfBookList(); })
          Button('导出书单', { buttonStyle: ButtonStyleMode.NORMAL }).layoutWeight(1)
            .constraintSize({ minHeight: 40 }).fontSize(13)
            .attributeModifier(this.appControlGlass<ButtonAttribute>(this.activeAppColors().background))
            .fontColor(this.activeAppColors().text)
            .onClick(() => { void this.exportShelfBookList(); })
        }.width('100%')
      }.width('100%').constraintSize({ maxWidth: 760 })
        .height(this.shelfManagementHeight())
        .padding(16).margin({ bottom: this.shelfManagementBottom() })
        .borderRadius(20).backgroundColor(this.activeAppColors().panel)
        .onClick(() => {}).transition(this.appSheetTransition())
    }.width('100%').height('100%')
  }

  @Builder
  private buildSelectableShelfArtwork(book: Book, width: number, height: number) {
    Stack({ alignContent: Alignment.BottomEnd }) {
      BookArtwork({ book: book, source: this.findSourceByOrigin(book.origin), persistCover: true,
        artworkWidth: width, artworkHeight: height, paper: this.activeAppColors().panel,
        ink: this.activeAppColors().secondary, localArtwork: (entry: Book): string => this.localBookArtwork(entry) })
      if (this.shelfSelectingBooks) {
        if (this.shelfSelectedBooks.has(shelfBookKey(book))) {
          Stack() {
            AppSymbol({ icon: $r('sys.symbol.checkmark'), glyphSize: 14, color: '#FFFFFFFF' })
          }.width(24).height(24).margin({ right: 4, bottom: 4 }).borderRadius(12)
            .backgroundColor('#FF176844').hitTestBehavior(HitTestMode.None).accessibilityLevel('no')
        } else {
          Column().width('100%').height('100%').backgroundColor('#8CFFFFFF')
            .hitTestBehavior(HitTestMode.None).accessibilityLevel('no')
        }
      }
    }.width(width).height(height).borderRadius(8).clip(true)
  }

  @Builder
  private shelfSelectionAction(label: string, available: boolean, destructive: boolean, rail: boolean, action: () => void) {
    Button(label, { buttonStyle: ButtonStyleMode.NORMAL })
      .layoutWeight(rail ? 0 : 1).width(rail ? '100%' : undefined)
      .constraintSize({ minHeight: rail ? 34 : 44 }).fontSize(rail && this.expandedMainRailVisible() ? 10 : 12)
      .padding({ left: 2, right: 2 })
      .attributeModifier(this.actionGlass(false, destructive, 16)).enabled(available).onClick(action)
  }

  @Builder
  private buildShelfSelectionToolbar(rail: boolean) {
    Flex({ direction: rail ? FlexDirection.Column : FlexDirection.Row, space: { main: LengthMetrics.vp(4) } }) {
      this.shelfSelectionAction('全选', !this.shelfSelectionDeleting, false, rail, () => this.selectShelfFilterBooks(false))
      this.shelfSelectionAction('反选', !this.shelfSelectionDeleting, false, rail, () => this.selectShelfFilterBooks(true))
      this.shelfSelectionAction('更新信息', this.shelfSelectedBooks.size > 0 && !this.shelfSelectionDeleting && !this.shelfRefreshing,
        false, rail, () => { void this.refreshShelfCatalogsFromPull(Array.from(this.shelfSelectedBooks)); })
      this.shelfSelectionAction('添加分组', this.shelfSelectedBooks.size > 0 && !this.shelfSelectionDeleting && this.shelfLayoutReady,
        false, rail, () => { this.shelfSelectionGroupName = ''; this.shelfSelectionGroupsOpen = true; })
      this.shelfSelectionAction('删除', this.shelfSelectedBooks.size > 0 && !this.shelfSelectionDeleting && !this.shelfSaving &&
        !this.shelfRefreshing && !this.cacheClearing, true, rail, () => this.confirmShelfSelectionDelete(Array.from(this.shelfSelectedBooks)))
    }.width(rail ? '100%' : this.floatingNavWidth()).margin({ bottom: rail ? 8 : 6 })
  }

  @Builder
  private buildShelfBookActionOverlay(book: Book) {
    Stack({ alignContent: Alignment.Center }) {
      Column().width('100%').height('100%').backgroundColor('#70000000')
        .accessibilityText('关闭封面预览').onClick(() => { this.shelfActionBook = null; })
        .transition(appNoticeTransition(this.reduceAppMotion()))
      Column({ space: 14 }) {
        BookArtwork({ book: book, source: this.findSourceByOrigin(book.origin), persistCover: true,
          artworkWidth: this.shelfPreviewWidth(), artworkHeight: Math.round(this.shelfPreviewWidth() * 1.44),
          paper: this.activeAppColors().panel, ink: this.activeAppColors().secondary,
          localArtwork: (entry: Book): string => this.localBookArtwork(entry) })
        Row({ space: 8 }) {
          Button('详情', { buttonStyle: ButtonStyleMode.NORMAL }).layoutWeight(1).constraintSize({ minHeight: 44 })
            .fontSize(13).attributeModifier(this.actionGlass()).onClick(() => {
              this.shelfActionBook = null;
              void this.openSavedBook(book, 'detail');
            })
          Button('多选', { buttonStyle: ButtonStyleMode.NORMAL }).layoutWeight(1).constraintSize({ minHeight: 44 })
            .fontSize(13).attributeModifier(this.actionGlass()).onClick(() => this.startShelfSelection(book))
          Button('删除', { buttonStyle: ButtonStyleMode.NORMAL }).layoutWeight(1).constraintSize({ minHeight: 44 })
            .fontSize(13).backgroundColor('#FFB3261E').fontColor('#FFFFFFFF')
            .enabled(!this.shelfSaving && !this.shelfSelectionDeleting && !this.shelfRefreshing && !this.cacheClearing)
            .onClick(() => this.confirmShelfSelectionDelete([shelfBookKey(book)]))
        }.width(230)
      }.onClick(() => {}).transition(this.appDialogTransition())
    }.width('100%').height('100%').zIndex(6).hitTestBehavior(HitTestMode.Default)
  }

  private shelfPreviewWidth(): number {
    return Math.max(100, Math.min(180, Math.floor(((this.availableHeight || this.windowHeight || 640) - 120) / 1.44)));
  }

  @Builder
  private buildShelfSelectionGroupOverlay() {
    Stack({ alignContent: Alignment.Center }) {
      Column().width('100%').height('100%').backgroundColor('#66000000').accessibilityText('关闭分组选择')
        .onClick(() => { this.shelfSelectionGroupsOpen = false; })
        .transition(appNoticeTransition(this.reduceAppMotion()))
      Column({ space: 10 }) {
        Text('添加到分组').width('100%').fontSize(18).fontWeight(FontWeight.Medium).fontColor(this.activeAppColors().text)
        Scroll() {
          Column({ space: 6 }) {
            ForEach(this.shelfLayout.groups, (group: ShelfGroup) => {
              Button(group.name, { buttonStyle: ButtonStyleMode.NORMAL }).width('100%').constraintSize({ minHeight: 44 })
                .attributeModifier(this.actionGlass()).enabled(!this.shelfLayoutSaving)
                .onClick(() => { void this.addShelfSelectionToGroup(group.id); })
            }, (group: ShelfGroup): string => group.id)
          }.width('100%')
        }.width('100%').constraintSize({ maxHeight: 144 })
          .attributeModifier(new AppScrollBar<ScrollAttribute>(this.useDarkAppearance())).padding({ right: APP_SCROLL_BAR_GUTTER })
        TextInput({ text: this.shelfSelectionGroupName, placeholder: '新分组名称' }).maxLength(48)
          .onChange((name: string) => { this.shelfSelectionGroupName = name; })
        Button('新建分组', { buttonStyle: ButtonStyleMode.NORMAL }).width('100%').constraintSize({ minHeight: 44 })
          .attributeModifier(this.actionGlass(true)).enabled(!this.shelfLayoutSaving)
          .onClick(() => { void this.addShelfSelectionToGroup(''); })
      }.width('85%').constraintSize({ maxWidth: 380 }).padding(16).borderRadius(20)
        .backgroundColor(this.activeAppColors().panel).onClick(() => {}).transition(this.appDialogTransition())
    }.width('100%').height('100%').zIndex(6).hitTestBehavior(HitTestMode.Default)
  }

  @Builder
  private buildShelfCover(book: Book) {
    Button({ type: ButtonType.Normal, buttonStyle: ButtonStyleMode.NORMAL }) {
      Column({ space: 6 }) {
        this.buildSelectableShelfArtwork(book, this.shelfTileWidth(), Math.round(this.shelfTileWidth() * 1.44))
        Text(book.name).width('100%').fontSize(14).fontWeight(FontWeight.Medium)
          .fontColor(this.activeAppColors().text).textAlign(TextAlign.Center)
          .maxLines(2).textOverflow({ overflow: TextOverflow.Ellipsis })
      }.width('100%')
    }.width(this.shelfTileWidth()).padding(0).backgroundColor(Color.Transparent)
      .accessibilityText(book.name)
      .accessibilityDescription(this.shelfSelectingBooks ? '点按选择书籍' : `${this.shelfReadAction(book)}，长按打开书籍操作`)
      .accessibilitySelected(this.shelfSelectedBooks.has(shelfBookKey(book)))
      .onClick(() => {
        if (this.shelfSelectingBooks) this.toggleShelfSelection(book);
        else void this.openSavedBook(book, 'reader');
      })
      .gesture(LongPressGesture({ repeat: false, duration: 450 }).onAction(() => this.openShelfBookActions(book)))
  }

  @Builder
  private buildShelfCard(book: Book) {
    Column({ space: 8 }) {
      Button({ type: ButtonType.Normal, buttonStyle: ButtonStyleMode.NORMAL }) {
        Row({ space: 12 }) {
          this.buildSelectableShelfArtwork(book, 56, 80)
          Column({ space: 4 }) {
            Text(book.name).width('100%').fontSize(17).fontWeight(FontWeight.Medium).fontColor(this.activeAppColors().text)
              .maxLines(2).textOverflow({ overflow: TextOverflow.Ellipsis })
            Text(`${book.author || '未知作者'} · ${book.originName}`).width('100%').fontSize(14)
              .fontColor(this.activeAppColors().secondary).maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
            Text(this.shelfProgress(book)).width('100%').fontSize(14).fontColor(this.activeAppColors().secondary)
              .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
          }.layoutWeight(1).alignItems(HorizontalAlign.Start)
        }.width('100%')
      }.width('100%').padding(0).backgroundColor(Color.Transparent)
        .accessibilityText(`${book.name}，书籍详情`).accessibilityDescription(this.shelfProgress(book))
        .accessibilitySelected(this.shelfSelectedBooks.has(shelfBookKey(book)))
        .onClick(() => {
          if (this.shelfSelectingBooks) this.toggleShelfSelection(book);
          else void this.openSavedBook(book, 'detail');
        })
        .gesture(LongPressGesture({ repeat: false, duration: 450 }).onAction(() => this.openShelfBookActions(book)))
      if (!this.shelfSelectingBooks) {
        Row({ space: 6 }) {
        Button(this.shelfReadAction(book), { buttonStyle: ButtonStyleMode.NORMAL })
          .layoutWeight(1).constraintSize({ minHeight: 44 }).fontSize(14)
          .attributeModifier(this.actionGlass())
          .accessibilityDescription(book.name).onClick(() => this.openSavedBook(book, 'reader'))
        Button('章节', { buttonStyle: ButtonStyleMode.NORMAL }).layoutWeight(1).constraintSize({ minHeight: 44 })
          .fontSize(14).attributeModifier(this.actionGlass())
          .accessibilityDescription(book.name).onClick(() => this.openSavedBook(book, 'toc'))
        Button('移出', { buttonStyle: ButtonStyleMode.NORMAL }).layoutWeight(1).constraintSize({ minHeight: 44 })
          .fontSize(14).attributeModifier(this.actionGlass())
          .accessibilityText(`移出书架：${book.name}`).enabled(this.shelfReady && !this.shelfSaving)
          .onClick(() => this.removeFromShelf(book))
        }.width('100%')
      }
    }.width(this.shelfCardWidth()).padding(12).borderRadius(APP_CARD_RADIUS).backgroundColor(this.contentGroupTint())
  }

  private animateSourceDisclosure(toggle: () => void): void {
    if (this.reduceAppMotion()) {
      toggle();
      return;
    }
    this.getUIContext().animateTo(appLayoutAnimation(false), toggle);
  }

  /** Every inline expandable section shares one reveal so panel and card disclosures match. */
  private appReveal(distance: number = 8): TransitionEffect {
    return appRevealTransition(this.appMotionDamping(), this.reduceAppMotion(), distance);
  }

  private sourceDisclosureTransition(): TransitionEffect {
    return this.appReveal(-6);
  }

  @Builder
  private buildExploreMenuToggle(label: string, expanded: boolean, toggle: () => void) {
    Button({ type: ButtonType.Circle, buttonStyle: ButtonStyleMode.NORMAL }) {
      AppSymbol({ icon: expanded ? $r('sys.symbol.chevron_up') : $r('sys.symbol.chevron_down'), glyphSize: 16,
        color: label === '书源' ? this.shelfFilterForeground(false) : this.activeAppColors().text })
    }
    .attributeModifier(label === '书源' ?
      this.appControlGlass<ButtonAttribute>(this.activeAppColors().panel, SOURCE_CHIP_RADIUS) :
      new AppIconGlass(this.appIconBlur(), this.activeAppColors().panel, this.useDarkAppearance(), this.appNavBlur()))
    .width(44).height(44).padding(0)
    .accessibilityText(`${expanded ? '收起' : '展开'}${label}列表`)
    .onClick(() => this.animateSourceDisclosure(toggle))
  }

  private collapsedSourceStartIndex(search: boolean): number {
    const rows = search ? this.searchPickerRows : this.explorePickerRows;
    return Math.max(0, rows.findIndex((source: BookSource) => this.collapsedSourceSelected(source, search)));
  }

  private collapsedSourceSelected(source: BookSource, search: boolean): boolean {
    return search ? this.isSearchSourceSelected(source) : source.bookSourceUrl === this.exploreSourceUrl;
  }

  @Builder
  private buildCollapsedSourceBar(search: boolean) {
    List({ space: 8, initialIndex: this.collapsedSourceStartIndex(search) }) {
      Repeat(search ? this.searchPickerRows : this.explorePickerRows).each((item: RepeatItem<BookSource>) => {
        ListItem() {
          this.buildSourceChip(item.item, search, SOURCE_CHIP_WIDTH, false, true)
        }
      }).key((source: BookSource): string => source.bookSourceUrl).virtualScroll()
    }.width('100%').height(SOURCE_CHIP_HEIGHT + APP_SCROLL_BAR_GUTTER + 2).listDirection(Axis.Horizontal)
      .attributeModifier(new AppScrollBar<ListAttribute>(this.useDarkAppearance())).padding({ bottom: APP_SCROLL_BAR_GUTTER })
      .onDidScroll((delta: number, state: ScrollState) => {
        this.trackAdaptiveScroll(search ? 'search' : 'explore', 'source-strip', delta, state);
      })
      .onTouch((event: TouchEvent): void => {
        if (!search) this.trackMainChildSwipe(event);
      })
  }

  @Builder
  private buildSelectedSearchSourceBar() {
    List({ space: 8 }) {
      ForEach(this.getScopedSearchSources(), (source: BookSource) => {
        ListItem() {
          this.buildSourceChip(source, true, SOURCE_CHIP_WIDTH, false, true)
        }
      }, (source: BookSource): string => source.bookSourceUrl)
    }.width('100%').height(SOURCE_CHIP_HEIGHT + APP_SCROLL_BAR_GUTTER + 2).listDirection(Axis.Horizontal)
      .attributeModifier(new AppScrollBar<ListAttribute>(this.useDarkAppearance())).padding({ bottom: APP_SCROLL_BAR_GUTTER })
      .onDidScroll((delta: number, state: ScrollState) => this.trackAdaptiveScroll('search', 'source-strip', delta, state))
  }

  @Builder
  private buildSourcePickerTray(search: boolean, expanded: boolean, toggle: () => void) {
    Row({ space: 6 }) {
      if (search && !this.isSearchSourcePickerExpanded() && !this.searchGlobalMode) {
        Column() { this.buildSelectedSearchSourceBar() }.layoutWeight(1)
      } else if ((search ? this.searchPickerRows : this.explorePickerRows).length > 0) {
        Column() { this.buildCollapsedSourceBar(search) }.layoutWeight(1)
      } else if (search && this.cachedSearchSources.length === 0) {
        Text('尚无可用书源').layoutWeight(1).padding({ left: 12 })
          .fontSize(14).fontColor(this.activeAppColors().secondary)
        if (this.importedSources.length === 0) this.buildSearchImportButton()
      } else {
        Text((search ? !this.searchPicker.all : sourcePickerIsQuick(this.explorePicker)) ?
          (search ? '暂无可搜索的收藏书源' : '暂无可探索的收藏书源') : '当前筛选无匹配书源')
          .layoutWeight(1).padding({ left: 12 })
          .fontSize(14).fontColor(this.activeAppColors().secondary)
          .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
      }
      this.buildExploreMenuToggle('书源', expanded, toggle)
    }.width('100%').height(SOURCE_CHIP_HEIGHT + 8 + APP_SCROLL_BAR_GUTTER).padding(4)
      .borderRadius(SOURCE_CHIP_RADIUS).clip(true)
      .attributeModifier(this.appNavigationGlass<RowAttribute>(this.activeAppColors().panel))
  }

  @Builder
  private buildExploreCategoryTabs() {
    Row({ space: 6 }) {
      if (this.visibleExploreKinds().length > 0) {
        List({ space: 6,
          initialIndex: Math.max(0, this.visibleExploreKinds().indexOf(this.activeExploreKindIndex)) }) {
          ForEach(this.visibleExploreKinds(), (index: number) => {
            ListItem() {
              Button(this.exploreKinds[index].displayTitle, { buttonStyle: ButtonStyleMode.NORMAL })
                .height(44).constraintSize({ maxWidth: 184 }).padding({ left: 14, right: 14 })
                .fontSize(14).labelStyle({ maxLines: 1, overflow: TextOverflow.Ellipsis })
                .fontColor(this.activeExploreKindIndex === index ?
                  colorOn(this.activeAppColors().accent) : this.activeAppColors().text)
                .attributeModifier(this.selectedGlass(this.activeExploreKindIndex === index, true))
                .accessibilitySelected(this.activeExploreKindIndex === index)
                .accessibilityDescription('长按搜索分类书籍')
                .enabled((!this.exploring || this.activeExploreKindIndex === index) &&
                  !this.exploreActionRunning && !this.exploreKindsLoading && this.jsReady)
                .onClick(() => { void this.selectExploreKind(index); })
                .gesture(LongPressGesture({ repeat: false }).onAction(() => {
                  void this.selectExploreKind(index, true);
                }))
            }
          }, (index: number): string => `${index}|${this.exploreKinds[index].displayTitle}`)
        }.layoutWeight(1).height(44 + APP_SCROLL_BAR_GUTTER).listDirection(Axis.Horizontal)
          .attributeModifier(new AppScrollBar<ListAttribute>(this.useDarkAppearance())).padding({ bottom: APP_SCROLL_BAR_GUTTER })
          .onDidScroll((delta: number, state: ScrollState) => {
            this.trackAdaptiveScroll('explore', 'explore-tags', delta, state);
          })
          .onTouch((event: TouchEvent): void => this.trackMainChildSwipe(event))
      } else {
        Text('分类').layoutWeight(1).fontSize(18).fontColor(this.activeAppColors().text)
      }
      if (this.hasExploreControls()) {
        this.buildExploreMenuToggle('分类选项', this.exploreKindsExpanded, () => {
          this.exploreKindsExpanded = !this.exploreKindsExpanded;
        })
      }
    }.width('100%')
  }

  @Builder
  private buildExploreBookSearch() {
    Row({ space: 8 }) {
      TextInput({ text: this.exploreBookQuery, placeholder: '搜索本分类已加载的书籍',
        controller: this.exploreBookQueryInput })
        .id('explore-book-query').layoutWeight(1).height(44).maxLength(120).enterKeyType(EnterKeyType.Search)
        .fontColor(this.activeAppColors().text).placeholderColor(this.activeAppColors().secondary)
        .attributeModifier(this.appNavigationGlass<TextInputAttribute>(this.activeAppColors().panel)).borderRadius(24)
        .cancelButton({ style: CancelButtonStyle.INPUT }).accessibilityText('搜索本分类已加载的书籍')
        .onChange((query: string) => {
          this.exploreBookQuery = query;
          this.refreshExploreBookRows();
        })
        .onSubmit(() => this.exploreBookQueryInput.stopEditing())
        .onAppear(() => {
          try { this.getUIContext().getFocusController().requestFocus('explore-book-query'); } catch (_) {}
        })
      Button('关闭', { buttonStyle: ButtonStyleMode.TEXTUAL }).height(44)
        .fontColor(this.activeAppColors().text).onClick(() => this.closeExploreBookSearch())
    }.width('100%')
  }

  @Builder
  private buildExploreListHeader() {
    Column({ space: 16 }) {
      if (this.readerSection.length === 0) this.buildRootHeader('探索分类')
      this.buildSourcePickerTray(false, this.exploreSourcesExpanded, () => {
        this.exploreSourcesExpanded = !this.exploreSourcesExpanded;
      })
      if (this.exploreSourcesExpanded) {
        Column({ space: 12 }) {
          this.buildSourcePickerControls(false)
          this.buildSourcePickerGrid(false)
        }.width('100%').padding(16).borderRadius(APP_CARD_RADIUS).backgroundColor(this.contentGroupTint())
          .transition(this.sourceDisclosureTransition())
      }

      if (this.exploreKinds.length > 0) this.buildExploreCategoryTabs()
      if (this.hasExploreControls() && this.exploreKindsExpanded) {
        Column({ space: 10 }) {
          // 与上游 FlexboxLayout 一致：按 style 分配子项，不再把每个控件撑成整行。
          Flex({ wrap: FlexWrap.Wrap, justifyContent: FlexAlign.Start, alignItems: ItemAlign.Center }) {
            ForEach(this.exploreKinds, (kind: ExploreKind, index: number) => {
              if (kind.style.layout_wrapBefore) {
                // Flexbox 的 wrapBefore 没有同名 ArkUI 属性，用零高度整行项强制换行。
                Row()
                  .width('100%')
                  .height(0)
              }
              if (kind.type === 'button') {
                Button() {
                  Text(this.exploreActionRunning ? '正在执行探索操作…' : kind.displayTitle)
                    .textAlign(this.exploreContentAlign(kind))
                    .fontSize(14)
                }
                  .height(38)
                  .padding({ left: 12, right: 12 })
                  .margin(3)
                  .flexGrow(kind.style.layout_flexGrow)
                  .flexShrink(kind.style.layout_flexShrink)
                  .flexBasis(this.exploreFlexBasis(kind))
                  .alignSelf(this.exploreAlignSelf(kind))
                  .enabled(kind.action.trim().length > 0 && !this.exploring &&
                    !this.exploreActionRunning && !this.exploreKindsLoading && this.jsReady)
                  .backgroundColor(this.activeAppColors().background)
                  .onClick(() => {
                    this.executeExploreAction(index);
                  })
              } else if (kind.type === 'url' && kind.url.length > 0) {
                Button() {
                  Text(kind.displayTitle)
                    .textAlign(this.exploreContentAlign(kind))
                    .fontSize(14)
                    .fontColor(this.activeExploreKindIndex === index ? colorOn(this.activeAppColors().accent) : this.activeAppColors().text)
                }
                  .height(38)
                  .padding({ left: 12, right: 12 })
                  .margin(3)
                  .flexGrow(kind.style.layout_flexGrow)
                  .flexShrink(kind.style.layout_flexShrink)
                  .flexBasis(this.exploreFlexBasis(kind))
                  .alignSelf(this.exploreAlignSelf(kind))
                  .enabled(!this.exploring && !this.exploreActionRunning &&
                    !this.exploreKindsLoading && this.jsReady)
                  .attributeModifier(this.selectedGlass(this.activeExploreKindIndex === index, true))
                  .onClick(() => { void this.selectExploreKind(index); })
                  .gesture(LongPressGesture({ repeat: false }).onAction(() => {
                    void this.selectExploreKind(index, true);
                  }))
              } else if (kind.type === 'text') {
                TextInput({
                  text: this.exploreInfoVersion >= 0 && this.getActiveExploreSource() !== null ?
                    this.exploreService.getInfoValue(this.getActiveExploreSource()!, kind.title) : '',
                  placeholder: kind.displayTitle
                })
                  .height(42)
                  .margin(3)
                  .flexGrow(kind.style.layout_flexGrow)
                  .flexShrink(kind.style.layout_flexShrink)
                  .flexBasis(this.exploreFlexBasis(kind))
                  .alignSelf(this.exploreAlignSelf(kind))
                  .textAlign(this.exploreInputAlign(kind))
                  .fontSize(14)
                  .enabled(!this.exploring && !this.exploreActionRunning && !this.exploreKindsLoading && this.jsReady)
                  .fontColor(this.shelfFilterForeground(false)).placeholderColor(this.shelfFilterForeground(false))
                  .attributeModifier(this.appNavigationGlass<TextInputAttribute>(this.activeAppColors().panel)).borderRadius(24).clip(true)
                  .onChange((value: string) => {
                    this.changeExploreText(index, value);
                  })
              } else if (kind.type === 'toggle' && this.getActiveExploreSource() !== null) {
                Button() {
                  Text(this.exploreToggleText(kind))
                    .textAlign(this.exploreContentAlign(kind))
                    .fontSize(14)
                }
                  .height(38)
                  .padding({ left: 12, right: 12 })
                  .margin(3)
                  .flexGrow(kind.style.layout_flexGrow)
                  .flexShrink(kind.style.layout_flexShrink)
                  .flexBasis(this.exploreFlexBasis(kind))
                  .alignSelf(this.exploreAlignSelf(kind))
                  .enabled(!this.exploring && !this.exploreActionRunning && !this.exploreKindsLoading && this.jsReady)
                  .backgroundColor(this.activeAppColors().background)
                  .onClick(() => {
                    this.cycleExploreToggle(index);
                  })
              } else if (kind.type === 'select' && this.getActiveExploreSource() !== null) {
                Row({ space: 10 }) {
                  Text(kind.displayTitle)
                    .fontSize(14)
                    .fontColor(this.activeAppColors().text)
                  Select(this.exploreService.getOptions(kind).map((value: string) => {
                    const option: SelectOption = { value: value };
                    return option;
                  }))
                    .layoutWeight(1)
                    .value(this.exploreService.getInfoValue(this.getActiveExploreSource()!, kind.title))
                    // 旧值已不在 chars 时仅回退显示首项，不擅自改写已保存的 infoMap。
                    .selected(Math.max(0, this.exploreService.getOptions(kind).indexOf(
                      this.exploreService.getInfoValue(this.getActiveExploreSource()!, kind.title))))
                    .enabled(!this.exploring && !this.exploreActionRunning &&
                      !this.exploreKindsLoading && this.jsReady)
                    .onSelect((optionIndex: number, _value: string) => {
                      this.selectExploreOption(index, optionIndex);
                    })
                }
                .justifyContent(this.exploreSelectJustify(kind))
                .margin(3)
                .flexGrow(kind.style.layout_flexGrow)
                .flexShrink(kind.style.layout_flexShrink)
                .flexBasis(this.exploreFlexBasis(kind))
                .alignSelf(this.exploreAlignSelf(kind))
              } else {
                // 空 URL 只作为分组标题；其他控件在上面都有真实原生实现。
                Text(kind.displayTitle)
                  .margin(3)
                  .flexGrow(kind.style.layout_flexGrow)
                  .flexShrink(kind.style.layout_flexShrink)
                  .flexBasis(this.exploreFlexBasis(kind))
                  .alignSelf(this.exploreAlignSelf(kind))
                  .textAlign(this.exploreInputAlign(kind))
                  .fontSize(14)
                  .fontWeight(FontWeight.Medium)
                  .fontColor(this.activeAppColors().secondary)
                  .padding({ top: 8, bottom: 2 })
              }
            }, (kind: ExploreKind, index: number) =>
              `${index}|${kind.title}|${kind.url}|${kind.type}|${kind.action}|${kind.displayTitle}|` +
              `${JSON.stringify(kind.style)}|${kind.type === 'text' ? '' : this.exploreInfoVersion}`)
          }
          .width('100%')
        }
        .width('100%')
        .alignItems(HorizontalAlign.Start)
        .padding(16)
        .borderRadius(APP_CARD_RADIUS)
        .backgroundColor(this.contentGroupTint())
          .transition(this.sourceDisclosureTransition())
      }

      if (this.exploreBookSearchOpen) this.buildExploreBookSearch()
      if (this.exploreMessage.length > 0) {
        Text(this.exploreMessage)
          .width('100%')
          .fontSize(13)
          .lineHeight(19)
          .fontColor(this.exploreMessageIsError ? '#FFC23B30' : this.appAccentForeground())
      }
      if (this.exploreMessageIsError && this.getActiveExploreSource() !== null) {
        Button('登录与源变量').attributeModifier(this.buttonGlass())
          .width('100%')
          .onClick(() => {
            const source = this.getActiveExploreSource();
            if (source !== null) this.openSourceLogin(source, 'explore');
          })
      }

      if (this.exploring && this.explorePage === 0) {
        Row({ space: 10 }) {
          LoadingProgress().width(24).height(24)
          Text('正在读取分类书籍…')
            .fontSize(14)
            .fontColor(this.activeAppColors().secondary)
        }
        .width('100%')
        .justifyContent(FlexAlign.Center)
        .padding(24)
      }

      if (!this.exploring && !this.exploreKindsLoading &&
        (this.explorePage === 0 || this.exploreShowingSavedPage) && this.activeExploreKindIndex >= 0) {
        Button('重新加载当前分类').attributeModifier(this.buttonGlass())
          .width('100%')
          .constraintSize({ minHeight: 40 })
          .fontSize(14)
          .enabled(this.jsReady)
          .onClick(() => {
            if (this.explorePage > 0) this.resetExploreResults();
            this.executeExplore(false);
          })
      }

      if (this.explorePage > 0) {
        if (this.exploreBookQuery.trim().length > 0 && this.exploreVisibleBookCount === 0) {
          Text('已加载的书籍中没有匹配项').width('100%').fontSize(14).fontColor(this.activeAppColors().secondary)
        }
      }
    }.width('100%').padding({ top: this.readerSection.length === 0 ? this.mainPageTopPadding() : 0 })
  }

  @Builder
  private buildExploreBookCard(book: SearchBook) {
    Row({ space: 12 }) {
      BookArtwork({ book: createBookFromSearch(book), source: this.findImportedSource(book.origin),
        paper: this.activeAppColors().background, ink: this.activeAppColors().secondary })
      Column({ space: 7 }) {
        Row() {
          Text(book.name)
            .layoutWeight(1)
            .fontSize(17)
            .fontWeight(FontWeight.Medium)
            .fontColor(this.activeAppColors().text)
          Row({ space: 4 }) {
            Text('详情').fontSize(13).fontColor(this.appAccentForeground())
            AppSymbol({ icon: $r('sys.symbol.chevron_right'), glyphSize: 13, color: this.activeAppColors().accent })
          }
        }
        .width('100%')
        Text(book.author)
          .width('100%')
          .fontSize(14)
          .fontColor(this.activeAppColors().secondary)
        this.buildResultBookMetadata(book)
        if (book.intro) {
          Text(book.intro)
            .width('100%')
            .fontSize(13)
            .lineHeight(20)
            .maxLines(2)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
            .fontColor(this.activeAppColors().text)
        }
      }
      .alignItems(HorizontalAlign.Start)
      .layoutWeight(1)
    }
    .width('100%')
    .alignItems(VerticalAlign.Top)
    .padding(16)
    .borderRadius(APP_CARD_RADIUS)
    .backgroundColor(this.contentGroupTint())
    .onClick(() => {
      this.openBook(book, 'explore');
    })
  }

  @Builder
  private buildExplorePage() {
    Column({ space: 14 }) {
      if (this.readerSection.length > 0) this.buildBackHeader('探索分类')
      if (this.exploreSelectionRead || this.exploreShowingSavedPage) {
        List({ scroller: this.exploreScroller, space: 16 }) {
          ListItem() { this.buildExploreListHeader() }.width('100%')
          LazyForEach(this.exploreBookRows, (book: SearchBook) => {
            ListItem() { this.buildExploreBookCard(book) }.width('100%')
          }, (book: SearchBook): string => searchResultIdentity(book))
          if (this.explorePage > 0 && this.exploring) {
            ListItem() {
              LoadingProgress().width(24).height(24).accessibilityText('正在加载更多书籍')
            }
          } else if (this.explorePage > 0 && this.canAdvanceExplore()) {
            ListItem() {
              Button(this.exploreMessageIsError ? '重试加载更多' : '加载更多书籍', { buttonStyle: ButtonStyleMode.NORMAL })
                .width('100%').height(44).attributeModifier(this.actionGlass())
                .enabled(!this.exploreKindsLoading && !this.exploreActionRunning).onClick(() => {
                  void this.loadMoreExploreResults();
                })
            }.onVisibleAreaChange([0.1], (visible: boolean) => {
              if (visible) this.loadExploreNearEnd(true);
            })
          }
          this.buildBookListEnd(this.mainPageScrollTail())
        }.width('100%').layoutWeight(1).cachedCount(1)
          .attributeModifier(new AppScrollBar<ListAttribute>(this.useDarkAppearance())).padding({ right: APP_SCROLL_BAR_GUTTER })
          .onAreaChange((_: Area, area: Area) => { this.exploreViewportHeight = Number(area.height); })
          .clipContent(mainPageExtendsBottom() ? ContentClipMode.BOUNDARY : ContentClipMode.SAFE_AREA)
          .expandSafeArea(mainPageExtendsBottom() ? [] : [SafeAreaType.SYSTEM],
            this.readerSection.length === 0 ? this.shelfDrawingEdges() : [])
          .onAppear(() => {
            if (this.exploreOffset > 0) this.exploreScroller.scrollTo({ xOffset: 0, yOffset: this.exploreOffset });
          })
          .onScrollIndex((_first: number, last: number) => {
            this.exploreLastVisible = last;
            this.loadExploreNearEnd();
          })
          .onDidScroll((y: number, state: ScrollState) => {
            const offset = Math.max(0, this.exploreScroller.currentOffset().yOffset);
            if (offset > this.exploreOffset) this.loadExploreNearEnd(this.exploreScroller.isAtEnd());
            this.exploreOffset = offset;
            this.trackScrollingFrost('explore', y, state);
          })
          .onReachEnd(() => { this.loadExploreNearEnd(true); })
      } else if (this.sourceMessageIsError || this.mainFrameError) {
        Text(this.sourceMessageIsError ? this.sourceMessage : this.mainFrameError)
          .width('100%').fontSize(14).fontColor(this.activeAppColors().secondary)
      } else if (this.readerSection.length === 0) {
        this.buildRootHeader('探索分类')
      }
    }.width('100%').height('100%')
      .padding({ left: contentInset(this.availableWidth), right: contentInset(this.availableWidth),
        top: this.readerSection.length > 0 || !(this.exploreSelectionRead || this.exploreShowingSavedPage) ?
          this.mainPageTopPadding() : 0 })
  }

  private sourcePageTitleSize(): number {
    return this.isCompactLandscape() ? 22 : 25;
  }

  @Builder
  private buildSourcePageHeader(title: string, manager: boolean = false) {
    Row({ space: SOURCE_PAGE_SPACING }) {
      this.buildHeaderBackButton(this.appIconColor(), this.activeAppColors().panel,
        () => this.goBack(), this.appIconBlur())
      Text(title).layoutWeight(1)
        .fontSize(this.sourcePageTitleSize()).fontWeight(FontWeight.Medium)
        .constraintSize({ minHeight: 46 }).maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
        .fontColor(this.appTitleColor())
      if (manager && this.sourceManaging) {
        Button('退出', { buttonStyle: ButtonStyleMode.NORMAL })
          .attributeModifier(this.actionGlass()).constraintSize({ minHeight: 36 }).fontSize(13)
          .enabled(this.canUseSourceBatchActions())
          .onClick(() => this.finishSourceSelection())
      } else if (manager) {
        Button({ type: ButtonType.Circle, buttonStyle: ButtonStyleMode.NORMAL }) {
          AppSymbol({ icon: $r('sys.symbol.plus'), glyphSize: 20, color: this.appIconColor() })
        }.width(36).height(36).padding(0)
          .responseRegion({ x: -4, y: -4, width: 44, height: 44 })
          .attributeModifier(new AppIconGlass(this.appIconBlur(), this.activeAppColors().panel, this.useDarkAppearance(), this.appNavBlur()))
          .accessibilityText('导入书源')
          .enabled(this.sourceReady && !this.sourceImporting && !this.sourceSaving && !this.searching && !this.exploring)
          .bindMenu([
            { value: '导入本地书源', action: () => { void this.importBookSources(); } },
            { value: '从链接导入书源', action: () => {
              this.sourceMessage = '';
              this.sourceLinkOpen = true;
              this.sourcesScroller.scrollEdge(Edge.Top);
            } }
          ], appMenuOptions(this.appNavBlur(), this.activeAppColors().background, this.reduceAppMotion()))
      }
    }.width('100%').constraintSize({ minHeight: 46 })
  }

  @Builder
  private buildSearchImportButton() {
    Button('导入书源', { buttonStyle: ButtonStyleMode.NORMAL }).fontSize(14)
      .attributeModifier(this.appControlGlass<ButtonAttribute>(this.activeAppColors().accent))
      .fontColor(this.shelfFilterForeground(true)).padding({ left: 8, right: 8 })
      .constraintSize({ minHeight: 44 }).enabled(!this.searching)
      .onClick(() => this.openSourceManager('search'))
  }

  private sourcePickerGridHeight(search: boolean): number {
    const count = Math.min(search ? this.searchPickerGridRowCount : this.explorePickerGridRowCount,
      SOURCE_PICKER_MAX_ROWS);
    return count * SOURCE_CHIP_HEIGHT + (count - 1) * contentGutter(this.availableWidth);
  }

  @Builder
  private buildSourceChip(source: BookSource, search: boolean, width: Length, reserveLogin: boolean, topBar: boolean = false) {
    Button(source.bookSourceName, { buttonStyle: ButtonStyleMode.NORMAL })
      .width(width).height(SOURCE_CHIP_HEIGHT).fontSize(topBar ? 14 : 13).fontFamily(SOURCE_TEXT_FONT_FAMILY)
      .padding({ left: topBar ? 12 : 6, right: reserveLogin ? SOURCE_CHIP_HEIGHT : topBar ? 12 : 6 })
      .labelStyle({ maxLines: 1, overflow: TextOverflow.Ellipsis })
      .attributeModifier(this.appControlGlass<ButtonAttribute>(
        this.shelfFilterSurface(this.collapsedSourceSelected(source, search)), SOURCE_CHIP_RADIUS, true))
      .fontColor(this.shelfFilterForeground(this.collapsedSourceSelected(source, search)))
      .accessibilityText(source.bookSourceName).accessibilitySelected(this.collapsedSourceSelected(source, search))
      .enabled(search ? !this.searching : !this.exploring && !this.exploreActionRunning)
      .onClick(() => {
        if (search) this.toggleSearchSource(source);
        else this.selectExploreSource(source);
      })
      .gesture(LongPressGesture({ repeat: false, duration: 450 }).onAction(() => {
        if (!search) this.openExploreSourceSearch(source);
      }))
  }

  @Builder
  private buildSourcePickerGrid(search: boolean) {
    if ((search ? this.searchPickerGridRowCount : this.explorePickerGridRowCount) === 0) {
      Text('没有符合条件的书源').fontFamily(SOURCE_TEXT_FONT_FAMILY).fontSize(13).fontColor(this.activeAppColors().secondary)
    } else {
      List({ scroller: search ? this.searchPickerScroller : this.explorePickerScroller,
        space: contentGutter(this.availableWidth) }) {
        LazyForEach(search ? this.searchPickerGridRows : this.explorePickerGridRows, (row: BookSource[]) => {
          ListItem() {
            GridRow({ columns: search ? SEARCH_PICKER_COLUMNS : SOURCE_PICKER_COLUMNS,
              gutter: contentGutter(this.availableWidth) }) {
              ForEach(row, (source: BookSource) => {
                GridCol() {
                  Stack({ alignContent: Alignment.End }) {
                    this.buildSourceChip(source, search, '100%', search && !!source.loginUrl?.trim())
                    if (search && source.loginUrl?.trim()) {
                      Button({ type: ButtonType.Circle, buttonStyle: ButtonStyleMode.TEXTUAL }) {
                        AppSymbol({ icon: appActionSymbol('login'), glyphSize: 16,
                          color: this.shelfFilterForeground(this.collapsedSourceSelected(source, search)) })
                      }.width(SOURCE_CHIP_HEIGHT).height(SOURCE_CHIP_HEIGHT).padding(0).backgroundColor(Color.Transparent)
                        .enabled(!this.searching).accessibilityText(`登录与源变量：${source.bookSourceName}`)
                        .onClick(() => this.openSourceLogin(source, 'search'))
                    }
                  }.width('100%')
                }
              }, (source: BookSource) => source.bookSourceUrl)
            }.width('100%')
          }.width('100%')
        }, (row: BookSource[]): string => JSON.stringify(row.map((source: BookSource): string =>
          `${source.bookSourceUrl}|${source.bookSourceName}|${!!source.loginUrl?.trim()}`)))
      }.width('100%').height(this.sourcePickerGridHeight(search)).cachedCount(1)
        .attributeModifier(new AppScrollBar<ListAttribute>(this.useDarkAppearance())).padding({ right: APP_SCROLL_BAR_GUTTER })
        .edgeEffect(EdgeEffect.None)
        .onDidScroll((delta: number, state: ScrollState) => {
          this.trackAdaptiveScroll(search ? 'search' : 'explore', 'source-grid', delta, state);
        })
        .onScrollIndex((_first: number, last: number) => {
          if (!search) this.loadNextExploreSourceBatch(last);
        })
        .onReachEnd(() => {
          if (!search) this.loadNextExploreSourceBatch(this.explorePickerGridRows.totalCount() - 1);
        })
        .nestedScroll({ scrollForward: NestedScrollMode.SELF_FIRST, scrollBackward: NestedScrollMode.SELF_FIRST })
    }
  }

  @Builder
  private buildSourcePickerControls(search: boolean) {
    TextInput({ text: search ? this.searchSourceFilter : this.exploreSourceFilter, placeholder: '搜索书源' })
      .width('100%').height(46).fontSize(14).maxLength(120).fontFamily(SOURCE_TEXT_FONT_FAMILY)
      .placeholderFont({ family: SOURCE_TEXT_FONT_FAMILY })
      .fontColor(this.shelfFilterForeground(false)).placeholderColor(this.shelfFilterForeground(false))
      .attributeModifier(this.appNavigationGlass<TextInputAttribute>(this.activeAppColors().panel)).borderRadius(24).clip(true)
      .accessibilityText('搜索书源')
      .cancelButton({ style: CancelButtonStyle.INPUT })
      .onChange((value: string) => {
        // 全库是上千条记录，逐键重建筛选行会在打字时掉帧；输入停下来再算。
        if (search) {
          this.searchSourceFilter = value;
        } else {
          this.exploreSourceFilter = value;
        }
        this.scheduleSourcePickerRefresh(search);
      })
    if (!search) {
      Row({ space: 8 }) {
        Button('收藏书源', { buttonStyle: ButtonStyleMode.NORMAL }).fontFamily(SOURCE_TEXT_FONT_FAMILY).layoutWeight(1).constraintSize({ minHeight: 44 })
          .attributeModifier(this.actionGlass(sourcePickerIsQuick(this.explorePicker))).accessibilitySelected(sourcePickerIsQuick(this.explorePicker))
          .onClick(() => this.changeSourcePicker(false, normalizeSourcePicker()))
        Button('全部书源', { buttonStyle: ButtonStyleMode.NORMAL }).fontFamily(SOURCE_TEXT_FONT_FAMILY).layoutWeight(1).constraintSize({ minHeight: 44 })
          .attributeModifier(this.actionGlass(this.explorePickerShowsAll()))
          .accessibilitySelected(this.explorePickerShowsAll())
          .onClick(() => this.changeSourcePicker(false, { category: ALL_SOURCE_TYPES, group: null, all: true }))
      }.width('100%')
    }
    Row({ space: search ? 4 : 8 }) {
      if (search) {
        Select([{ value: '收藏书源' }, { value: '全部书源' }])
          .font({ family: SOURCE_TEXT_FONT_FAMILY, size: 12 }).optionFont({ family: SOURCE_TEXT_FONT_FAMILY })
          .layoutWeight(1).space(4).attributeModifier(this.optionGlass()).selected(this.searchPicker.all ? 1 : 0)
          .value(this.searchPicker.all ? '全部书源' : '收藏书源').accessibilityText('书源范围')
          .onSelect((index: number) => {
            const current = this.searchPicker;
            this.changeSourcePicker(true, { category: current.category, group: current.group, all: index === 1 });
          })
      }
      Select(BOOK_SOURCE_CATEGORIES.map((label: string): SelectOption => ({ value: label })))
        .font({ family: SOURCE_TEXT_FONT_FAMILY, size: search ? 12 : undefined }).optionFont({ family: SOURCE_TEXT_FONT_FAMILY })
        .layoutWeight(1).attributeModifier(this.optionGlass()).selected(this.sourcePickerFilter(search).category)
        .space(search ? 4 : 8)
        .value(search && this.sourcePickerFilter(search).category === ALL_SOURCE_TYPES ? '全部类型' :
          (search ? '' : '类型 · ') + BOOK_SOURCE_CATEGORIES[this.sourcePickerFilter(search).category])
        .accessibilityText('书源类型')
        .onSelect((category: number) => {
          const current = this.sourcePickerFilter(search);
          this.changeSourcePicker(search, { category: category, group: current.group, all: current.all });
        })
      Select(this.pickerGroupOptions)
        .font({ family: SOURCE_TEXT_FONT_FAMILY, size: search ? 12 : undefined }).optionFont({ family: SOURCE_TEXT_FONT_FAMILY })
        .layoutWeight(1).space(search ? 4 : 8).attributeModifier(this.optionGlass())
        .selected(this.sourcePickerGroupIndex(search))
        .value(this.sourcePickerGroupValue(search))
        .accessibilityText('书源分组')
        .onSelect((index: number) => {
          const current = this.sourcePickerFilter(search);
          this.changeSourcePicker(search, { category: current.category,
            group: index === 0 ? null : index === 1 ? '' : this.sourceGroups[index - 2], all: current.all });
        })
    }.width('100%').enabled(!search || !this.searching)
  }

  @Builder
  private buildSearchSourceChooser() {
    Column({ space: 12 }) {
      if (this.searchLockedSource) {
        Text(`仅搜索 · ${this.findImportedSource(this.searchLockedSource)?.bookSourceName ?? '书源已不可用'}`)
          .width('100%').fontSize(14).fontFamily(SOURCE_TEXT_FONT_FAMILY).padding(12).fontColor(this.activeAppColors().text)
      } else {
        this.buildSourcePickerTray(true, this.isSearchSourcePickerExpanded(), () => {
          this.searchSourcesExpanded = !this.isSearchSourcePickerExpanded();
        })
        if (this.isSearchSourcePickerExpanded()) {
          Column({ space: 12 }) {
            this.buildSourcePickerControls(true)
            if (!this.searchGlobalMode) {
              Button('使用筛选范围', { buttonStyle: ButtonStyleMode.NORMAL }).fontFamily(SOURCE_TEXT_FONT_FAMILY).fontSize(14)
                .constraintSize({ minHeight: 44 }).attributeModifier(this.actionGlass())
                .enabled(!this.searching).onClick(() => this.useGlobalSearch())
            }
            this.buildSourcePickerGrid(true)
          }.width('100%').alignItems(HorizontalAlign.Start).padding({ top: 16, bottom: 16, left: 10, right: 10 })
            .borderRadius(APP_CARD_RADIUS).backgroundColor(this.contentGroupTint())
            .transition(this.sourceDisclosureTransition())
        }
      }
    }.width('100%')
  }

  @Builder
  private buildSearchPage() {
    Column({ space: SOURCE_PAGE_SPACING }) {
      this.buildSourcePageHeader('在线搜书')
      Row({ space: 8 }) {
        TextInput({ text: this.keyword, placeholder: '书名或关键词', controller: this.bookQueryInput })
          .layoutWeight(1).height(46).fontSize(16).enterKeyType(EnterKeyType.Search).maxLength(120)
          .fontColor(this.shelfFilterForeground(false)).placeholderColor(this.shelfFilterForeground(false))
          .attributeModifier(this.appNavigationGlass<TextInputAttribute>(this.activeAppColors().panel)).borderRadius(24).clip(true)
          .cancelButton({ style: CancelButtonStyle.INPUT }).accessibilityText('书名或关键词')
          .onFocus(() => this.collapseOnlineSearchSources())
          .onClick(() => this.collapseOnlineSearchSources())
          .onChange((value: string) => this.changeOnlineBookQuery(value))
          .onSubmit(() => this.submitOnlineBookQuery())
        Button('搜索')
          .attributeModifier(new AppQueryButtonGlass(this.appNavBlur(), this.activeAppColors().accent,
            this.reduceAppMotion(), !this.useDarkAppearance()))
          .enabled(this.keyword.trim().length > 0 && (!this.searching || this.searchSuperseded) &&
            this.sourceReady && this.jsReady && !this.sourceSaving && !this.sourceImporting && !this.backupBusy &&
            this.getScopedSearchSources().length > 0)
          .onClick(() => this.submitOnlineBookQuery())
      }.width('100%')
      // 结果可能有上千条：用虚拟列表只保留可见项，避免一次性挂载全部节点造成掉帧与常驻内存。
      List({ space: SOURCE_PAGE_SPACING, scroller: this.searchScroller }) {
        ListItem() {
          if (this.sourceReady) this.buildSearchSourceChooser()
          else if (this.sourceMessageIsError) {
            Text(this.sourceMessage).width('100%').fontSize(14).fontColor(this.activeAppColors().secondary)
          } else {
            LoadingProgress().width(28).height(28).accessibilityText('正在读取搜索书源')
          }
        }
        if (this.searching && !this.searchSuperseded) {
          ListItem() {
            Row({ space: 8 }) {
              Text(this.searchStopRequested || !this.searchCurrentSourceName ? this.status :
                `正在搜索 ${this.searchCurrentSourceName}`)
                .layoutWeight(1).fontSize(13).lineHeight(19).fontColor(this.activeAppColors().secondary)
              Button('停止').fontSize(14).constraintSize({ minHeight: 44 })
                 .attributeModifier(this.actionGlass(false, true))
                .enabled(!this.searchStopRequested).onClick(() => this.stopSearch())
            }.width('100%')
          }
        } else if (this.status.length > 0 && (this.getSearchSources().length > 0 || this.statusIsError)) {
          ListItem() {
            Text(this.status).width('100%').fontSize(13).lineHeight(19)
              .fontColor(this.statusIsError ? '#FFC23B30' : this.activeAppColors().secondary)
          }
        }
        if (!this.searching && this.statusIsError && this.getSearchLoginSource() !== null) {
          ListItem() {
            Button('登录与源变量').attributeModifier(this.buttonGlass()).constraintSize({ minHeight: 44 })
              .onClick(() => {
                const source = this.getSearchLoginSource();
                if (source !== null) this.openSourceLogin(source, 'search');
              })
          }
        }
        LazyForEach(this.searchBookRows, (book: SearchBook) => {
          ListItem() { this.buildSearchResultCard(book) }.width('100%')
        }, (book: SearchBook): string => searchResultIdentity(book))
        if (this.searchingMore) {
          ListItem() {
            LoadingProgress().width(24).height(24).accessibilityText('正在加载更多书籍')
          }
        } else if (!this.searching && this.searchHasMore) {
          ListItem() {
            Button('加载更多书籍', { buttonStyle: ButtonStyleMode.NORMAL })
              .width('100%').height(44).attributeModifier(this.actionGlass())
              .onClick(() => { void this.loadMoreSearchResults(); })
          }
        }
        this.buildBookListEnd(this.mainPageScrollTail())
      }.width('100%').layoutWeight(1).alignListItem(ListItemAlign.Start)
        .attributeModifier(new AppScrollBar<ListAttribute>(this.useDarkAppearance())).padding({ right: APP_SCROLL_BAR_GUTTER })
        .onAreaChange((_: Area, area: Area) => { this.searchViewportHeight = Number(area.height); })
        .onScrollIndex((_first: number, last: number) => {
          this.searchLastVisible = last;
          if (this.searchForwardScroll) this.loadSearchNearEnd();
        })
        .onScrollStop(() => { this.searchForwardScroll = false; })
        .onAppear(() => {
          if (this.searchOffset > 0) this.searchScroller.scrollTo({ xOffset: 0, yOffset: this.searchOffset });
        })
        .onDidScroll((y: number, state: ScrollState) => {
          this.searchOffset = Math.max(0, this.searchScroller.currentOffset().yOffset);
          this.trackScrollingFrost('search', y, state);
          if (y > 0 && this.searchForwardScroll) this.loadSearchNearEnd(this.searchScroller.isAtEnd());
        })
        .onReachEnd(() => {
          if (this.searchForwardScroll) this.loadSearchNearEnd(true);
        })
        .onWillScroll((y: number, _state: ScrollState, source: ScrollSource) => {
          if (this.isForwardListInput(source)) {
            this.searchForwardScroll = y > 0;
            if (this.searchForwardScroll) this.loadSearchNearEnd(this.searchScroller.isAtEnd());
          }
        })
    }.width('100%').height('100%')
      .padding({ left: contentInset(this.availableWidth), right: contentInset(this.availableWidth),
        top: this.mainPageTopPadding() })
  }

  /** 搜索结果卡片：虚拟列表每项复用同一渲染入口。 */
  @Builder
  private buildSearchResultCard(book: SearchBook) {
    Column({ space: 5 }) {
      Row() {
        Text(book.name).layoutWeight(1).fontSize(17).fontWeight(FontWeight.Medium)
          .fontColor(this.activeAppColors().text)
        AppSymbol({ icon: $r('sys.symbol.chevron_right'), glyphSize: 16, color: this.activeAppColors().icon ?? this.activeAppColors().secondary })
      }.width('100%')
      Text(`${book.author || '未知作者'} · ${book.originName || book.origin}`)
        .width('100%').fontSize(14).fontColor(this.activeAppColors().secondary)
        .maxLines(2).textOverflow({ overflow: TextOverflow.Ellipsis })
      this.buildResultBookMetadata(book)
      Divider().color(this.surfaceSeparator()).margin({ top: 9 })
    }.width('100%').alignItems(HorizontalAlign.Start).padding({ left: 12, right: 12, top: 9, bottom: 3 })
      .accessibilityRole(AccessibilityRoleType.BUTTON).onClick(() => this.openBook(book))
  }

  private resultBookMetadata(book: SearchBook): string {
    const rating = sourceBookRating(book.rating, book.kind);
    const tags = sourceBookTags(book.kind, 3);
    tags.unshift(rating ? `评分 ${rating}` : '暂无评分');
    return tags.join(' · ');
  }

  @Builder
  private buildResultBookMetadata(book: SearchBook) {
    Text(this.resultBookMetadata(book)).width('100%').fontSize(12)
      .maxLines(2).textOverflow({ overflow: TextOverflow.Ellipsis }).fontColor(this.activeAppColors().secondary)
  }

  @Builder
  private buildSourceSwitchPage() {
    Column({ space: 12 }) {
      this.buildBackHeader('更换书源')
      Scroll() {
        Column({ space: 12 }) {
          Text(this.detailBook?.name ?? '').width('100%').fontSize(20).fontWeight(FontWeight.Medium)
          Text(`原来源 ${this.detailBook?.originName ?? ''}  ·  ${this.detailBook?.durChapterTitle || '未记录章节'}`)
            .width('100%').fontSize(14).fontColor(this.activeAppColors().secondary)
          if (this.availableSwitchSources().length > 0) {
            Row({ space: 8 }) {
              Select(this.availableSwitchSources().map((source: BookSource): SelectOption => ({ value: source.bookSourceName })))
                .attributeModifier(this.optionGlass())
                .selected(this.switchSourceIndex).layoutWeight(1).enabled(!this.switchBusy)
                .onSelect((index: number): void => {
                  this.resetSourceSwitch();
                  this.switchSourceIndex = index;
                })
              Button('搜索同一本书', { buttonStyle: ButtonStyleMode.NORMAL }).attributeModifier(this.actionGlass()).enabled(!this.switchBusy).onClick(() => this.searchSwitchSource())
            }.width('100%')
          } else {
            Text('没有其他已启用、支持文字正文的书源')
          }
          if (this.switchBusy) LoadingProgress().width(24).height(24)
          if (this.switchMessage) Text(this.switchMessage).width('100%').fontSize(14)
          ForEach(this.switchResults, (result: SearchBook) => {
            Button(`${result.name} · ${result.author || '作者未提供'}`, { buttonStyle: ButtonStyleMode.NORMAL })
              .attributeModifier(this.actionGlass())
              .enabled(!this.switchBusy).width('100%').onClick(() => this.loadSwitchChapters(result))
          }, (result: SearchBook): string => result.bookUrl)
          if (this.switchBook !== null) {
            Text(`新来源 ${this.switchBook.originName}`).fontWeight(FontWeight.Medium).width('100%')
            TextInput({ text: this.switchChapterFilter, placeholder: '按章名或目录序号查找' }).enabled(!this.switchBusy)
              .onChange((value: string): void => { this.switchChapterFilter = value; this.switchChapterLimit = 20; })
            Text(`已选 ${this.switchChapter?.title ?? '请选择章节'}`).width('100%')
            Button('预览本章', { buttonStyle: ButtonStyleMode.NORMAL }).attributeModifier(this.actionGlass()).enabled(this.switchChapter !== null && !this.switchBusy).onClick(() => this.previewSwitchChapter())
            if (this.switchPreview !== null) {
              Text(this.switchPreview.text.slice(0, 300)).width('100%').fontSize(14).lineHeight(22)
              Text('确认后从所选章节开头继续。旧书签和缓存保留在原书源下。').width('100%').fontSize(13)
                .fontColor(this.activeAppColors().secondary)
              Button('确认换源并阅读', { buttonStyle: ButtonStyleMode.NORMAL }).attributeModifier(this.actionGlass()).enabled(!this.switchBusy).onClick(() => this.confirmSourceSwitch())
            }
            ForEach(this.visibleSwitchChapters().slice(0, this.switchChapterLimit), (chapter: BookChapter) => {
              Button(`${chapter.index + 1}  ${chapter.title}`, { buttonStyle: ButtonStyleMode.TEXTUAL })
                .attributeModifier(this.actionGlass())
                .enabled(!this.switchBusy).width('100%').onClick((): void => {
                  this.switchChapter = chapter;
                  this.switchPreview = null;
                  this.switchMessage = '';
                })
            }, (chapter: BookChapter): string => String(chapter.index))
            if (this.visibleSwitchChapters().length > this.switchChapterLimit) {
              Button('显示更多章节', { buttonStyle: ButtonStyleMode.NORMAL }).attributeModifier(this.actionGlass()).enabled(!this.switchBusy).onClick(() => { this.switchChapterLimit += 20; })
            }
          }
        }.width('100%').alignItems(HorizontalAlign.Start)
      }.layoutWeight(1).width('100%').align(Alignment.Top)
        .attributeModifier(new AppScrollBar<ScrollAttribute>(this.useDarkAppearance())).padding({ right: APP_SCROLL_BAR_GUTTER })
    }.width('100%').height('100%').padding({ left: contentInset(this.availableWidth), right: contentInset(this.availableWidth),
        top: this.mainPageTopPadding(), bottom: 18 + this.pageGestureInset() })
  }

  private openReaderBookDetail(): void {
    if (this.currentPage !== 'reader' || this.detailBook === null || this.readerDetailOpen) return;
    this.bookTagsEditing = false;
    this.bookCatalogRefreshError = '';
    this.readerDetailOpen = true;
  }

  private closeReaderBookDetail(): void {
    this.readerDetailOpen = false;
    this.bookTagsEditing = false;
    this.backDragRoute = '';
    this.backDragX = 0;
  }

  private showDetailToc(): void {
    if (this.readerDetailOpen) {
      this.closeReaderBookDetail();
      if (this.readerImmersivePanel !== 'toc') this.openReaderImmersivePanel('toc');
      return;
    }
    void this.openBookToc();
  }

  private async saveDetailBookTags(book: Book): Promise<void> {
    const current = this.detailBook;
    if (current === null || !isSameBook(current, book) || this.shelfSaving) return;
    const tags = bookTags(this.bookTagsDraft).join('，');
    const saved = this.findShelfBook(current);
    if (saved !== null) {
      const updated = copyBook(saved);
      updated.customTag = tags;
      if (!await this.saveShelfBooks(this.shelfBooks.map((entry: Book): Book =>
        isSameBook(entry, saved) ? updated : entry), '书籍标记已保存')) return;
    }
    if (this.detailBook !== null && isSameBook(this.detailBook, book)) {
      const updated = copyBook(this.detailBook);
      updated.customTag = tags;
      this.detailBook = updated;
      this.bookTagsEditing = false;
    }
  }

  @Builder
  private buildDetailPage() {
    Stack({ alignContent: Alignment.Top }) {
      if (this.detailBackdrop !== null) {
        Image(this.detailBackdrop).width('100%').height('100%').objectFit(ImageFit.Cover)
          .interpolation(ImageInterpolation.High).hitTestBehavior(HitTestMode.None).accessibilityLevel('no')
        Column().width('100%').height('100%').hitTestBehavior(HitTestMode.None)
          .linearGradient({ direction: GradientDirection.Bottom, colors: [
            [this.useDarkAppearance() ? '#B3000000' : '#A8FFFFFF', 0],
            [this.useDarkAppearance() ? '#B3000000' : '#A8FFFFFF', 0.28],
            [this.activeAppColors().background, 1]
          ] })
      }
      this.buildDetailPageBody()
    }.width('100%').height('100%').clip(true).backgroundColor(this.activeAppColors().background)
  }

  @Builder
  private buildDetailPageBody() {
    Column({ space: 14 }) {
      Row({ space: 8 }) {
        this.buildHeaderBackButton(this.appIconColor(), this.activeAppColors().panel, () => this.goBack(), this.appIconBlur())
        Text('书籍详情').layoutWeight(1).fontSize('22fp').fontWeight(FontWeight.Medium).fontColor(this.appTitleColor())
        Button({ type: ButtonType.Circle, buttonStyle: ButtonStyleMode.NORMAL }) {
          if (this.bookCatalogRefreshing) {
            LoadingProgress().width(20).height(20).color(this.appIconColor())
          } else {
            AppSymbol({ icon: $r('sys.symbol.arrow_clockwise'), glyphSize: 20, color: this.appIconColor() })
          }
        }.width(36).height(36).padding(0).responseRegion({ x: -4, y: -4, width: 44, height: 44 })
          .attributeModifier(new AppIconGlass(this.appIconBlur(), this.activeAppColors().panel, this.useDarkAppearance(), this.appNavBlur()))
          .accessibilityText('刷新书籍信息和目录').enabled(this.canRefreshBookCatalog())
          .onClick(() => { void this.refreshVisibleBookCatalog(true); })
      }.width('100%').constraintSize({ minHeight: 48 })
      if (this.bookCatalogRefreshError) {
        Text(this.bookCatalogRefreshError).width('100%').fontSize(13).fontColor('#FFC23B30')
      }
      if (this.detailLoading) {
        Row({ space: 10 }) {
          LoadingProgress().width(24).height(24)
          Text('正在获取当前书籍详情…')
            .fontSize(14)
            .fontColor(this.activeAppColors().secondary)
        }
        .width('100%')
      }
      if (this.detailError.length > 0) {
        Text(this.detailError)
          .width('100%')
          .fontSize(13)
          .lineHeight(19)
          .fontColor('#FFC23B30')
          .padding(12)
          .borderRadius(10)
          .backgroundColor(this.contentGroupTint())
      }
      if (this.detailBook !== null) {
        Scroll() {
          this.buildDetailContent({ book: this.detailBook })
        }
        .width('100%')
        .layoutWeight(1)
        .align(Alignment.Top)
        .attributeModifier(new AppScrollBar<ScrollAttribute>(this.useDarkAppearance())).padding({ right: APP_SCROLL_BAR_GUTTER })
        if (this.isBookOnShelf(this.detailBook)) {
          Button({ buttonStyle: ButtonStyleMode.NORMAL }) {
            Row({ space: 6 }) {
              AppSymbol({ icon: $r('sys.symbol.star'), glyphSize: 16, color: this.appIconColor() })
              Text('快点看书啦').fontSize(16).fontWeight(FontWeight.Medium).fontColor(this.activeAppColors().text)
            }
          }.attributeModifier(this.actionGlass()).accessibilityText('快点看书啦')
            .constraintSize({ minHeight: 48 })
            .padding({ left: 28, right: 28 })
            .enabled(this.canReadFromDetail(this.detailBook))
            .onClick(() => this.continueReadingFromDetail())
        }
      }
    }
    .width('100%')
    .height('100%')
    .padding({ left: contentInset(this.availableWidth), right: contentInset(this.availableWidth),
      top: this.mainPageTopPadding(), bottom: 20 + this.pageGestureInset() })
  }

  @Builder
  private buildDetailBookMetadata(book: Book) {
    Column({ space: 8 }) {
      Text(`书源评分 ${sourceBookRating(book.rating, book.kind) || '暂无'}`)
        .width('100%').fontSize(14).fontColor(this.activeAppColors().text)
      if (sourceBookTags(book.kind).length > 0) {
        Text(`来源标签 · ${sourceBookTags(book.kind).join(' · ')}`)
          .width('100%').fontSize(13).fontColor(this.activeAppColors().secondary)
      }
      if (bookTags(book.customTag).length > 0) {
        Text(`我的标记 · ${bookTags(book.customTag).join(' · ')}`)
          .width('100%').fontSize(13).fontColor(this.appAccentForeground())
      }
      if (this.bookTagsEditing) {
        TextInput({ text: this.bookTagsDraft, placeholder: '用逗号分隔多个标记' }).maxLength(240)
          .onChange((value: string): void => { this.bookTagsDraft = value; })
        if (!this.isBookOnShelf(book)) {
          Text('加入书架后保留标记').width('100%').fontSize(12).fontColor(this.activeAppColors().secondary)
        }
        Row({ space: 8 }) {
          Button('取消', { buttonStyle: ButtonStyleMode.NORMAL }).layoutWeight(1).constraintSize({ minHeight: 44 })
            .attributeModifier(this.actionGlass()).onClick(() => { this.bookTagsEditing = false; })
          Button('保存标记', { buttonStyle: ButtonStyleMode.NORMAL }).layoutWeight(1).constraintSize({ minHeight: 44 })
            .attributeModifier(this.actionGlass(true)).enabled(!this.shelfSaving)
            .onClick(() => { void this.saveDetailBookTags(book); })
        }.width('100%')
      } else {
        Button('编辑标记', { buttonStyle: ButtonStyleMode.NORMAL }).attributeModifier(this.actionGlass())
          .constraintSize({ minHeight: 44 }).onClick(() => {
            this.bookTagsDraft = book.customTag ?? '';
            this.bookTagsEditing = true;
          })
      }
    }.width('100%').alignItems(HorizontalAlign.Start).padding(16).borderRadius(APP_CARD_RADIUS)
      .backgroundColor(this.contentGroupTint())
  }

  @Builder
  private buildDetailContent(params: BookDetailParams) {
    Column({ space: 16 }) {
      Row({ space: 16 }) {
        BookArtwork({ book: params.book, source: this.findSourceByOrigin(params.book.origin), persistCover: true,
          artworkWidth: 112, artworkHeight: 160,
          paper: this.activeAppColors().background, ink: this.activeAppColors().secondary,
          localArtwork: (entry: Book) => this.localBookArtwork(entry),
          onBackdrop: (next: image.PixelMap | null, previous: image.PixelMap | null): void => {
            if (next !== null || this.detailBackdrop === previous) this.detailBackdrop = next;
          } })

        Column({ space: 10 }) {
          Text(params.book.name)
            .width('100%')
            .fontSize(23)
            .fontWeight(FontWeight.Bold)
            .fontColor(this.activeAppColors().text)
          Text(params.book.author)
            .width('100%')
            .fontSize(15)
            .fontColor(this.activeAppColors().secondary)
          Text(`来源：${params.book.originName}`)
            .width('100%')
            .fontSize(12)
            .fontColor(this.activeAppColors().secondary)
        }
        .layoutWeight(1)
        .alignItems(HorizontalAlign.Start)
      }
      .width('100%')
      .alignItems(VerticalAlign.Top)

      Row({ space: 10 }) {
        Button(params.book.durChapterTime > 0 ? '继续阅读' : '开始阅读', { buttonStyle: ButtonStyleMode.NORMAL })
          .attributeModifier(this.actionGlass(true))
          .layoutWeight(1).constraintSize({ minHeight: 48 }).fontSize(16).fontWeight(FontWeight.Medium)
          .enabled(this.canReadFromDetail(params.book))
          .onClick(() => this.continueReadingFromDetail())
        if (!this.isBookOnShelf(params.book)) {
          Button('加入书架', { buttonStyle: ButtonStyleMode.NORMAL })
            .attributeModifier(this.actionGlass())
            .layoutWeight(1).constraintSize({ minHeight: 48 }).fontSize(16)
            .enabled(this.shelfReady && !this.shelfSaving && !this.downloading)
            .onClick(() => this.toggleBookInShelf())
        }
      }.width('100%')
      if (this.isBookOnShelf(params.book)) {
        Row({ space: 10 }) {
          Button('移出书架', { buttonStyle: ButtonStyleMode.NORMAL })
            .attributeModifier(this.actionGlass(false, true))
            .layoutWeight(1).constraintSize({ minHeight: 44 })
            .enabled(this.shelfReady && !this.shelfSaving && !this.downloading)
            .onClick(() => this.toggleBookInShelf())
          if (!this.isLocalBook(params.book) && !declaredChapterMedia(params.book.type)) {
            Button('更换书源', { buttonStyle: ButtonStyleMode.NORMAL })
              .attributeModifier(this.actionGlass())
              .layoutWeight(1).constraintSize({ minHeight: 44 })
              .enabled(this.shelfReady && !this.shelfSaving && !this.downloading && this.jsReady &&
                (!this.readerDetailOpen || this.canSwitchReaderSource()))
              .onClick(() => {
                if (this.readerDetailOpen) this.closeReaderBookDetail();
                this.openSourceSwitch();
              })
          }
        }.width('100%')
      }

      if (this.shelfMessage.length > 0) {
        Text(this.shelfMessage)
          .width('100%')
          .fontSize(13)
          .lineHeight(19)
          .fontColor(this.shelfMessageIsError ? '#FFC23B30' : this.appAccentForeground())
      }

      this.buildDetailBookMetadata(params.book)

      Column({ space: 8 }) {
        Text('简介')
          .width('100%')
          .fontSize(18)
          .fontWeight(FontWeight.Medium)
          .fontColor(this.activeAppColors().text)
        Text((params.book.intro || '').length > 0 ? params.book.intro : '该条目暂未提供简介')
          .width('100%')
          .fontSize(14)
          .lineHeight(23)
          .fontColor(this.activeAppColors().text)
      }
      .width('100%')
      .padding(16)
      .borderRadius(APP_CARD_RADIUS)
      .backgroundColor(this.contentGroupTint())

      if (params.book.downloadUrls?.length) {
        Column({ space: 8 }) {
          Text('整书下载').width('100%').fontSize(18).fontWeight(FontWeight.Medium)
            .fontColor(this.activeAppColors().text)
          ForEach(params.book.downloadUrls ?? [], (address: string, index: number) => {
            if (isSourceTxtDownload(address)) {
              Button(this.localImporting ? '正在下载 TXT…' : `下载 TXT · ${index + 1}`, { buttonStyle: ButtonStyleMode.NORMAL })
                .attributeModifier(this.actionGlass())
                .width('100%').constraintSize({ minHeight: 44 })
                .enabled(this.shelfReady && this.jsReady && !this.localImporting && !this.epubImporting && !this.shelfSaving)
                .onClick(() => this.importSourceBookFile(params.book, address, false))
            } else if (isSourceEpubDownload(address)) {
              Button(this.localImporting ? '正在下载 EPUB…' : `下载 EPUB · ${index + 1}`, { buttonStyle: ButtonStyleMode.NORMAL })
                .attributeModifier(this.actionGlass())
                .width('100%').constraintSize({ minHeight: 44 })
                .enabled(this.shelfReady && this.jsReady && !this.localImporting && !this.epubImporting && !this.shelfSaving)
                .onClick(() => this.importSourceBookFile(params.book, address, true))
            } else {
              Text(`下载项 ${index + 1} 暂不支持导入`).width('100%').fontSize(13)
                .fontColor(this.activeAppColors().secondary)
            }
          }, (_address: string, index: number) => String(index))
        }.width('100%').padding(16).borderRadius(APP_CARD_RADIUS).backgroundColor(this.contentGroupTint())
      }

      Column({ space: 10 }) {
        Text('书籍目录')
          .width('100%')
          .fontSize(18)
          .fontWeight(FontWeight.Medium)
          .fontColor(this.activeAppColors().text)
        if (this.canOpenBookToc(params.book)) {
          Text(WebBookStore.isWebBook(params.book) ?
            '已保存的网页目录和正文可离线阅读。' :
            LocalEpubService.isEpubBook(params.book) ?
            '未加密 EPUB 已解压到应用沙盒；按 spine 和导航目录读取 XHTML 正文，支持离线阅读。' :
            this.isLocalBook(params.book) ?
            '支持 UTF-8、GBK 和 GB18030 TXT；目录和正文读取沙盒副本，无需网络或原始文件。' :
            this.findImportedSource(params.book.origin) !== null ?
            '目录和正文由当前导入的书源提供。' :
            '可打开已缓存的目录。联网更新时请重新导入对应书源。')
            .width('100%')
            .fontSize(13)
            .lineHeight(20)
            .fontColor(this.activeAppColors().secondary)
          if (params.book.durChapterTime > 0) {
            Text(`上次读到：${params.book.durChapterTitle || '上次章节'}`)
              .width('100%')
              .fontSize(13)
              .lineHeight(20)
              .fontColor(this.appAccentForeground())
          }
          Button('打开书籍目录', { buttonStyle: ButtonStyleMode.NORMAL })
            .attributeModifier(this.actionGlass())
            .width('100%')
            .constraintSize({ minHeight: 44 })
            .enabled((this.isLocalBook(params.book) || this.jsReady) && !this.detailLoading)
            .onClick(() => {
              this.showDetailToc();
            })
        } else {
          Text('此条目没有匹配到可读取的目录或公开文本。可返回切换其他书源，不会共用其他书籍的目录。')
            .width('100%')
            .fontSize(13)
            .lineHeight(20)
            .fontColor(this.activeAppColors().secondary)
        }
      }
      .width('100%')
      .padding(16)
      .borderRadius(APP_CARD_RADIUS)
      .backgroundColor(this.contentGroupTint())

    }
    .width('100%')
    .padding({ bottom: 12 })
  }

  @Builder
  private buildDetailTocHeader() {
    Row({ space: 8 }) {
      this.buildHeaderBackButton(this.appIconColor(), this.activeAppColors().panel, () => this.goBack(),
        this.readerSection.length === 0 ? this.appIconBlur() : -1)
      Text(`目录 · ${this.isEpubReader() ? this.epubToc.length : this.chapters.length}`)
        .layoutWeight(1).height(44).align(Alignment.Start).fontSize(18).fontWeight(FontWeight.Medium)
        .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis }).fontColor(this.appTitleColor())
      if (this.detailBook !== null && !this.isLocalBook(this.detailBook)) {
        Button({ type: ButtonType.Circle, buttonStyle: ButtonStyleMode.NORMAL }) {
          AppSymbol({ icon: appActionSymbol('download'), glyphSize: 20, color: this.appIconColor() })
        }.width(36).height(36).padding(0).responseRegion({ x: -4, y: -4, width: 44, height: 44 })
          .attributeModifier(new AppIconGlass(this.appIconBlur(), this.activeAppColors().panel,
            this.useDarkAppearance(), this.appNavBlur()))
          .accessibilityText('下载章节').enabled(!this.tocLoading && this.canQueueBookDownloads())
          .bindMenu([
            { value: '全部下载', action: () => { void this.queueTocDownloads(0); } },
            { value: '下载 5 章', action: () => { void this.queueTocDownloads(5); } },
            { value: '下载 10 章', action: () => { void this.queueTocDownloads(10); } },
            { value: '下载 50 章', action: () => { void this.queueTocDownloads(50); } },
            { value: '自定义', action: () => { this.customDownloadCount = ''; this.tocDownloadCustomOpen = true; } }
          ], appMenuOptions(this.appNavBlur(), this.activeAppColors().background, this.reduceAppMotion()))
        RoundBackButton({ icon: appActionSymbol('downloadManager'), description: '下载管理器',
          arrowColor: this.appIconColor(), circleColor: this.activeAppColors().panel, appIconBlur: this.appIconBlur(),
          appIconDark: this.useDarkAppearance(), navigationGlassLevel: this.appNavBlur(), reduceMotion: this.reduceAppMotion(),
          available: !this.tocLoading,
          action: (): void => this.openBookDownloads(true) })
        RoundBackButton({ icon: appActionSymbol('refresh'), description: '刷新目录',
          arrowColor: this.appIconColor(), circleColor: this.activeAppColors().panel, appIconBlur: this.appIconBlur(),
          appIconDark: this.useDarkAppearance(), navigationGlassLevel: this.appNavBlur(), reduceMotion: this.reduceAppMotion(),
          available: !this.tocLoading && !this.downloading && this.jsReady && this.readingSource !== null,
          action: (): void => { void this.openBookToc(false, true); } })
      }
    }.width('100%').constraintSize({ minHeight: 48 })
  }

  private tocDownloadCount(): number {
    const value = this.customDownloadCount.trim();
    const count = Number(value);
    return /^[1-9]\d*$/.test(value) && Number.isSafeInteger(count) ? count : 0;
  }

  private confirmTocDownloadCount(): void {
    const count = this.tocDownloadCount();
    if (count <= 0) return;
    this.tocDownloadCustomOpen = false;
    void this.queueTocDownloads(count);
  }

  @Builder
  private buildTocDownloadDialog() {
    Stack({ alignContent: Alignment.Center }) {
      Column().width('100%').height('100%').backgroundColor('#66000000')
        .accessibilityText('取消自定义下载').onClick(() => { this.tocDownloadCustomOpen = false; })
        .transition(appNoticeTransition(this.reduceAppMotion()))
      Column({ space: 12 }) {
        Text('自定义下载').width('100%').fontSize(18).fontWeight(FontWeight.Medium).fontColor(this.activeAppColors().text)
        TextInput({ text: this.customDownloadCount, placeholder: '输入章节数量' }).width('100%')
          .type(InputType.Number).enterKeyType(EnterKeyType.Done).maxLength(16)
          .onChange((value: string) => { this.customDownloadCount = value; })
          .onSubmit(() => this.confirmTocDownloadCount())
        Row({ space: 8 }) {
          Button('取消', { buttonStyle: ButtonStyleMode.NORMAL }).layoutWeight(1).constraintSize({ minHeight: 44 })
            .attributeModifier(this.actionGlass()).onClick(() => { this.tocDownloadCustomOpen = false; })
          Button('下载', { buttonStyle: ButtonStyleMode.NORMAL }).layoutWeight(1).constraintSize({ minHeight: 44 })
            .attributeModifier(this.actionGlass(true)).enabled(this.tocDownloadCount() > 0)
            .onClick(() => this.confirmTocDownloadCount())
        }.width('100%')
      }.width('88%').constraintSize({ maxWidth: 360 }).padding(16).borderRadius(20)
        .backgroundColor(this.activeAppColors().panel).onClick(() => {}).transition(this.appDialogTransition())
    }.width('100%').height('100%').zIndex(21)
  }

  @Builder
  private buildChapterCacheStatus(chapter: BookChapter, reader: boolean) {
    if (!chapter.isVolume) {
      Text(this.chapterCacheLabel(chapter)).maxLines(1).fontSize(12)
        .fontColor(this.cachedChapterIndexes.includes(chapter.index) ?
          (reader ? accentForeground(this.readerAccentColor()) : this.appAccentForeground()) :
          (reader ? this.readerMenuPalette().secondary : this.activeAppColors().secondary))
    }
  }

  @Builder
  private buildTocPage() {
    Column({ space: 12 }) {
      this.buildDetailTocHeader()
      if (this.shelfMessageIsError && this.shelfMessage.length > 0) {
        Text(this.shelfMessage).width('100%').fontSize(13).lineHeight(19).fontColor('#FFC23B30')
      }
      if (this.downloadMessage.length > 0) {
        Text(this.downloadMessage).width('100%').fontSize(12).lineHeight(18)
          .fontColor(this.downloadMessageIsError ? '#FFC23B30' : this.appAccentForeground())
      }
      if (this.tocLoading) {
        Column({ space: 12 }) {
          LoadingProgress().width(36).height(36)
          Text('正在加载目录…')
            .fontSize(14)
            .fontColor(this.activeAppColors().secondary)
        }
        .width('100%')
        .layoutWeight(1)
        .justifyContent(FlexAlign.Center)
      } else {
        if (this.tocError.length > 0) {
          Column({ space: 12 }) {
            Text(this.tocError)
              .width('100%')
              .fontSize(13)
              .lineHeight(20)
              .fontColor('#FFC23B30')
            Button('重试', { buttonStyle: ButtonStyleMode.NORMAL })
              .attributeModifier(this.actionGlass())
              .onClick(() => { this.openBookToc(false, true); })
            if (this.detailBook !== null && this.canRefreshTocAddress(this.detailBook)) {
              Button('刷新书籍详情并重试', { buttonStyle: ButtonStyleMode.NORMAL })
                .attributeModifier(this.actionGlass())
                .onClick(() => { this.openBookToc(true); })
            }
          }
          .width('100%')
          .layoutWeight(1)
          .justifyContent(FlexAlign.Center)
        } else if (this.tocAttempted && this.chapters.length === 0) {
          Text('没有可读章节')
            .width('100%')
            .layoutWeight(1)
            .textAlign(TextAlign.Center)
            .fontColor(this.activeAppColors().secondary)
        } else if (this.isEpubReader()) {
          this.buildEpubToc()
        } else {
          List({ space: 10 }) {
            Repeat(this.chapters).each((row: RepeatItem<BookChapter>) => {
              ListItem() {
                Row({ space: 10 }) {
                  Text(`${row.item.index + 1}`)
                    .width(38)
                    .fontSize(12)
                    .fontColor(this.appAccentForeground())
                  Text(row.item.title)
                    .layoutWeight(1)
                    .fontSize(15)
                    .fontWeight(FontWeight.Medium)
                    .fontColor(this.activeAppColors().text)
                  this.buildChapterCacheStatus(row.item, false)
                }
                .width('100%')
                .padding(14)
                .borderRadius(APP_CARD_RADIUS)
                .backgroundColor(this.contentGroupTint())
                .onClick(() => {
                  this.openChapter(row.item);
                })
              }
            }).key((chapter: BookChapter): string => `${chapter.index}:${chapter.url}`).virtualScroll()
          }
          .width('100%')
          .layoutWeight(1)
          .attributeModifier(new AppScrollBar<ListAttribute>(this.useDarkAppearance())).padding({ right: APP_SCROLL_BAR_GUTTER })
          .cachedCount(2)
        }
      }
    }
    .width('100%')
    .height('100%')
    .padding({ left: contentInset(this.availableWidth), right: contentInset(this.availableWidth),
      top: this.mainPageTopPadding(), bottom: 20 + this.pageGestureInset() })
  }

  private playerVideoHeight(): number {
    const height = this.availableHeight || this.windowHeight || 720;
    return Math.min(490, Math.max(184, Math.round(height * 0.54)));
  }

  private hasVideoEpisode(direction: number): boolean {
    const chapter = this.currentChapter;
    if (chapter === null || this.activeMediaBlock < 0 && this.visualChapter === null) return false;
    return this.nearbyEpisode(this.chapterMedia?.blocks ?? [], 'video', this.activeMediaBlock, direction) >= 0 ||
      this.findReadableChapterIndex(chapter.index + direction, direction) >= 0;
  }

  private stepVideoEpisode(direction: number): void {
    if (this.currentChapter === null || this.contentLoading || this.mediaBusy) return;
    const target = this.nearbyEpisode(this.chapterMedia?.blocks ?? [], 'video', this.activeMediaBlock, direction);
    if (target >= 0) this.openMediaBlock(target);
    else this.openChapterAt(this.currentChapter.index + direction, direction < 0);
  }

  @Builder
  private buildMediaCatalog(chapter: BookChapter | null) {
    List({ scroller: this.mediaTocScroller, space: 8, initialIndex: chapter !== null && chapter.index > 2 ? chapter.index - 1 : 0 }) {
      ListItem() {
        Column({ space: 10 }) {
          Row({ space: 12 }) {
            if (this.mediaCover !== null) {
              Image(this.mediaCover).width(64).height(88).objectFit(ImageFit.Contain).accessibilityText('封面')
            }
            Column({ space: 5 }) {
              Text(this.detailBook?.name ?? this.contentTitle).width('100%').fontSize(21)
                .fontWeight(FontWeight.Medium).fontColor(this.readerMenuPalette().text)
              if (this.detailBook?.author) {
                Text(this.detailBook?.author ?? '').width('100%').fontSize(14).fontColor(this.readerMenuPalette().text)
              }
            }.layoutWeight(1)
          }.width('100%')
          if (this.detailBook?.customIntro || this.detailBook?.intro) {
            Text(this.detailBook?.customIntro || this.detailBook?.intro || '').width('100%').fontSize(15)
              .lineHeight(24).fontColor(this.readerMenuPalette().text)
          }
        }.width('100%').padding(14).borderRadius(12).backgroundColor(this.readerPanelColor())
      }
      if (this.episodeIndices(this.chapterMedia?.blocks ?? [], this.readerMediaKind).length > 1) {
        ListItem() {
          Column({ space: 8 }) {
            Text('本章剧集').width('100%').fontSize(15).fontWeight(FontWeight.Medium).fontColor(this.readerMenuPalette().text)
            Scroll() {
              Row({ space: 8 }) {
                ForEach(this.episodeIndices(this.chapterMedia?.blocks ?? [], this.readerMediaKind), (index: number) => {
                  Button(this.episodeTitle(chapter?.title ?? this.contentTitle, this.chapterMedia?.blocks ?? [], index),
                    { buttonStyle: ButtonStyleMode.NORMAL })
                    .attributeModifier(this.selectedGlass(this.activeMediaBlock === index))
                    .constraintSize({ minHeight: 44 }).enabled(!this.contentLoading && !this.mediaBusy)
                    .onClick(() => { if (this.activeMediaBlock !== index) this.openMediaBlock(index); })
                }, (index: number): string => index.toString())
              }
            }.scrollable(ScrollDirection.Horizontal).width('100%').padding({ bottom: APP_SCROLL_BAR_GUTTER })
              .attributeModifier(new AppScrollBar<ScrollAttribute>(this.useDarkAppearance()))
          }.width('100%').padding(12).borderRadius(12).backgroundColor(this.readerPanelColor())
        }
      }
      if (this.hasChapterReviewCard()) {
        ListItem() { this.buildChapterReviewCard() }
      }
      LazyForEach(this.readerCatalog, (entry: BookChapter) => {
        ListItem() {
          if (entry.isVolume) {
            Text(entry.title).width('100%').fontSize(13).fontColor(this.readerMenuPalette().secondary).padding(12)
          } else {
            Button({ buttonStyle: ButtonStyleMode.NORMAL }) {
              Row({ space: 8 }) {
                Text(entry.title).layoutWeight(1).fontSize(14).fontColor(this.readerMenuPalette().text).maxLines(2)
                  .textOverflow({ overflow: TextOverflow.Ellipsis })
                this.buildChapterCacheStatus(entry, true)
              }.width('100%')
            }
              .width('100%').constraintSize({ minHeight: 44 })
              .attributeModifier(this.selectedGlass(chapter?.index === entry.index))
              .enabled(!this.contentLoading && !this.mediaBusy)
              .onClick(() => { if (this.currentChapter?.index !== entry.index) this.openChapter(entry); })
          }
        }.width('100%')
      }, (entry: BookChapter): string => `${entry.index}:${entry.url}:${entry.title}`)
    }.width('100%').layoutWeight(1).cachedCount(2)
      .attributeModifier(new AppScrollBar<ListAttribute>(this.useDarkAppearance()))
      .padding({ right: APP_SCROLL_BAR_GUTTER, bottom: 12 })
  }

  @Builder
  private buildMediaPlayback(chapter: BookChapter | null) {
    Stack() {
      if (!this.videoFullscreen && this.detailBook !== null) {
        ForEach([this.detailBook], (entry: Book) => {
          MediaArtworkBackdrop({ book: entry, source: this.readingSource,
            dark: this.readerToolbarDark(), baseColor: this.readerBackgroundColor(),
            localArtwork: (book: Book) => this.localBookArtwork(book),
            onCover: (cover: image.PixelMap | null) => { this.mediaCover = cover; } })
        }, (entry: Book): string => `${entry.origin}|${entry.bookUrl}|${entry.customCoverUrl ?? entry.coverUrl ?? ''}`)
      }
      Column({ space: 8 }) {
        if (!this.videoFullscreen) {
          Row({ space: 10 }) {
            ReaderActionButton({ icon: 'back', label: '返回', dark: this.readerToolbarDark(), palette: this.readerControlPalette(),
              action: (): void => this.leaveReaderPage(this.readerBackTarget()) })
            Text(this.episodeTitle(this.contentTitle, this.chapterMedia?.blocks ?? [], this.activeMediaBlock))
              .layoutWeight(1).fontSize(18).fontWeight(FontWeight.Medium).maxLines(1)
              .textOverflow({ overflow: TextOverflow.Ellipsis }).fontColor(this.readerMenuPalette().text)
            this.buildBookDownloadButton()
          }.width('100%').padding({ right: 10 }).attributeModifier(new ReaderToolbarGlass(this.readerToolbarDark(), this.readerControlPalette()?.panel ?? ''))
        }
        if (this.visualChapter?.kind === 'video') {
          Column() {
            ForEach([this.visualChapter!], (video: VisualChapter) => {
              ChapterVideo({ chapter: video, themeIndex: this.activeThemeIndex(),
                paletteOverride: this.readerMenuPalette(), fullscreen: this.videoFullscreen, cacheId: this.videoCacheId,
                progressAccent: this.activeAppColors().accent, reduceMotion: this.reduceAppMotion(),
                motionDamping: this.appMotionDamping(), onFullscreen: (enabled: boolean): void => { this.videoFullscreen = enabled; },
                 followRotation: this.videoFollowRotation, onRotation: (): void => {
                   this.videoFollowRotation = !this.videoFollowRotation;
                 }, onLockChanged: (locked: boolean): void => { this.videoControlsLocked = locked; },
                  onDownloadManager: (): void => this.openReaderDownloads() })
            }, (video: VisualChapter): string => `${this.contentRequestId}:${video.key}`)
          }.width('100%').height(this.videoFullscreen ? '100%' : this.playerVideoHeight())
        } else if (this.readerMediaKind === 'audio' && this.readerAudioKey &&
          this.playback.itemKey === this.readerAudioKey && this.playback.phase !== 'idle') {
          PlaybackBar({ playback: this.playback, themeIndex: this.activeThemeIndex(),
            paletteOverride: this.readerMenuPalette(), episodes: true })
            .transition(this.appSheetTransition())
          if (this.canManageAudioCache()) {
            Button(this.audioCacheBusy ? '正在处理缓存…' : this.hasAudioCache(this.audioCacheRevision) ? '管理离线音频' : '缓存音频')
              .attributeModifier(this.buttonGlass()).constraintSize({ minHeight: 44 }).enabled(!this.audioCacheBusy)
              .onClick(() => { void this.manageAudioCache(); })
          }
        } else {
          Column({ space: 10 }) {
            if (this.readerContentFailure()) {
              this.buildReaderContentFailure(this.readerMediaKind === 'video' ? '重试本集' : '重试本章',
                (): void => { this.retryMediaChapter(); })
            } else if (this.readerInitialContentWaiting() || (this.appPageVisible && this.mediaBusy)) {
              LoadingProgress().width(28).height(28).color(this.readerMenuPalette().secondary).accessibilityText('正在加载媒体')
            } else if (chapter !== null && !this.readerContentPending()) {
              Button(this.readerMediaKind === 'video' ? '播放视频' : '播放音频')
                .attributeModifier(this.buttonGlass()).onClick(() => this.retryMediaChapter())
            }
          }.width('100%').height(this.readerMediaKind === 'video' ? this.playerVideoHeight() : 108)
            .justifyContent(FlexAlign.Center).borderRadius(12).backgroundColor(this.readerPanelColor())
        }
        if (!this.videoFullscreen) {
          if (this.readerMediaKind === 'video') {
            Row({ space: 10 }) {
              Button('上一集').layoutWeight(1).constraintSize({ minHeight: 44 })
                .enabled(this.hasVideoEpisode(-1) && !this.mediaBusy && !this.contentLoading)
                .attributeModifier(this.buttonGlass()).onClick(() => this.stepVideoEpisode(-1))
              Button('下一集').layoutWeight(1).constraintSize({ minHeight: 44 })
                .enabled(this.hasVideoEpisode(1) && !this.mediaBusy && !this.contentLoading)
                .attributeModifier(this.buttonGlass()).onClick(() => this.stepVideoEpisode(1))
            }.width('100%')
          }
          if (this.chapterMedia?.kind === 'mixed' && this.chapterMedia?.blocks.some(
            (entry: ChapterBlock) => entry.kind === 'text')) {
            Button('返回正文').attributeModifier(this.buttonGlass()).onClick(() => this.returnToMixedChapter())
          }
          this.buildReaderCatalogHeader(false)
          if (chapter !== null || !this.readerContentPending()) this.buildMediaCatalog(chapter)
        }
      }.width('100%').height('100%').padding(this.videoFullscreen ? 0 : {
        left: contentInset(this.availableWidth), right: contentInset(this.availableWidth),
        top: this.pageLayoutTopInset(), bottom: 8 + this.pageGestureInset()
      })
    }.width('100%').height('100%')
  }

  private retryMediaChapter(): void {
    if (this.readerOpeningBook) {
      this.retryReaderBook();
      return;
    }
    if (this.currentChapter === null || this.contentLoading || this.mediaBusy) return;
    const kind = this.readerMediaKind;
    const blocks = this.chapterMedia?.blocks ?? [];
    const indices = this.episodeIndices(blocks, kind);
    const block = indices.includes(this.activeMediaBlock) ? this.activeMediaBlock : indices[0] ?? -1;
    if (block >= 0) this.openMediaBlock(block, true);
    else this.openChapter(this.currentChapter);
  }

  private isMixedChapterGallery(): boolean {
    return this.readerMixedChapter() && this.visualChapter?.kind === 'image' &&
      this.visualChapter.selectedPage !== undefined && this.readerTextBodyAvailable();
  }

  private returnToMixedChapter(): void {
    this.visualChapter = null;
    this.readerMediaKind = 'mixed';
    this.contentError = '';
    this.restoreMixedScrollFromBook();
  }

  private restoreMixedScrollFromBook(): void {
    this.mixedBlockLayouts.clear();
    const book = this.detailBook;
    this.restoreReaderPosition(book?.durChapterPos ?? this.readerScrollOffset, this.contentRequestId, -1, -1,
      false, book?.durChapterMixedPosition);
  }

  private clearReaderLoadTimers(): void {
    if (this.readerSpinnerTimer >= 0) clearTimeout(this.readerSpinnerTimer);
    if (this.readerLoadTimer >= 0) clearTimeout(this.readerLoadTimer);
    this.readerSpinnerTimer = -1;
    this.readerLoadTimer = -1;
    this.readerLoadRequest = -1;
    this.readerSpinnerReady = false;
  }

  private finishReaderLoad(request: number): void {
    if (request === this.readerLoadRequest) this.clearReaderLoadTimers();
  }

  private watchReaderLoad(request: number): void {
    this.cancelBookCatalogRefresh();
    this.clearReaderLoadTimers();
    this.readerLoadRequest = request;
    // Fast cache hits can finish before the indicator would become visible.
    this.readerSpinnerTimer = setTimeout(() => {
      this.readerSpinnerTimer = -1;
      if (request === this.contentRequestId && this.currentPage === 'reader' && this.readerContentPending()) {
        this.readerSpinnerReady = true;
      }
    }, 250);
    this.readerLoadTimer = setTimeout(() => {
      this.readerLoadTimer = -1;
      this.finishReaderLoad(request);
      if (request !== this.contentRequestId || this.currentPage !== 'reader' || !this.readerContentPending()) return;
      this.contentRequestId++;
      this.tocLoading = false;
      this.contentLoading = false;
      this.cancelReaderRestore();
      if (this.readerOpeningBook) this.tocError = '目录加载超时（20 秒），请检查书源或网络后重试';
      else this.contentError = '正文加载超时（20 秒），请重试本章';
    }, 20000);
  }

  @Builder
  private buildReaderLoading() {
    Column() {
      LoadingProgress().width(36).height(36).color(this.readerAccentColor()).accessibilityText('正在加载阅读内容')
    }.width('100%').height('100%').justifyContent(FlexAlign.Center)
  }

  private readerContentFailure(): string {
    return this.readerOpeningBook ? this.tocError : this.contentError;
  }

  private readerContentPending(): boolean {
    return this.contentLoading || (this.readerOpeningBook && this.tocError.length === 0);
  }

  /** Only cover an empty initial reader surface; position restoration can continue behind visible cached text. */
  private readerInitialContentWaiting(): boolean {
    return this.appPageVisible && this.readerSpinnerReady && this.readerContentPending() && this.readerContentFailure().length === 0 &&
      this.contentParagraphs.length === 0 && this.chapterMedia === null && this.visualChapter === null;
  }

  private retryReaderContent(): void {
    if (this.readerOpeningBook) this.retryReaderBook();
    else if (this.currentChapter !== null && !this.contentLoading) void this.openChapter(this.currentChapter);
  }

  @Builder
  private buildReaderContentFailure(label: string, retry: () => void) {
    Column({ space: 12 }) {
      Text(this.readerContentFailure()).width('100%').fontSize(13).lineHeight(20)
        .textAlign(TextAlign.Center).fontColor(this.readerTextColor())
      Button(this.readerOpeningBook ? '重试' : label).attributeModifier(this.buttonGlass()).onClick(retry)
      if (this.readingSource !== null) {
        Button('书源登录').attributeModifier(this.buttonGlass()).onClick(() => this.openReaderSourceLogin())
      }
    }.width('100%').padding(16).justifyContent(FlexAlign.Center)
  }

  private async loadNextGalleryChapter(from: VisualChapter,
    cancellation: SourceRequestCancellation): Promise<VisualChapter | null> {
    const base = this.currentChapter;
    const book = this.detailBook;
    const source = this.readingSource;
    const media = this.chapterMedia;
    const request = this.contentRequestId;
    if (base === null || book === null || (media?.kind !== 'comic' && media?.kind !== 'image') ||
      this.currentPage !== 'reader' || this.readerConfig.pageMode !== 0) return null;
    if (!this.galleryFeedChapters.has(from.key)) {
      if (this.visualChapter?.key !== from.key) return null;
      this.galleryFeedChapters.set(from.key, { chapter: base, media: media });
    }
    const current = this.galleryFeedChapters.get(from.key);
    if (current === undefined || current.chapter.index !== base.index) return null;
    const nextIndex = this.findReadableChapterIndex(base.index + 1, 1);
    if (nextIndex < 0) return null;
    const target = this.chapters[nextIndex];
    if (target.isVip && !target.isPay) return null;
    const hasNext = this.findReadableChapterIndex(nextIndex + 1, 1) >= 0;
    const cache = this.getChapterCacheService();
    const cached = cache.loadImageChapterManifest(book, target);
    if (cached !== null) {
      const visual = prepareCachedVisualChapter(this.appearanceContext(), book, target, cached, true, hasNext);
      cancellation.check();
      return this.retainGalleryFeedChapter(request, target, { kind: 'image', blocks: [] }, visual);
    }
    if (source === null || !this.jsReady) return null;
    const snapshot = copyBook(book);
    let content: ChapterContent;
    try {
      content = await this.contentService.getChapterContent(source, snapshot, target, this.chapters,
        undefined, true, true, true, cancellation);
    } catch (_) {
      cancellation.check();
      const read = cache.loadReadImageChapterManifest(book, target);
      if (read === null) return null;
      const visual = prepareCachedVisualChapter(this.appearanceContext(), book, target, read, true, hasNext);
      return this.retainGalleryFeedChapter(request, target, { kind: 'image', blocks: [] }, visual);
    }
    cancellation.check();
    if (content.media?.kind !== 'comic' && content.media?.kind !== 'image') return null;
    const blocks = content.media.blocks;
    const firstImage = blocks.findIndex((block: ChapterBlock): boolean => block.kind === 'image');
    if (firstImage < 0) return null;
    const visual = await prepareVisualChapter(this.evaluator, source, snapshot, target, content.title, blocks, firstImage,
      false, true, hasNext, true, this.appearanceContext());
    cancellation.check();
    return this.retainGalleryFeedChapter(request, target, content.media, visual);
  }

  private retainGalleryFeedChapter(request: number, chapter: BookChapter, media: ChapterMedia,
    visual: VisualChapter): VisualChapter | null {
    if (request !== this.contentRequestId || this.currentPage !== 'reader') return null;
    this.galleryFeedChapters.set(visual.key, { chapter: chapter, media: media });
    if (this.galleryFeedChapters.size > 4) {
      for (const oldest of this.galleryFeedChapters.keys()) {
        this.galleryFeedChapters.delete(oldest);
        break;
      }
    }
    return visual;
  }

  private activateGalleryFeedChapter(visual: VisualChapter): void {
    const entry = this.galleryFeedChapters.get(visual.key);
    const book = this.detailBook;
    if (entry === undefined || book === null || this.currentPage !== 'reader') return;
    this.currentChapter = entry.chapter;
    this.chapterMedia = entry.media;
    this.contentTitle = visual.title;
    this.contentFromCache = visual.offlineOnly === true;
    const updated = copyBook(book);
    updated.durChapterIndex = entry.chapter.index;
    updated.durChapterTitle = visual.title;
    updated.durChapterTocTitle = entry.chapter.title;
    updated.durChapterPos = 0;
    updated.durChapterTextOffset = undefined;
    updated.durChapterPageMode = undefined;
    updated.durChapterMixedPosition = undefined;
    updated.durChapterTime = Date.now();
    this.detailBook = updated;
    void this.saveBookProgress(updated, true);
  }

  @Builder
  private buildMediaReaderPage(chapter: BookChapter | null) {
    Stack({ alignContent: Alignment.Bottom }) {
      Column() {
        if (this.readerMediaShowsBands()) this.buildReaderBands(true)
        if (this.detailBook !== null && WebBookStore.isWebBook(this.detailBook) && this.chapterMedia !== null) {
          Stack() {
            ForEach([this.contentRequestId], (request: number) => {
              CapturedChapterReader({ blocks: this.chapterMedia?.blocks ?? [], address: chapter?.baseUrl || this.detailBook?.bookUrl || '',
                dark: this.readerToolbarDark(), fontSize: this.readerConfig.fontSize, selectText: this.readerConfig.selectText !== false,
                 restoreY: this.capturedRestoreY,
                onPosition: (position: number): void => {
                  if (request === this.contentRequestId) this.capturedPosition = position;
                } })
            }, (request: number): string => String(request))
          }.width('100%').layoutWeight(1)
        } else if (this.visualChapter !== null && this.visualChapter.kind === 'image') {
          Stack() {
            ForEach([this.contentRequestId], () => {
              ChapterGallery({ chapter: this.visualChapter!, themeIndex: this.activeThemeIndex(),
                paletteOverride: this.readerMenuPalette(), actions: this.galleryActions, sharedControls: true,
                pageMode: this.readerConfig.pageMode, tapZoneLeft: this.readerConfig.tapZoneLeft,
                tapZoneRight: this.readerConfig.tapZoneRight, tapZoneActions: this.readerConfig.tapZoneActions ?? [],
                startAtEnd: this.galleryAtEnd,
                prefetchImages: this.readerConfig.prefetchChapters !== false && this.appPageVisible,
                loadNextChapter: (from: VisualChapter, cancellation: SourceRequestCancellation): Promise<VisualChapter | null> =>
                  this.loadNextGalleryChapter(from, cancellation),
                onFeedChapter: (visual: VisualChapter): void => this.activateGalleryFeedChapter(visual),
                onScrollActivity: (delta: number, state: ScrollState): void =>
                  this.trackAdaptiveScroll('reader', 'reader-gallery', delta, state),
                onChapter: (direction: number): void => {
                  if (this.currentChapter !== null) this.openChapterAt(this.currentChapter.index + direction, direction < 0);
                }, onCenter: (): void => this.onReaderCenterTap(),
                onPage: (page: number, count: number, visual: VisualChapter): void => {
                  this.galleryPage = page;
                  this.galleryCount = count;
                  this.galleryHasPrevious = visual.hasPrevious;
                  this.galleryHasNext = visual.hasNext;
                } })
            }, (request: number): string => String(request))
            if (this.readerTapZoneDraft !== null) this.buildReaderTapZoneGrid()
          }.width('100%').layoutWeight(1)
        } else if (this.readerContentPending() || this.mediaBusy || this.readerContentFailure()) {
          Column() {
            if (this.readerContentFailure()) {
              this.buildReaderContentFailure('重试本章', (): void => { this.retryMediaChapter(); })
            } else if (this.readerInitialContentWaiting()) {
              this.buildReaderLoading()
            }
          }.width('100%').layoutWeight(1).justifyContent(FlexAlign.Center)
            .onClick(() => this.onReaderCenterTap())
        } else {
          Scroll() {
            Column({ space: 12 }) {
              ForEach(this.chapterMedia?.blocks ?? [], (block: ChapterBlock, index: number) => {
                if (block.kind === 'text') {
                  Text(block.text ?? '').width('100%').fontColor(this.readerTextColor())
                    .onClick(() => this.onReaderCenterTap())
                } else {
                  Button(block.kind === 'audio' ? '播放音频' : block.kind === 'image' ? '查看图片' :
                    block.kind === 'media' ? '播放媒体' : '播放视频',
                    { buttonStyle: ButtonStyleMode.NORMAL }).attributeModifier(this.buttonGlass())
                    .enabled(!this.mediaBusy).onClick(() => this.openMediaBlock(index, true))
                }
              })
            }.width('100%').constraintSize({ minHeight: 180 }).padding(16)
          }.width('100%').layoutWeight(1).align(Alignment.Top)
            .attributeModifier(new AppScrollBar<ScrollAttribute>(this.useDarkAppearance())).padding({ right: APP_SCROLL_BAR_GUTTER })
        }
        // 网页书、混排章节与小说阅读器共用同一条页脚，正文不再侵入底部。
        if (!this.videoFullscreen && this.readerMediaShowsBands()) this.buildReaderBands(false)
      }.width('100%').height('100%')
        .padding(this.readerMediaKind === 'image' || this.readerMediaKind === 'comic' || this.visualChapter?.kind === 'image' ? 0 : {
          top: this.readerMediaShowsBands() ? 0 : this.mainPageTopPadding(), bottom: this.readerBodyFooterGap()
        })
      if (!this.videoFullscreen && this.readerControlsVisible) this.buildReaderFloatingControls()
      if (!this.readerControlsVisible && this.visualChapter === null && this.chapterMedia !== null &&
        this.readerMediaKind !== 'video' && this.readerMediaKind !== 'audio') {
        Button('阅读菜单').fontSize(12).attributeModifier(this.buttonGlass())
          .position({ right: 12, top: 8 + this.pageLayoutTopInset() }).onClick(() => this.onReaderCenterTap())
      }
    }.width('100%').height('100%')
  }

  @Builder
  private buildReaderPage() {
    if (this.isEpubReader()) {
      this.buildEpubReaderPage()
    } else if (this.readerMediaKind === 'audio' || this.readerMediaKind === 'video' ||
      this.visualChapter?.kind === 'video') {
      this.buildMediaPlayback(this.currentChapter)
    } else if (this.readerMixedChapter() && !this.isMixedChapterGallery() && this.currentChapter !== null &&
      (this.contentLoading || this.readerTextBodyAvailable())) {
      // 图文混排沿用小说阅读器的分页、排版与页脚，图片和音视频从页脚入口打开。
      if (this.readerConfig.pageMode === 1) {
        this.buildImmersiveReaderPage()
      } else {
        this.buildStandardReaderPage()
      }
    } else if ((this.detailBook !== null && WebBookStore.isWebBook(this.detailBook)) ||
      this.chapterMedia !== null || this.readerMediaKind.length > 0) {
      this.buildMediaReaderPage(this.currentChapter)
    } else if (this.readerConfig.pageMode === 1) {
      this.buildImmersiveReaderPage()
    } else {
      this.buildStandardReaderPage()
    }
  }

  private isEpubReader(): boolean {
    return this.detailBook !== null && LocalEpubService.isEpubBook(this.detailBook);
  }

  private async openEpubChapter(book: Book, chapter: BookChapter, atEnd: boolean, target: string): Promise<void> {
    const pending = ++this.epubNavigationRequest;
    const current = this.currentPage;
    if (current === 'reader') await this.saveCurrentReadingPosition();
    if (pending !== this.epubNavigationRequest || this.currentPage !== current ||
      this.detailBook === null || !isSameBook(this.detailBook, book)) return;
    book = this.detailBook;
    const request = ++this.contentRequestId;
    this.cancelReaderRestore();
    this.epubJobs = [];
    this.epubLocation = '';
    this.epubAddress = '';
    this.epubPercent = 0;
    this.chapterMedia = null;
    this.readerMediaKind = '';
    this.readerAudioKey = '';
    this.visualChapter = null;
    this.originalChapterContent = null;
    this.chapterContent = '';
    this.contentParagraphs = [];
    this.contentTitle = chapter.title;
    this.currentChapter = chapter;
    this.contentError = '';
    this.contentLoading = true;
    this.currentPage = 'reader';
    this.watchReaderLoad(request);
    try {
      const publication = this.epubPublication;
      if (publication === null) throw new Error('EPUB 目录尚未打开');
      const page = publication.page(target || chapter.url);
      this.epubAddress = epubResourceKey(page.url);
      const resume = !target && book.durChapterIndex === chapter.index && book.epubChapterResource === this.epubAddress;
      const stored = resume ? (book.epubLocation ?? '') : '';
      let location = atEnd && !target && !resume ? '{"end":true}' : '';
      if (stored.length > 0 && stored.length <= 2048) {
        try { JSON.parse(stored); location = stored; } catch (_) { /* Old or invalid locator. */ }
      }
      this.epubJobs = [{ id: request, page: page, publication: publication, location: location,
        fontSize: this.epubCustomTypography ? this.readerConfig.fontSize : 0,
        lineHeight: this.epubCustomTypography ? this.readerLineHeight() : 0,
        background: this.cssColor(this.readerBackgroundColor()), textColor: this.cssColor(this.readerTextColor()) }];
    } catch (_) {
      this.contentLoading = false;
      this.finishReaderLoad(request);
      this.contentError = '无法在当前书包中打开 EPUB 正文';
    }
  }

  private setEpubTypography(enabled: boolean): void {
    if (this.detailBook === null || this.currentChapter === null || this.contentLoading ||
      this.contentError.length > 0 || this.epubCustomTypography === enabled) return;
    const key = this.detailBook.bookUrl;
    this.epubCustomTypography = enabled;
    if (enabled) this.epubTypographyBooks.add(key);
    else this.epubTypographyBooks.delete(key);
    void this.openChapter(this.currentChapter);
  }

  private onEpubReaderEvent(id: number, type: string, value: string): void {
    if (id !== this.contentRequestId || this.currentPage !== 'reader' || !this.isEpubReader()) return;
    if (type === 'ready') {
      this.contentLoading = false;
      this.finishReaderLoad(id);
    } else if (type === 'error') {
      this.contentLoading = false;
      this.finishReaderLoad(id);
      this.contentError = 'EPUB 正文渲染失败，可重试或从目录打开其他页面';
      this.epubJobs = [];
    } else if (type === 'menu') {
      this.onReaderCenterTap();
    } else if (type === 'position') {
      try {
        if (value.length > 2400) return;
        const report = JSON.parse(value) as EpubReadPosition;
        if (!Number.isFinite(report.progress) || report.location === null) return;
        this.epubPercent = Math.min(100, Math.max(0, report.progress * 100));
        const location = JSON.stringify(report.location);
        if (location.length > 2048 || location === this.epubLocation) return;
        const first = !this.epubLocation;
        this.epubLocation = location;
        clearTimeout(this.epubSaveTimer);
        if (first) this.saveCurrentReadingPosition();
        else this.epubSaveTimer = setTimeout(() => { this.saveCurrentReadingPosition(); }, 350);
      } catch (_) { /* Ignore malformed shell events. */ }
    } else if (type === 'next' && this.currentChapter !== null) {
      this.openChapterAt(this.currentChapter.index + 1);
    } else if (type === 'previous' && this.currentChapter !== null) {
      this.openChapterAt(this.currentChapter.index - 1, true);
    } else if (type === 'link') {
      const publication = this.epubPublication;
      if (publication === null) return;
      const chapter = this.chapters.find((entry: BookChapter): boolean => publication.matches(value, entry.url));
      if (chapter !== undefined) {
        const address = publication.linkedChapter(value, chapter.url);
        if (address) this.openChapter(chapter, false, null, null, address);
      }
    }
  }

  @Builder
  private buildEpubReaderPage() {
    Stack({ alignContent: Alignment.Bottom }) {
      Column() {
        this.buildReaderBands(true)
        Stack({ alignContent: Alignment.Center }) {
          ForEach(this.epubJobs, (job: EpubReaderJob) => {
            EpubReaderHost({ job: job, pageVisible: this.appPageVisible,
               selectText: this.readerConfig.selectText !== false, tapZoneLeft: this.readerConfig.tapZoneLeft,
               tapZoneRight: this.readerConfig.tapZoneRight, tapZoneActions: this.readerConfig.tapZoneActions ?? [],
              emit: (id: number, type: string, value: string): void => {
                this.onEpubReaderEvent(id, type, value);
              } })
          }, (job: EpubReaderJob): string => `${job.id}`)
          if (this.readerContentFailure()) {
            this.buildReaderContentFailure('重试本章', (): void => { this.retryReaderContent(); })
          } else if (this.readerInitialContentWaiting()) {
            LoadingProgress().width(24).height(24).color(this.readerSecondaryTextColor())
              .accessibilityText('正在加载 EPUB').hitTestBehavior(HitTestMode.None)
          } else if (this.readerContentPending() && this.epubJobs.length === 0) {
            Column().width('100%').height('100%').onClick(() => this.onReaderCenterTap())
          }
          if (this.readerTapZoneDraft !== null) this.buildReaderTapZoneGrid()
        }.width('100%').layoutWeight(1)
        // EPUB 与 TXT、书源正文共用页脚位置，避免底部正文被系统栏遮住。
        this.buildReaderBands(false)
      }.width('100%').height('100%')
        .padding({ top: this.pageTopInset, bottom: this.readerBodyFooterGap() })
      if (this.readerControlsVisible) this.buildReaderFloatingControls()
    }.width('100%').height('100%')
  }

  @Builder
  private buildEpubToc() {
    List({ scroller: this.readerTocScroller, space: 6, initialIndex: this.readerTocFirstVisible }) {
      LazyForEach(this.readerEpubCatalog, (entry: EpubTocEntry, index: number) => {
        ListItem() { this.buildEpubTocEntry(entry, index) }
      }, (entry: EpubTocEntry, index: number): string => `${index}:${entry.url}:${entry.title}`)
    }.width('100%').layoutWeight(1).cachedCount(2)
      .attributeModifier(new AppScrollBar<ListAttribute>(this.useDarkAppearance())).padding({ right: APP_SCROLL_BAR_GUTTER })
      .onDidScroll((delta: number, state: ScrollState) => this.trackAdaptiveScroll('reader', 'reader-toc', delta, state))
      .onScrollIndex((first: number) => this.updateReaderTocLayoutIndex(first))
      .onScrollStop(() => {
        this.trackAdaptiveScroll('reader', 'reader-toc', 0, ScrollState.Idle);
        this.commitReaderTocScroll();
      })
  }

  @Builder
  private buildEpubTocEntry(entry: EpubTocEntry, index: number) {
    Row({ space: 8 }) {
      Text(`${index + 1}`).width(38).fontSize(12).fontColor(accentForeground(this.readerAccentColor()))
      Text(entry.title).layoutWeight(1).fontSize(14).fontColor(this.readerMenuPalette().text)
    }.width('100%').constraintSize({ minHeight: 44 }).padding(10).borderRadius(8)
      .backgroundColor(this.currentChapter !== null && this.chapters[entry.spineIndex] !== undefined &&
        this.currentChapter.index === this.chapters[entry.spineIndex].index ?
        colorWithAlpha(this.readerAccentColor(), 0.16) : Color.Transparent)
      .onClick(() => {
        const chapter = this.chapters[entry.spineIndex];
        if (chapter === undefined) return;
        this.readerImmersivePanel = '';
        this.readerControlsVisible = false;
        this.openChapter(chapter, false, null, null, entry.url);
      })
  }

  /** 沉浸分页：标题、正文和页码占满可用区域，控制栏仅作为覆盖层出现。 */
  @Builder
  private buildImmersiveReaderPage() {
    Stack({ alignContent: Alignment.Bottom }) {
      Column() {
        this.buildReaderBands(true)
        if (this.shelfMessageIsError && this.shelfMessage.length > 0) {
          Text(this.shelfMessage)
            .width('100%')
            .fontSize(13)
            .lineHeight(19)
            .fontColor('#FFC23B30')
        }

        if (this.readerContentFailure()) {
          Column() {
            this.buildReaderContentFailure('重试本章', (): void => { this.retryReaderContent(); })
          }.width('100%').layoutWeight(1).justifyContent(FlexAlign.Center)
        } else if (!this.readerContentPending() && this.chapterContent.length === 0 && !this.readerMixedChapter()) {
          Text('正文规则没有返回可显示的内容')
            .width('100%')
            .layoutWeight(1)
            .textAlign(TextAlign.Center)
            .fontColor(this.readerMenuPalette().secondary)
        } else if (this.readerMixedChapter()) {
          // 混合章节内联图文与音视频，保持原文顺序与图片原位。
          this.buildMixedScrollingReader()
        } else {
          this.buildPagedReader()
        }
        // This gap participates in body layout from the first frame, including when the footer is empty.
        Blank().height(this.readerBodyFooterGap())
        this.buildReaderBands(false)
      }
      .width('100%')
      .height('100%')
      .padding({
        left: this.readerConfig.contentPaddingLeft,
        right: this.readerConfig.contentPaddingRight
      })

      .onAreaChange((_: Area, area: Area) => {
        this.readerTapWidth = Number(area.width);
        this.readerTapHeight = Number(area.height);
      })
      .onTouch((event: TouchEvent): void => this.trackReaderPageSwipe(event))
      .parallelGesture(TapGesture().onAction((event: GestureEvent) => {
        const finger = event.fingerList[0];
        if (finger !== undefined && !this.readerRefreshHit(finger.globalX, finger.globalY)) {
          const x: number = finger.localX;
          const y: number = finger.localY;
          const request: number = this.contentRequestId;
          setTimeout(() => {
            // ArkUI can deliver a tap callback for the same contact as a swipe.
            if (request === this.contentRequestId && !this.readerTouchMoved) this.onReaderPageTap(x, y);
          }, 0);
        }
      }))

      if (this.readerTapZoneDraft !== null) this.buildReaderTapZoneGrid()
      if (this.readerControlsVisible) this.buildReaderFloatingControls()
    }
    .width('100%')
    .height('100%')
    .backgroundColor(this.readerBackgroundColor())
  }

  private openChapterSearch(): void {
    if (this.contentLoading || this.chapterMedia !== null || this.contentParagraphs.length === 0) return;
    this.chapterSearchVisible = true;
  }

  private clearChapterSearch(): void {
    this.chapterSearchVisible = false;
    this.chapterSearchQuery = '';
    this.chapterSearchResult = null;
    this.chapterSearchHit = null;
  }

  private jumpToChapterSearchHit(hit: ChapterSearchHit): void {
    this.chapterSearchVisible = false;
    this.readerControlsVisible = false;
    this.readerImmersivePanel = '';
    this.chapterSearchHit = hit;
    if (this.readerConfig.pageMode === 1) {
      if (this.readerPages.length === 0) {
        this.restorePagedReaderPosition(0, this.contentRequestId, -1, hit.offset);
      } else if (this.showReaderOffset(hit.offset)) {
        void this.saveCurrentReadingPosition();
      }
      return;
    }
    const top = this.paragraphTops.get(hit.paragraph);
    if (top === undefined || this.readerViewportWidth <= 0 || this.readerViewportHeight <= 0) {
      this.restoreReaderPosition(0, this.contentRequestId, -1, hit.offset);
      return;
    }
    const prefix = this.contentParagraphs[hit.paragraph].slice(0, hit.end);
    const size: SizeOptions = this.getUIContext().getMeasureUtils().measureTextSize({
      textContent: prefix,
      constraintWidth: this.readerViewportWidth,
      fontSize: `${this.readerConfig.fontSize}vp`,
      fontFamily: this.resolvedReaderFont(),
      fontWeight: this.readerFontWeight(),
      letterSpacing: this.readerConfig.letterSpacing,
      lineHeight: this.readerLineHeight()
    });
    const lineTop = top + Math.max(0, px2vp(Number(size.height)) - this.readerLineHeight());
    const last = Math.max(0, this.readerContentHeight - this.readerViewportHeight);
    this.cancelReaderRestore();
    this.readerScroller.scrollTo({ xOffset: 0, yOffset: Math.min(last, Math.max(0, lineTop - 16)), animation: false });
  }

  private readerHighlight(text: string, offset: number): string[] {
    const hit = this.chapterSearchHit;
    if (hit !== null) return chapterSearchHighlight(text, offset, hit.offset, hit.match.length);
    return [text, '', ''];
  }

  private readerSpeechParagraphBackground(fragmentOffset: number, fragmentLength: number): ResourceColor {
    const speechOffset = this.playback.speechOffset;
    if (speechOffset === undefined || !Number.isFinite(speechOffset) || speechOffset < 0 ||
      this.playback.speechChapter !== this.currentChapter?.index || !this.speechMatchesReader() ||
      (this.playback.phase !== 'playing' && this.playback.phase !== 'paused' && this.playback.phase !== 'loading') ||
      this.paragraphOffsets.length === 0 || fragmentLength <= 0) return Color.Transparent;
    let first = 0;
    let last = this.paragraphOffsets.length - 1;
    while (first < last) {
      const middle = Math.floor((first + last + 1) / 2);
      if (this.paragraphOffsets[middle] <= speechOffset) first = middle;
      else last = middle - 1;
    }
    const start = this.paragraphOffsets[first];
    const end = start + (this.contentParagraphs[first]?.length ?? 0);
    return speechOffset < end && fragmentOffset < end && fragmentOffset + fragmentLength > start ?
      colorWithAlpha(this.readerAccentColor(), 0.22) : Color.Transparent;
  }

  private scrollingParagraphUsesSpans(index: number): boolean {
    return this.chapterSearchHit !== null ||
      (this.readerConfig.showParagraphReviews !== false && this.reviewTargets.has(index + 1));
  }

  private scrollingSearchParts(text: string, index: number): string[] {
    return this.readerHighlight(text, this.paragraphOffsets[index] ?? 0);
  }

  @Builder
  private chapterSearchSpans($$: ReaderSearchSpansArgs) {
    Span($$.parts[0])
    if ($$.parts[1]) {
      Span($$.parts[1]).fontColor('#FF241A00').textBackgroundStyle({ color: '#FFF8D87A', radius: 2 })
    }
    if ($$.parts[2]) Span($$.parts[2])
  }

  private resetChapterReviews(): void {
    this.reviewSummaryCancellation?.cancel();
    this.reviewSummaryCancellation = null;
    this.clearChapterReviewPreview();
    this.reviewTargets = new Map<number, ReaderReviewEntry>();
    this.closeSourceReviews();
  }

  private clearChapterReviewPreview(): void {
    this.chapterReviewPreviewCancellation?.cancel();
    this.chapterReviewPreviewCancellation = null;
    this.chapterReviewPreviewRequest = null;
    this.chapterReviewFirstPage = null;
    this.chapterReviewPreview = [];
    this.chapterReviewPreviewStatus = '';
  }

  private async loadChapterReviewMarkers(): Promise<void> {
    const source = this.readingSource;
    const book = this.detailBook;
    const chapter = this.currentChapter;
    if (source === null || book === null || chapter === null || this.contentLoading || this.currentPage !== 'reader') return;
    this.reviewSummaryCancellation?.cancel();
    this.reviewSummaryCancellation = null;
    const byParagraph = new Map<number, ReaderReviewEntry>();
    const original = this.originalChapterContent;
    if (original?.reviewMarkers !== undefined) {
      for (const marker of remapLegacyReviewMarkers(original.reviewMarkers, original.text, this.chapterContent)) {
        if (!this.reviewEnabled(marker.paragraphIndex)) continue;
        const count = Number.parseInt(marker.count, 10) || 0;
        byParagraph.set(marker.paragraphIndex, { target: { paragraphIndex: marker.paragraphIndex, count: count, data: '' },
          countLabel: count > 999 ? '999+' : marker.count, available: false, legacyUrl: marker.url });
      }
    }
    if (byParagraph.size > 0 || this.reviewTargets.size > 0) this.applyReviewTargets(byParagraph);
    if (!this.jsReady || !hasBookSourceReviews(source) ||
      (!this.reviewEnabled(-1) && (!this.reviewEnabled(1) || this.contentParagraphs.length === 0))) return;
    const cancellation = new SourceRequestCancellation();
    this.reviewSummaryCancellation = cancellation;
    try {
      const targets = await this.reviewService.getSummary(source, book, chapter, cancellation);
      if (cancellation.isCancelled() || this.reviewSummaryCancellation !== cancellation) return;
      const sourceParagraphs = splitReaderParagraphs(original?.text ?? '');
      const same = sourceParagraphs.length === this.contentParagraphs.length &&
        sourceParagraphs.every((text, index) => text === this.contentParagraphs[index]);
      for (const target of targets) {
        if (!this.reviewEnabled(target.paragraphIndex)) continue;
        let position = target.paragraphIndex;
        if (position !== -1) {
          const text = sourceParagraphs[position - 1];
          if (text === undefined) continue;
          if (!same) {
            const displayIndex = this.contentParagraphs.indexOf(text);
            if (displayIndex < 0 || displayIndex !== this.contentParagraphs.lastIndexOf(text) ||
              sourceParagraphs.indexOf(text) !== sourceParagraphs.lastIndexOf(text)) continue;
            position = displayIndex + 1;
          }
        }
        const previous = byParagraph.get(position);
        if (previous?.legacyUrl) continue;
        byParagraph.set(position, { target: target, countLabel: target.count > 999 ? '999+' : String(target.count),
          available: true });
      }
      this.applyReviewTargets(byParagraph);
    } catch (_) {
      // 正文和旧标记独立于远程评论统计。
    } finally {
      if (this.reviewSummaryCancellation === cancellation) this.reviewSummaryCancellation = null;
    }
  }

  private reviewEnabled(paragraph: number): boolean {
    return paragraph === -1 ? this.readerConfig.showChapterReviews !== false :
      this.readerConfig.showParagraphReviews !== false;
  }

  private hasChapterReviewCard(): boolean {
    const target = this.reviewTargets.get(-1);
    return this.reviewEnabled(-1) && target !== undefined;
  }

  private getReaderReviewPage(target: ReaderReviewEntry, page: number, cursor: string,
    cancellation: SourceRequestCancellation): Promise<BookSourceReviewPage> {
    const source = this.readingSource;
    const book = this.detailBook;
    const chapter = this.currentChapter;
    if (source === null || book === null || chapter === null) {
      return Promise.reject(new BookSourceReviewError('当前书源不可用'));
    }
    const legacy = target.legacyUrl;
    if (legacy) return this.reviewService.getLegacyDetail(cursor || legacy, legacy, source, book, chapter, cancellation);
    return this.reviewService.getDetail(source, book, chapter, target.target, page, cursor, cancellation);
  }

  private loadChapterReviewPreview(): Promise<BookSourceReviewPage | null> | null {
    const target = this.reviewTargets.get(-1);
    if (!this.hasChapterReviewCard() || target === undefined || (!target.available && !target.legacyUrl) ||
      this.chapterReviewFirstPage !== null || this.chapterReviewPreviewStatus.length > 0) return this.chapterReviewPreviewRequest;
    const cancellation = new SourceRequestCancellation();
    this.chapterReviewPreviewCancellation = cancellation;
    this.chapterReviewPreviewStatus = '正在加载章评…';
    this.chapterReviewPreviewRequest = this.fetchChapterReviewPreview(target, cancellation);
    return this.chapterReviewPreviewRequest;
  }

  private rememberChapterReviews(result: BookSourceReviewPage): void {
    this.chapterReviewFirstPage = result;
    this.chapterReviewPreview = result.items.slice().sort((a: BookSourceReviewItem, b: BookSourceReviewItem): number =>
      (b.likes ?? -1) - (a.likes ?? -1)).slice(0, 3);
    this.chapterReviewPreviewStatus = result.items.length === 0 ? '暂无评论' : '';
  }

  private async fetchChapterReviewPreview(target: ReaderReviewEntry,
    cancellation: SourceRequestCancellation): Promise<BookSourceReviewPage | null> {
    const timer = setTimeout(() => cancellation.cancel(), 13000);
    try {
      const result = await this.getReaderReviewPage(target, 1, '', cancellation);
      if (this.chapterReviewPreviewCancellation !== cancellation) return null;
      cancellation.check();
      this.rememberChapterReviews(result);
      return result;
    } catch (_) {
      if (this.chapterReviewPreviewCancellation === cancellation) this.chapterReviewPreviewStatus = '点击查看评论';
      return null;
    } finally {
      clearTimeout(timer);
      if (this.chapterReviewPreviewCancellation === cancellation) {
        this.chapterReviewPreviewCancellation = null;
        this.chapterReviewPreviewRequest = null;
      }
    }
  }

  private applyReviewTargets(targets: Map<number, ReaderReviewEntry>): void {
    const offset = this.readerPagedAnchor;
    this.reviewTargets = new Map<number, ReaderReviewEntry>(targets);
    this.reflowReviewBubbles(offset);
  }

  private reflowReviewBubbles(offset: number): void {
    if (this.currentPage !== 'reader' || this.readerConfig.pageMode !== 1) return;
    this.readerPrepared = null;
    if (offset >= 0 && !this.restoringReaderPosition) {
      this.restorePagedReaderPosition(this.readerPageIndex, this.contentRequestId, -1, offset);
    } else {
      this.rebuildReaderPages();
    }
  }

  private reviewCountLabel(paragraph: number): string {
    return this.reviewTargets.get(paragraph)?.countLabel ?? '';
  }

  private reviewBubbleKey(paragraph: number): string {
    const count = this.readerConfig.showParagraphReviews === false ? '' : this.reviewCountLabel(paragraph);
    if (!count) return '';
    return `${count}:${this.readerConfig.reviewBubbleStyle ?? 0}:${this.readerConfig.reviewBubbleSize ?? 1}`;
  }

  private reviewBubbleLabel(count: string): string {
    if (this.readerConfig.reviewBubbleStyle === 2) return `〔${count}〕`;
    return `\u00A0${count}\u00A0`;
  }

  private reviewBubbleFontSize(): number {
    return REVIEW_BUBBLE_FONT_SIZES[this.readerConfig.reviewBubbleSize ?? 1];
  }

  private reviewPageAdornment(paragraph: number): string {
    if (this.readerConfig.showParagraphReviews === false || !this.reviewTargets.has(paragraph)) return '';
    // The body-font measure is a conservative estimate of the smaller inline span.
    return `\u00A0${this.reviewBubbleLabel(this.reviewCountLabel(paragraph))}`;
  }

  private openSourceReviews(paragraph: number): void {
    if (!this.reviewEnabled(paragraph)) return;
    const target = this.reviewTargets.get(paragraph);
    if (target === undefined) return;
    this.closeSourceReviews();
    this.readerControlsVisible = false;
    this.readerImmersivePanel = '';
    this.openReviewDisplayParagraph = paragraph;
    this.reviewTarget = target;
    void this.loadSourceReviewPage();
  }

  private closeSourceReviews(): void {
    this.reviewDetailRequest++;
    this.reviewCancellation?.cancel();
    this.reviewCancellation = null;
    this.reviewTarget = null;
    this.reviewBusy = false;
    this.reviewError = '';
    this.reviewItems = [];
    this.reviewPage = 0;
    this.reviewNext = '';
    this.reviewCursors.clear();
  }

  private async loadSourceReviewPage(): Promise<void> {
    const target = this.reviewTarget;
    if (target === null || (!target.available && !target.legacyUrl) || this.reviewBusy ||
      (this.reviewPage > 0 && !this.reviewNext) || this.reviewPage >= MAX_BOOK_SOURCE_REVIEW_PAGES) return;
    const generation = ++this.reviewDetailRequest;
    const request = this.contentRequestId;
    const cursor = this.reviewNext;
    const page = this.reviewPage + 1;
    this.reviewBusy = true;
    this.reviewError = '';
    const cancellation = new SourceRequestCancellation();
    this.reviewCancellation = cancellation;
    const timer = setTimeout(() => {
      if (this.reviewCancellation !== cancellation) return;
      cancellation.cancel();
      this.reviewCancellation = null;
      this.reviewDetailRequest++;
      this.reviewError = '评论加载超时，请重试';
      this.reviewBusy = false;
    }, 16000);
    try {
      const firstChapterPage = page === 1 && this.openReviewDisplayParagraph === -1;
      const cached = firstChapterPage ? this.chapterReviewFirstPage ?? await this.chapterReviewPreviewRequest : null;
      if (generation !== this.reviewDetailRequest || request !== this.contentRequestId) return;
      const result = cached ?? await this.getReaderReviewPage(target, page, cursor, cancellation);
      if (generation !== this.reviewDetailRequest || request !== this.contentRequestId || this.currentPage !== 'reader') return;
      if (firstChapterPage && cached === null) this.rememberChapterReviews(result);
      const items = this.reviewItems.slice();
      const known = new Set<string>();
      for (const item of items) if (item.id) known.add(item.id);
      for (const item of result.items) {
        if (item.id && known.has(item.id)) continue;
        if (item.id) known.add(item.id);
        items.push(item);
      }
      this.reviewItems = items;
      if (cursor) this.reviewCursors.add(cursor);
      this.reviewNext = result.nextPageUrl && !this.reviewCursors.has(result.nextPageUrl) ? result.nextPageUrl : '';
      this.reviewPage = page;
    } catch (error) {
      if (generation === this.reviewDetailRequest && request === this.contentRequestId) {
        this.reviewError = error instanceof BookSourceReviewError ? error.message : '评论加载失败，请重试';
      }
    } finally {
      clearTimeout(timer);
      if (this.reviewCancellation === cancellation) this.reviewCancellation = null;
      if (generation === this.reviewDetailRequest) this.reviewBusy = false;
    }
  }

  private async setReviewVisibility(paragraph: number, enabled: boolean): Promise<void> {
    if (enabled === this.reviewEnabled(paragraph)) return;
    const config = copyReaderConfig(this.readerConfig);
    if (paragraph === -1) config.showChapterReviews = enabled;
    else config.showParagraphReviews = enabled;
    if (!(await this.updateReaderConfig(config))) return;
    if (!enabled && paragraph === -1) this.clearChapterReviewPreview();
    if (!enabled && this.reviewTarget !== null && !this.reviewEnabled(this.openReviewDisplayParagraph)) {
      this.closeSourceReviews();
    }
    void this.loadChapterReviewMarkers();
  }

  private async setReviewAppearance(option: string, selection: number): Promise<void> {
    const config = copyReaderConfig(this.readerConfig);
    const offset = this.readerPagedAnchor;
    if (option === 'style') config.reviewBubbleStyle = selection;
    else if (option === 'size') config.reviewBubbleSize = selection;
    else return;
    if (await this.updateReaderConfig(config)) this.reflowReviewBubbles(offset);
  }

  @Builder
  private reviewBubble($$: ReaderReviewBubbleArgs) {
    if ($$.paragraph > 0 && this.readerConfig.showParagraphReviews !== false && this.reviewTargets.has($$.paragraph)) {
      Span('\u00A0').fontSize(this.reviewBubbleFontSize())
      Span(this.reviewBubbleLabel(this.reviewCountLabel($$.paragraph)))
        .fontSize(this.reviewBubbleFontSize())
        .fontWeight(FontWeight.Medium)
        .fontColor(this.readerConfig.reviewBubbleStyle === 0 ? colorOn(this.activeReaderPalette().accent) : this.readerTextColor())
        .textBackgroundStyle({ color: this.readerConfig.reviewBubbleStyle === 0 ? this.activeReaderPalette().accent :
          (this.readerConfig.reviewBubbleStyle === 1 ? this.readerPanelColor() : Color.Transparent),
          radius: this.readerConfig.reviewBubbleStyle === 0 ? 16 : 4 })
        .accessibilityText(`第 ${$$.paragraph} 段，${this.reviewCountLabel($$.paragraph)} 条评论`)
        .onClick(() => { this.openSourceReviews($$.paragraph); })
    }
  }

  @Builder
  private buildReviewSettings() {
    Column({ space: 10 }) {
      this.readerSwitch('段评', this.reviewEnabled(1),
        this.readerConfigReady && !this.readerConfigSaving, (enabled: boolean): void => {
          void this.setReviewVisibility(1, enabled);
        })
      this.readerSwitch('章评', this.reviewEnabled(-1),
        this.readerConfigReady && !this.readerConfigSaving, (enabled: boolean): void => {
          void this.setReviewVisibility(-1, enabled);
        })
      if (this.readerConfig.showParagraphReviews !== false) {
        Row({ space: 8 }) {
          Text('气泡样式').layoutWeight(1).fontColor(this.readerTextColor())
          Select([{ value: '圆角胶囊' }, { value: '圆角方牌' }, { value: '轻量括号' }])
            .attributeModifier(this.optionGlass(true))
            .selected(this.readerConfig.reviewBubbleStyle ?? 0).value(REVIEW_BUBBLE_STYLES[this.readerConfig.reviewBubbleStyle ?? 0])
            .accessibilityText('气泡样式').enabled(this.readerConfigReady && !this.readerConfigSaving)
            .onSelect((index: number) => { this.setReviewAppearance('style', index); })
        }.width('100%')
        Row({ space: 8 }) {
          Text('气泡大小').layoutWeight(1).fontColor(this.readerTextColor())
          Select([{ value: '小' }, { value: '中' }, { value: '大' }])
            .attributeModifier(this.optionGlass(true))
            .selected(this.readerConfig.reviewBubbleSize ?? 1).value(REVIEW_BUBBLE_SIZES[this.readerConfig.reviewBubbleSize ?? 1])
            .accessibilityText('气泡大小').enabled(this.readerConfigReady && !this.readerConfigSaving)
            .onSelect((index: number) => { this.setReviewAppearance('size', index); })
        }.width('100%')
      }
    }.width('100%').padding({ top: 8, bottom: 8 })
  }

  @Builder
  private buildChapterReviewCard() {
    if (this.hasChapterReviewCard()) {
      Button({ type: ButtonType.Normal, buttonStyle: ButtonStyleMode.NORMAL }) {
        Column({ space: 10 }) {
          Row({ space: 8 }) {
            Text('章评').layoutWeight(1).fontSize(17).fontWeight(FontWeight.Medium)
              .fontColor(this.readerTextColor())
            Text('全部评论 ›').fontSize(13).fontColor(this.readerSecondaryTextColor())
          }.width('100%')
          ForEach(this.chapterReviewPreview, (item: BookSourceReviewItem) => {
            Column({ space: 3 }) {
              Text(item.name || '匿名读者').width('100%').fontSize(12).fontWeight(FontWeight.Medium)
                .fontColor(this.readerSecondaryTextColor()).maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
              Text(item.text).width('100%').fontSize(14).lineHeight(20).fontColor(this.readerTextColor())
                .maxLines(2).textOverflow({ overflow: TextOverflow.Ellipsis })
            }.width('100%')
          }, (item: BookSourceReviewItem, index: number): string => `${index}:${item.id}`)
          if (this.chapterReviewPreviewStatus) {
            Text(this.chapterReviewPreviewStatus).width('100%').fontSize(13).fontColor(this.readerSecondaryTextColor())
          }
        }.width('100%').padding({ left: 14, right: 14, top: 12, bottom: 12 })
      }.width('100%').padding(0).margin({ top: 16, bottom: 12 }).stateEffect(false)
        .attributeModifier(this.appControlGlass<ButtonAttribute>(this.readerPanelColor(), 18))
        .accessibilityDescription('查看本章全部评论')
        .onClick(() => this.openSourceReviews(-1))
        .onVisibleAreaChange([0, 0.25], (visible: boolean, ratio: number) => {
          if (visible && ratio >= 0.25) this.loadChapterReviewPreview();
        })
    }
  }

  @Builder
  private buildSourceReviewOverlay() {
    Stack({ alignContent: Alignment.Center }) {
      Column().width('100%').height('100%').backgroundColor('#77000000')
        .accessibilityLevel('no').onClick(() => this.closeSourceReviews())
        .transition(appNoticeTransition(this.reduceAppMotion()))
      Column({ space: 10 }) {
        Row({ space: 8 }) {
          Column({ space: 3 }) {
            Text(this.openReviewDisplayParagraph === -1 ? '本章评论' : `第 ${this.openReviewDisplayParagraph} 段评论`)
              .width('100%').fontSize(20).fontWeight(FontWeight.Medium).fontColor(this.readerMenuPalette().text)
            Text(!this.reviewTarget?.countLabel || this.reviewTarget.countLabel === '评' ? (this.readingSource?.bookSourceName ?? '书源评论') :
              `${this.reviewTarget?.countLabel ?? '0'} 条 · ${this.readingSource?.bookSourceName ?? '书源评论'}`)
              .width('100%').fontSize(12).fontColor(this.readerMenuPalette().secondary).maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
          }.layoutWeight(1)
          Button('关闭').attributeModifier(this.buttonGlass()).constraintSize({ minHeight: 44 })
            .accessibilityText('关闭评论').onClick(() => this.closeSourceReviews())
        }.width('100%')
          Scroll() {
            Column({ space: 14 }) {
              ForEach(this.reviewItems, (item: BookSourceReviewItem) => {
                Column({ space: 6 }) {
                  Row({ space: 9 }) {
                    Stack() {
                      Text((item.name || '读').slice(0, 1)).fontSize(14).fontWeight(FontWeight.Medium)
                        .fontColor(this.readerMenuPalette().secondary)
                      if (item.avatar) {
                        Image(item.avatar).width('100%').height('100%').objectFit(ImageFit.Cover)
                          .accessibilityLevel('no')
                      }
                    }.width(36).height(36).borderRadius(18).clip(true).backgroundColor(this.readerBackgroundColor())
                    Text(item.name || '匿名读者').layoutWeight(1).fontSize(14).fontWeight(FontWeight.Medium)
                      .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis }).fontColor(this.readerMenuPalette().text)
                    if (item.time) Text(item.time).fontSize(12).fontColor(this.readerMenuPalette().secondary)
                  }.width('100%')
                  Text(item.text).width('100%').padding({ left: 45 })
                    .fontSize(15).lineHeight(22).fontColor(this.readerMenuPalette().text).copyOption(CopyOptions.LocalDevice)
                }.width('100%').padding({ bottom: 10 }).border({ width: { bottom: 1 }, color: this.readerBackgroundColor() })
              }, (item: BookSourceReviewItem, index: number) => `${index}:${item.id}`)
              if (this.reviewBusy) {
                Row({ space: 8 }) {
                  LoadingProgress().width(24).height(24)
                  Text('正在加载评论…').fontSize(14).fontColor(this.readerMenuPalette().secondary)
                }.width('100%').justifyContent(FlexAlign.Center).padding(12)
              } else if (this.reviewError) {
                Text(this.reviewError).fontSize(14).fontColor(this.readerMenuPalette().text)
                Button('重试').attributeModifier(this.buttonGlass()).constraintSize({ minHeight: 44 })
                  .onClick(() => { this.loadSourceReviewPage(); })
              } else if (this.reviewNext) {
                Button('加载更多评论').attributeModifier(this.buttonGlass()).constraintSize({ minHeight: 44 })
                  .onClick(() => { this.loadSourceReviewPage(); })
              } else if (this.reviewTarget?.available === false && !this.reviewTarget?.legacyUrl) {
                Text('此书源只提供评论数量').fontSize(14).fontColor(this.readerMenuPalette().secondary).padding(14)
              } else if (this.reviewItems.length === 0) {
                Text('暂无评论').fontSize(14).fontColor(this.readerMenuPalette().secondary).padding(14)
              }
            }.width('100%')
          }.width('100%').layoutWeight(1).align(Alignment.Top)
            .attributeModifier(new AppScrollBar<ScrollAttribute>(this.useDarkAppearance())).padding({ right: APP_SCROLL_BAR_GUTTER })
            .onReachEnd(() => {
              if (this.reviewNext && !this.reviewError) void this.loadSourceReviewPage();
            })
      }.width('92%').height(this.hoverMode() ? this.sheetMaxHeight() : '76%')
        .constraintSize({ maxWidth: appPanelMaxWidth(this.availableWidth), minHeight: 200 })
        .padding({ top: 14, left: 16, right: 16, bottom: 12 })
        .backgroundColor(this.readerMenuPalette().panel).borderRadius(24).clip(true)
        .hitTestBehavior(HitTestMode.Default)
        .transition(this.appDialogTransition())
    }.width('100%').height('100%').zIndex(30).hitTestBehavior(HitTestMode.Default)
  }

  @Builder
  private buildChapterSearch() {
    Column({ space: 12 }) {
      this.buildPageBackHeader('章内搜索', this.readerMenuPalette().title ?? this.readerMenuPalette().text, this.readerPanelColor(),
        () => { this.chapterSearchVisible = false; }, -1, this.readerMenuPalette().icon ?? '')
      Row({ space: 8 }) {
        TextInput({ text: this.chapterSearchQuery, placeholder: '输入本章关键词' }).layoutWeight(1)
          .maxLength(120).enterKeyType(EnterKeyType.Search)
          .onChange((value: string) => {
            this.chapterSearchQuery = value;
            this.chapterSearchResult = null;
            this.chapterSearchHit = null;
          })
          .onSubmit(() => { this.chapterSearchResult = searchReaderChapter(this.contentParagraphs, this.chapterSearchQuery); })
        Button('查找').attributeModifier(this.buttonGlass()).enabled(this.chapterSearchQuery.trim().length > 0).onClick(() => {
          this.chapterSearchResult = searchReaderChapter(this.contentParagraphs, this.chapterSearchQuery);
        })
      }.width('100%')
      if (this.chapterSearchResult !== null) {
        Text(this.chapterSearchResult.hits.length === 0 ? '本章没有匹配结果' :
          this.chapterSearchResult.truncated ? `显示前 ${this.chapterSearchResult.hits.length} 条匹配` :
            `${this.chapterSearchResult.hits.length} 条匹配`)
          .width('100%').fontSize(13).fontColor(this.readerMenuPalette().secondary)
        List({ space: 8 }) {
          ForEach(this.chapterSearchResult.hits, (hit: ChapterSearchHit) => {
            ListItem() {
              Text() {
                this.chapterSearchSpans({ parts: [hit.before, hit.match, hit.after] })
              }.width('100%').fontSize(15).lineHeight(23).fontColor(this.readerMenuPalette().text)
                .padding(12).borderRadius(12).backgroundColor(this.readerPanelColor())
                .accessibilityRole(AccessibilityRoleType.BUTTON).onClick(() => this.jumpToChapterSearchHit(hit))
            }
          }, (hit: ChapterSearchHit) => hit.offset.toString())
        }.width('100%').layoutWeight(1)
          .attributeModifier(new AppScrollBar<ListAttribute>(this.useDarkAppearance())).padding({ right: APP_SCROLL_BAR_GUTTER })
      } else {
        Blank()
      }
    }.width('100%').height('100%').padding({ left: 18, right: 18, top: this.mainPageTopPadding(), bottom: 18 + this.pageGestureInset() })
      .backgroundColor(this.readerBackgroundColor()).hitTestBehavior(HitTestMode.Default).zIndex(8)
      .transition(this.routeTransition('reader'))
  }

  private bookmarkStore(): ReaderBookmarkStore {
    return new ReaderBookmarkStore(this.getUIContext().getHostContext() as common.UIAbilityContext);
  }

  private async openBookmarks(create: boolean = false): Promise<void> {
    if (this.contentLoading || this.chapterMedia !== null || this.contentParagraphs.length === 0) return;
    this.bookmarksVisible = true;
    this.bookmarkError = '';
    this.bookmarkDraft = null;
    if (this.bookmarksBusy) return;
    if (this.bookmarksReady) {
      if (create) this.beginBookmark();
      return;
    }
    this.bookmarksBusy = true;
    try {
      this.readerBookmarks = await this.bookmarkStore().load();
      this.bookmarksReady = true;
      if (create && this.bookmarksVisible) this.beginBookmark();
    } catch (_) {
      this.bookmarkError = '无法读取本机书签，请关闭后重试';
    } finally {
      this.bookmarksBusy = false;
    }
  }

  private closeBookmarks(): void {
    if (this.bookmarksBusy) return;
    if (this.bookmarkDraft !== null) {
      this.bookmarkDraft = null;
      this.bookmarkError = '';
      return;
    }
    this.bookmarksVisible = false;
  }

  private currentBookmarkOffset(scrollTop?: number): number {
    let offset = this.readerPages[this.readerPageIndex]?.startOffset ?? 0;
    if (this.readerConfig.pageMode === 0) {
      const top = scrollTop ?? this.readerScroller.currentOffset().yOffset;
      offset = 0;
      let runningOffset = 0;
      for (let index = 0; index < this.contentParagraphs.length; index++) {
        const paragraphTop = this.paragraphTops.get(index);
        if (paragraphTop !== undefined && paragraphTop > top + 0.5) break;
        offset = runningOffset;
        runningOffset += this.contentParagraphs[index].length;
      }
    }
    return offset;
  }

  private readerScrollTextAnchor(top: number): number {
    const start = this.currentBookmarkOffset(top);
    const index = paragraphForReaderOffset(this.contentParagraphs, start);
    const paragraph = this.contentParagraphs[index];
    const paragraphTop = this.paragraphTops.get(index);
    if (paragraph === undefined || paragraphTop === undefined || this.readerViewportWidth <= 0) return start;
    const remainingLines = Math.floor((top - paragraphTop) / this.readerLineHeight());
    if (remainingLines <= 0) return start;
    let offset = 0;
    const lines = this.readerLinesForWidth(this.readerViewportWidth);
    for (let line = 0; line < remainingLines; line++) {
      const end = lines.end(paragraph, offset);
      if (end <= offset || end >= paragraph.length) break;
      offset = end;
    }
    return start + offset;
  }

  private readerScrollAnchorTop(anchor: number): number | undefined {
    const index = paragraphForReaderOffset(this.contentParagraphs, anchor);
    const top = this.paragraphTops.get(index);
    const paragraph = this.contentParagraphs[index];
    const target = anchor - (this.paragraphOffsets[index] ?? 0);
    if (top === undefined || paragraph === undefined || target <= 0 || this.readerViewportWidth <= 0) return top;
    const lines = this.readerLinesForWidth(this.readerViewportWidth);
    let offset = 0;
    let count = 0;
    while (offset < target && offset < paragraph.length) {
      const end = lines.end(paragraph, offset);
      if (end <= offset || end > target || end >= paragraph.length) break;
      offset = end;
      count++;
    }
    return top + count * this.readerLineHeight();
  }

  private beginBookmark(): void {
    const book = this.detailBook;
    const chapter = this.currentChapter;
    if (book === null || chapter === null || !this.bookmarksReady) return;
    const offset = this.currentBookmarkOffset();
    const time = Date.now();
    this.bookmarkDraft = {
      id: `${time}-${++this.bookmarkSequence}`, origin: book.origin, bookUrl: book.bookUrl,
      chapterUrl: chapter.url, chapterTitle: chapter.title, chapterIndex: chapter.index, offset: offset,
      excerpt: bookmarkExcerpt(this.contentParagraphs.join(''), offset), note: '', createdAt: time
    };
    this.bookmarkNote = '';
    this.bookmarkError = '';
  }

  private editBookmark(bookmark: ReaderBookmark): void {
    this.bookmarkDraft = bookmark;
    this.bookmarkNote = bookmark.note;
    this.bookmarkError = '';
  }

  private saveBookmarkDraft(): void {
    const draft = this.bookmarkDraft;
    if (draft === null) return;
    const updated: ReaderBookmark = {
      id: draft.id, origin: draft.origin, bookUrl: draft.bookUrl, chapterUrl: draft.chapterUrl,
      chapterTitle: draft.chapterTitle, chapterIndex: draft.chapterIndex, offset: draft.offset,
      excerpt: draft.excerpt, note: this.bookmarkNote.trim(), createdAt: draft.createdAt
    };
    this.writeBookmarks([updated].concat(this.readerBookmarks.filter((item: ReaderBookmark) => item.id !== draft.id)));
  }

  private async writeBookmarks(items: ReaderBookmark[]): Promise<void> {
    if (!this.bookmarksReady || this.bookmarksBusy) return;
    this.bookmarksBusy = true;
    this.bookmarkError = '';
    try {
      await this.bookmarkStore().save(items);
      this.readerBookmarks = items;
      this.bookmarkDraft = null;
    } catch (_) {
      this.bookmarkError = '书签未保存，请重试';
    } finally {
      this.bookmarksBusy = false;
    }
  }

  private deleteBookmark(bookmark: ReaderBookmark): void {
    this.getUIContext().showAlertDialog({ title: '删除书签', message: bookmark.chapterTitle,
      primaryButton: { value: '取消', action: () => {} },
      secondaryButton: { value: '删除', action: () => {
        this.writeBookmarks(this.readerBookmarks.filter((item: ReaderBookmark) => item.id !== bookmark.id));
      } } });
  }

  private readBookmark(bookmark: ReaderBookmark): void {
    const chapter = bookmarkChapter(bookmark, this.chapters);
    if (chapter === null) {
      this.bookmarkError = '当前目录中找不到此书签的章节';
      return;
    }
    this.bookmarksVisible = false;
    this.readerControlsVisible = false;
    this.readerImmersivePanel = '';
    if (this.currentChapter?.index === chapter.index && this.currentChapter?.url === chapter.url) {
      this.restoreBookmark(bookmark, this.contentRequestId);
    } else {
      this.openChapter(chapter, false, null, bookmark);
    }
  }

  private restoreBookmark(bookmark: ReaderBookmark, requestId: number): void {
    const text = this.contentParagraphs.join('');
    const offset = bookmarkOffset(bookmark, text);
    if (this.readerConfig.pageMode === 1) {
      this.restorePagedReaderPosition(0, requestId, -1, offset);
    } else {
      this.restoreReaderPosition(0, requestId, offset / Math.max(1, text.length), offset);
    }
  }

  @Builder
  private buildBookmarks() {
    Column({ space: 12 }) {
      Row({ space: 12 }) {
        RoundBackButton({ arrowColor: this.readerMenuPalette().icon ?? this.readerMenuPalette().text, circleColor: this.readerPanelColor(),
          available: !this.bookmarksBusy, reduceMotion: this.systemReduceMotion || this.readerConfig.reduceMotion,
          action: (): void => this.closeBookmarks() })
        Blank()
        if (this.bookmarkDraft === null) {
          Button('添加书签').attributeModifier(this.buttonGlass()).enabled(this.bookmarksReady && !this.bookmarksBusy).onClick(() => this.beginBookmark())
        }
      }.width('100%')
      Text(this.bookmarkDraft === null ? '本书书签' : '书签备注').width('100%').fontSize(25)
        .fontWeight(FontWeight.Medium).fontColor(this.readerMenuPalette().text)
      if (this.bookmarkError) Text(this.bookmarkError).fontSize(13).fontColor('#FFC23B30').width('100%')
      if (this.bookmarkDraft !== null) {
        Text(this.bookmarkDraft.chapterTitle).fontColor(this.readerMenuPalette().text).width('100%')
        Text(this.bookmarkDraft.excerpt).fontSize(14).fontColor(this.readerMenuPalette().secondary).width('100%')
        TextArea({ text: this.bookmarkNote, placeholder: '备注（选填）' }).barState(BarState.Off).maxLength(240).height(96)
          .enabled(!this.bookmarksBusy).onChange((value: string) => { this.bookmarkNote = value; })
        Button('保存书签').attributeModifier(this.buttonGlass()).enabled(!this.bookmarksBusy).onClick(() => this.saveBookmarkDraft())
      } else if (this.detailBook !== null) {
        List({ space: 10 }) {
          ForEach(bookmarksForBook(this.readerBookmarks, this.detailBook), (bookmark: ReaderBookmark) => {
            ListItem() {
              Column({ space: 8 }) {
                Button(bookmark.chapterTitle, { buttonStyle: ButtonStyleMode.TEXTUAL })
                  .width('100%').enabled(!this.bookmarksBusy).onClick(() => this.readBookmark(bookmark))
                Text(bookmark.excerpt).width('100%').fontSize(14).maxLines(3)
                  .fontColor(this.readerMenuPalette().secondary).onClick(() => {
                    if (!this.bookmarksBusy) this.readBookmark(bookmark);
                  })
                if (bookmark.note) Text(bookmark.note).width('100%').fontSize(14).fontColor(this.readerMenuPalette().text)
                Row({ space: 8 }) {
                  Button('编辑备注', { buttonStyle: ButtonStyleMode.TEXTUAL }).enabled(!this.bookmarksBusy)
                    .onClick(() => this.editBookmark(bookmark))
                  Button('删除', { buttonStyle: ButtonStyleMode.TEXTUAL }).enabled(!this.bookmarksBusy)
                    .onClick(() => this.deleteBookmark(bookmark))
                }.width('100%').justifyContent(FlexAlign.End)
              }.width('100%').padding(12).borderRadius(14).backgroundColor(this.readerPanelColor())
            }
          }, (bookmark: ReaderBookmark) => bookmark.id)
        }.width('100%').layoutWeight(1)
          .attributeModifier(new AppScrollBar<ListAttribute>(this.useDarkAppearance())).padding({ right: APP_SCROLL_BAR_GUTTER })
        if (this.bookmarksBusy) {
          LoadingProgress().width(28).height(28)
        } else if (this.bookmarksReady && bookmarksForBook(this.readerBookmarks, this.detailBook).length === 0) {
          Text('本书还没有书签').fontSize(14).fontColor(this.readerMenuPalette().secondary)
        }
      }
    }.width('100%').height('100%').padding({ left: 18, right: 18, top: this.mainPageTopPadding(), bottom: 18 + this.pageGestureInset() })
      .backgroundColor(this.readerBackgroundColor()).hitTestBehavior(HitTestMode.Default).zIndex(8)
      .transition(this.routeTransition('reader'))
  }

  /** 从当前章附近打开目录，点选章节后回到正文。 */
  @Builder
  private buildImmersiveTocPanel() {
    List({ scroller: this.readerTocScroller, space: 6, initialIndex: this.readerTocFirstVisible }) {
      LazyForEach(this.readerCatalog, (chapter: BookChapter) => {
        ListItem() { this.buildImmersiveTocEntry(chapter) }
      }, (chapter: BookChapter): string => `${chapter.index}:${chapter.url}:${chapter.title}`)
    }
    .width('100%')
    .layoutWeight(1)
    .cachedCount(2)
      .attributeModifier(new AppScrollBar<ListAttribute>(this.useDarkAppearance())).padding({ right: APP_SCROLL_BAR_GUTTER })
    .onDidScroll((delta: number, state: ScrollState) => this.trackAdaptiveScroll('reader', 'reader-toc', delta, state))
    .onScrollIndex((first: number) => this.updateReaderTocLayoutIndex(first))
    .onScrollStop(() => {
      this.trackAdaptiveScroll('reader', 'reader-toc', 0, ScrollState.Idle);
      this.commitReaderTocScroll();
    })
  }

  @Builder
  private buildImmersiveTocEntry(chapter: BookChapter) {
    Row({ space: 8 }) {
      Text(`${chapter.index + 1}`)
        .width(38)
        .fontSize(12)
        .fontColor(accentForeground(this.readerAccentColor()))
      Text(chapter.title)
        .layoutWeight(1)
        .maxLines(2)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
        .fontSize(14)
        .fontColor(this.readerMenuPalette().text)
      this.buildChapterCacheStatus(chapter, true)
    }
    .width('100%')
    .constraintSize({ minHeight: 44 })
    .padding(10)
    .borderRadius(8)
    // 目录与排版/设置/朗读面板一致：行本身透明，露出统一玻璃背景，仅当前章用强调色底标出。
    .backgroundColor(this.currentChapter !== null && this.currentChapter.index === chapter.index ?
      colorWithAlpha(this.readerAccentColor(), 0.16) : Color.Transparent)
    .accessibilitySelected(this.currentChapter?.index === chapter.index)
    .onClick(() => {
      if (chapter.isVolume || (this.readerContentPending() && this.readerContentFailure().length === 0)) return;
      this.readerImmersivePanel = '';
      this.readerControlsVisible = false;
      this.openChapter(chapter);
    })
  }

  @Builder
  private buildStandardReaderPage() {
    Stack({ alignContent: Alignment.Bottom }) {
      this.buildStandardReaderBody()
      if (this.readerTapZoneDraft !== null) this.buildReaderTapZoneGrid()
      if (this.readerControlsVisible) this.buildReaderFloatingControls()
    }
    .width('100%')
    .height('100%')
  }

  @Builder
  private buildReaderBackground() {
    Column().width('100%').height('100%').backgroundColor(this.videoFullscreen ? Color.Black : this.readerBackgroundColor())
      .hitTestBehavior(HitTestMode.None)
      .expandSafeArea([SafeAreaType.SYSTEM, SafeAreaType.CUTOUT],
        [SafeAreaEdge.TOP, SafeAreaEdge.BOTTOM, SafeAreaEdge.START, SafeAreaEdge.END])
    if (!this.videoFullscreen && this.readerWallpaper().length > 0) {
      Image(this.readerWallpaper())
        .width('100%').height('100%').objectFit(ImageFit.Cover)
        .opacity(this.usingImportedReaderTheme() ? (this.readerConfig.importedTheme?.opacity ?? 1) : 0.28).draggable(false).focusable(false).accessibilityLevel('no')
        .hitTestBehavior(HitTestMode.None)
        .expandSafeArea([SafeAreaType.SYSTEM, SafeAreaType.CUTOUT],
          [SafeAreaEdge.TOP, SafeAreaEdge.BOTTOM, SafeAreaEdge.START, SafeAreaEdge.END])
    }
  }

  /** 章节由文本块和图片/音视频块组成。 */
  private readerMixedChapter(): boolean {
    return this.chapterMedia !== null && this.chapterMedia.kind === 'mixed';
  }

  private readerTextBodyAvailable(): boolean {
    if (this.chapterMedia?.kind === 'mixed') {
      return this.chapterMedia.blocks.some((block: ChapterBlock): boolean =>
        block.kind === 'text' && (block.text ?? '').trim().length > 0);
    }
    for (let index = 0; index < this.contentParagraphs.length; index++) {
      if (this.contentParagraphs[index].trim().length > 0) return true;
    }
    return false;
  }

  /** 混排章节中除文本外的媒体，按原块顺序展示入口。 */
  private readerMediaEntries(): ReaderMediaEntry[] {
    const entries: ReaderMediaEntry[] = [];
    const media = this.chapterMedia;
    if (media === null || media.kind !== 'mixed') return entries;
    let images = 0;
    for (let index = 0; index < media.blocks.length; index++) {
      const kind = media.blocks[index].kind;
      if (kind === 'text') continue;
      let label = kind === 'audio' ? '音频' : '视频';
      if (kind === 'image') {
        images += 1;
        label = `图片 ${images}`;
      }
      entries.push({ index: index, label: label, key: `${index}` });
    }
    return entries;
  }

  private usesNativeReaderFooter(): boolean {
    return this.currentPage === 'reader' && !this.readerMediaKind &&
      (this.chapterMedia === null || this.readerMixedChapter());
  }

  /** 图片/视频等纯媒体阅读器只保留沉浸画面，文字类章节与小说阅读器共用页眉页脚。 */
  private readerMediaShowsBands(): boolean {
    if (this.currentPage !== 'reader' || this.videoFullscreen) return false;
    if (this.visualChapter !== null && this.visualChapter.kind === 'image') return false;
    if (this.readerMediaKind === 'video' || this.readerMediaKind === 'audio') return false;
    return this.readerMixedChapter() || (this.detailBook !== null && WebBookStore.isWebBook(this.detailBook));
  }

  private readerBodyFooterGap(): number {
    return Math.max(4, this.pageGestureInset() - readerFooterOffset(this.readerConfig) + 4);
  }

  private readerToolbarBottomPadding(): number {
    return Math.max(16, this.pageGestureInset() + 8);
  }

  /** 单一 @Watch 入口：既同步阅读器窗口样式，也在离开在线搜书时停发后续书源请求。 */
  private onCurrentPageChanged(): void {
    this.resetMainNavigationScroll();
    if (appMainIndex(this.currentPage) < 0) this.mainSwipeTarget = '';
    this.cancelBookCatalogRefresh();
    this.bookTagsEditing = false;
    this.bookCatalogRefreshError = '';
    if (this.currentPage !== 'shelf' && (this.shelfActionBook || this.shelfSelectingBooks)) {
      this.shelfActionBook = null;
      this.closeShelfSelection();
    }
    if (this.currentPage !== 'reader') {
      this.clearReaderLoadTimers();
      this.readerFingerDown = false;
      this.cancelReaderPageWork();
      if (this.readerDetailOpen) this.closeReaderBookDetail();
    }
    this.clearScrollingFrost();
    this.scrollFrameRate.stop();
    this.syncReaderWindow();
    if (this.currentPage !== 'reader' && this.readerDownloadOpen) this.closeReaderDownloads();
    if (this.currentPage !== 'search') this.pauseSearchForPower();
    if (this.currentPage === 'shelf') void this.fillImportedBookDetails();
    if (this.currentPage !== 'shelf' && this.shelfRefreshNotice.length > 0) this.clearShelfRefreshNotice();
  }

  /**
   * 离开在线搜书或退到后台后不再排队请求后续书源：手机射频与解析是阅读类应用的主要耗电来源，
   * 已收到的结果与游标保留，回到本页可继续「加载更多」。
   */
  private pauseSearchForPower(): void {
    this.cancelPendingOnlineBookSearch();
    if (!this.searching || this.searchStopRequested) return;
    this.searchStopRequested = true;
    this.status = '已暂停后续书源，回到在线搜书可继续';
  }

  private syncReaderWindow(property?: string | boolean): void {
    if (appMainIndex(this.currentPage) >= 0) this.lastMainPage = this.currentPage;
    if (this.readerWindow === undefined) return;
    const config = this.readerConfig;
    const reading = property !== false && this.currentPage === 'reader' && this.appPageVisible;
    const videoFullscreen = reading && this.videoFullscreen;
    const keepAwake = this.readerShouldKeepAwake(reading && !videoFullscreen ? readerScreenTimeout(config) : 0);
    const brightness = this.readerBrightnessPreview ??
      (config.followSystemBrightness === false ? config.screenBrightness ?? DEFAULT_READER_BRIGHTNESS : undefined);
    this.readerWindow.update(this.appearanceContext(), reading,
      videoFullscreen ? (this.videoControlsLocked || this.videoFollowRotation ? 3 : 2) : config.screenOrientation ?? 0,
      videoFullscreen || keepAwake, videoFullscreen || config.hideStatusBar === true,
      videoFullscreen || config.hideNavigationBar === true, videoFullscreen ? '#FF000000' : this.readerBackgroundColor(),
      videoFullscreen, property === 'rotation', brightness === undefined ? -1 : brightness / 100).catch(() => {
        if (this.currentPage === 'reader' && this.appPageVisible) this.showOperationNotice('当前窗口无法应用部分屏幕设置');
      });
  }

  private readerShouldKeepAwake(minutes: number): boolean {
    if (this.readerScreenMinutes !== minutes) {
      if (this.readerScreenTimer >= 0) clearTimeout(this.readerScreenTimer);
      this.readerScreenTimer = -1;
      this.readerScreenMinutes = minutes;
      this.readerScreenActivity = Date.now();
    }
    if (minutes <= 0) return minutes < 0;
    const remaining = minutes * 60_000 - (Date.now() - this.readerScreenActivity);
    if (remaining <= 0) return false;
    if (this.readerScreenTimer < 0) {
      this.readerScreenTimer = setTimeout(() => {
        this.readerScreenTimer = -1;
        this.syncReaderWindow();
      }, remaining);
    }
    return true;
  }

  private recordReaderScreenActivity(): void {
    if (this.readerScreenMinutes <= 0) return;
    this.readerScreenActivity = Date.now();
    if (this.readerScreenTimer < 0) this.syncReaderWindow();
  }

  private refreshReaderSystemBrightness(): void {
    try {
      const stored = settings.getValueSync(this.appearanceContext(), settings.display.SCREEN_BRIGHTNESS_STATUS, '');
      const level = Number(stored);
      this.readerSystemBrightness = stored.trim().length > 0 && level >= 0 && level <= 255 ?
        Math.max(1, Math.round(level * 100 / 255)) : undefined;
    } catch (_) {
      this.readerSystemBrightness = undefined;
    }
  }

  private readerBrightnessValue(): number {
    return this.readerBrightnessPreview ??
      (this.readerConfig.followSystemBrightness !== false ? this.readerSystemBrightness : undefined) ??
      this.readerConfig.screenBrightness ?? DEFAULT_READER_BRIGHTNESS;
  }

  private cancelReaderBrightnessPreview(): void {
    if (this.readerBrightnessTimer >= 0) clearTimeout(this.readerBrightnessTimer);
    this.readerBrightnessTimer = -1;
    this.readerBrightnessPreview = undefined;
  }

  private changeReaderBrightness(percent: number, mode: SliderChangeMode): void {
    if (!this.readerConfigReady || this.readerConfigSaving || mode === SliderChangeMode.Begin) return;
    if (this.readerBrightnessPreview === undefined && percent === this.readerBrightnessValue()) return;
    if (mode === SliderChangeMode.Moving) {
      this.readerBrightnessPreview = percent;
      if (this.readerBrightnessTimer < 0) {
        this.readerBrightnessTimer = setTimeout(() => {
          this.readerBrightnessTimer = -1;
          this.syncReaderWindow();
        }, 80);
      }
      return;
    }
    this.cancelReaderBrightnessPreview();
    const config = copyReaderConfig(this.readerConfig);
    config.followSystemBrightness = false;
    config.screenBrightness = percent;
    void this.updateReaderConfig(config);
    this.syncReaderWindow();
  }

  private setReaderSystemBrightness(follow: boolean): void {
    if (!this.readerConfigReady || this.readerConfigSaving) return;
    const config = copyReaderConfig(this.readerConfig);
    config.screenBrightness = this.readerBrightnessValue();
    config.followSystemBrightness = follow;
    this.cancelReaderBrightnessPreview();
    if (follow) this.refreshReaderSystemBrightness();
    void this.updateReaderConfig(config);
  }

  private resumeReaderFromPanel(): void {
    this.currentPage = 'reader';
    if (this.mixedScrollIsVisible()) {
      this.restoreMixedScrollFromBook();
      return;
    }
    if (this.currentChapter === null || this.chapterMedia !== null) return;
    const saved = this.savedReaderTextPosition(this.detailBook, this.readerConfig.pageMode);
    if (this.readerConfig.pageMode === 0) this.restoreReaderPosition(saved.position, this.contentRequestId, -1, saved.textOffset);
    else this.restorePagedReaderPosition(saved.position, this.contentRequestId, -1, saved.textOffset);
  }

  private async finishReaderSourceLogin(): Promise<void> {
    this.sourceLoginBusy = true;
    try {
      await this.syncWebLoginCookie();
    } finally {
      this.resetSourceVerification();
      this.sourceLoginBusy = false;
      this.sourceLoginFromReader = false;
      this.resumeReaderFromPanel();
    }
  }

  private async openReaderSourceLogin(): Promise<void> {
    const source = this.readingSource;
    if (source === null || this.sourceLoginBusy || this.sourceSaving || this.sourceImporting ||
      this.sourceVerificationActive) return;
    await this.saveCurrentReadingPosition();
    if (this.currentPage !== 'reader' || this.readingSource !== source) return;
    this.sourceLoginFromReader = true;
    this.openSourceLogin(source);
  }

  private showOperationNotice(message: string): void {
    if (!message) return;
    try {
      this.getUIContext().getPromptAction().showToast({ message: message, duration: 2500 });
    } catch (_) {
      // The operation may finish after the window has closed.
    }
  }

  private canRefreshReaderChapter(): boolean {
    const book = this.detailBook;
    return book !== null && this.currentChapter !== null && !this.contentLoading && !this.readerRefreshing &&
      (this.isLocalBook(book) || (this.jsReady && this.readingSource !== null));
  }

  private async refreshReaderChapter(): Promise<void> {
    const book = this.detailBook;
    const chapter = this.currentChapter;
    const source = this.readingSource;
    if (book === null || chapter === null || !this.canRefreshReaderChapter()) return;
    if (this.isLocalBook(book)) {
      await this.openChapter(chapter);
      return;
    }
    if (source === null) return;
    const request = this.contentRequestId;
    this.readerRefreshing = true;
    try {
      const content = await this.contentService.getChapterContent(source, copyBook(book), chapter,
        this.chapters, undefined, true, false, true);
      if (this.currentPage !== 'reader' || this.contentRequestId !== request) return;
      await this.openChapter(chapter, false, content);
      this.showOperationNotice('已刷新当前章节');
    } catch (_) {
      if (this.currentPage === 'reader' && this.contentRequestId === request) this.showOperationNotice('刷新失败，已保留当前正文');
    } finally {
      this.readerRefreshing = false;
    }
  }

  private readerChapterPercent(): number {
    if (this.isEpubReader()) return this.epubPercent;
    if (this.chapterMedia !== null) return 0;
    if (this.readerConfig.pageMode === 1) {
      if (this.readerPageTotal > 0) return readerProgressPercent(this.readerPageIndex + 1, this.readerPageTotal);
      const offset = this.readerPages[this.readerPageIndex + 1]?.startOffset ?? this.readerPrepared?.cursor.endOffset ?? 0;
      return 100 * this.readerTextFraction(offset);
    }
    const extent = this.readerContentHeight - this.readerViewportHeight;
    if (extent <= 0 && this.readerContentHeight > 0 && this.readerViewportHeight > 0) return 100;
    return readerProgressPercent(this.readerScrollOffset, extent);
  }

  private readerToolbarDark(): boolean {
    return colorOn(this.readerBackgroundColor()) === '#FFFFFFFF';
  }

  @Builder
  private buildReaderQuickActions() {
    Row({ space: 8 }) {
      ReaderActionButton({ icon: 'back', label: this.isMixedChapterGallery() ? '返回正文' :
        this.readerBackTarget() === 'browser' ? '返回网页' : this.readerBackTarget() === 'detail' ? '返回详情' : '返回书架',
        dark: this.readerToolbarDark(), palette: this.readerControlPalette(), action: (): void => {
          if (this.isMixedChapterGallery()) this.returnToMixedChapter();
          else this.leaveReaderPage(this.readerBackTarget());
        } })
      this.buildBookDownloadButton()
      ReaderActionButton({ icon: 'bookmark', label: '查看书签', dark: this.readerToolbarDark(), palette: this.readerControlPalette(),
        available: this.contentParagraphs.length > 0, action: (): void => { this.openBookmarks(); } })
      ReaderActionButton({ icon: 'login', label: '书源登录', dark: this.readerToolbarDark(), palette: this.readerControlPalette(),
        available: this.readingSource !== null, action: (): void => { this.openReaderSourceLogin(); } })
      if (this.chapterMedia !== null) {
        Button('收起菜单', { buttonStyle: ButtonStyleMode.NORMAL }).fontSize(13).constraintSize({ minHeight: 44 })
          .fontColor(this.readerControlPalette()?.text ?? readerControlInk(this.readerToolbarDark(), true)).backgroundColor(Color.Transparent)
          .onClick(() => this.onReaderCenterTap())
      }
    }.justifyContent(FlexAlign.SpaceEvenly).width('100%').constraintSize({ maxWidth: 640 - 2 * contentInset(this.availableWidth) })
      .padding(4).attributeModifier(new ReaderToolbarGlass(this.readerToolbarDark(), this.readerControlPalette()?.panel ?? ''))
      .onClick(() => {})
  }

  @Builder
  private buildReaderFloatingControls() {
    if (this.readerTapZoneDraft === null) {
      Column().width('100%').height('100%').zIndex(2).hitTestBehavior(HitTestMode.Block)
        .accessibilityLevel('no').onClick(() => this.dismissReaderControls())
      if (!this.readerDownloadOpen && this.readerImmersivePanel.length === 0) {
        Row() { this.buildReaderQuickActions() }
          .width('100%').padding({ left: contentInset(this.availableWidth), right: contentInset(this.availableWidth) })
          .justifyContent(FlexAlign.Center).position({ x: 0, y: this.pageTopInset + this.pageLayoutTopInset() }).zIndex(3)
          .transition(this.readerToolbarTransition(-10))
      }
      if (!this.readerDownloadOpen) this.buildScrollingReaderControls()
    }
  }

  /** 混合章节按原始顺序内联排版：文字紧跟图片与音视频，不额外拆页。 */
  private readerMixedBlocks(): ReaderMixedItem[] {
    const items: ReaderMixedItem[] = [];
    const media = this.chapterMedia;
    if (media === null || media.kind !== 'mixed') return items;
    let textIndex = 0;
    for (let index = 0; index < media.blocks.length; index++) {
      const block: ChapterBlock = media.blocks[index];
      const url: string = block.url ?? '';
      if (block.kind === 'text') {
        const text: string = (block.text ?? '').trim();
        if (text.length === 0) continue;
        items.push({ key: `${index}:t`, kind: 'text', text: text, url: '', index: index, paragraph: textIndex });
        textIndex += 1;
        continue;
      }
      const address: string = sourceRequestAddress(url);
      if (address.length === 0) continue;
      items.push({ key: `${index}:${block.kind}`, kind: block.kind, text: '', url: address,
        index: index, paragraph: textIndex });
    }
    return items;
  }

  @Builder
  private buildMixedMediaRow(item: ReaderMixedItem) {
    Row({ space: 12 }) {
      Text(item.kind === 'audio' ? '音频' : '视频')
        .fontSize(13).fontColor(this.readerSecondaryTextColor())
        .padding({ left: 10, right: 10, top: 4, bottom: 4 })
        .borderRadius(8).backgroundColor(this.readerSecondaryTextColor() === this.readerTextColor() ?
          '#1F000000' : '#14000000')
      Button(item.kind === 'audio' ? '播放音频' : '播放视频', { buttonStyle: ButtonStyleMode.NORMAL })
        .attributeModifier(this.actionGlass()).fontSize(13)
        .constraintSize({ minHeight: 36 }).fontColor(this.readerTextColor())
        .onClick(() => { this.openMediaBlock(item.index); })
      Blank()
    }.width('100%').margin({ bottom: this.readerConfig.paragraphSpacing })
  }

  @Builder
  private buildMixedScrollingReader() {
    Scroll(this.readerScroller) {
      Column() {
        this.buildChapterOpening({ gap: readerChapterGap(this.readerConfig.chapterTitleGapLines ?? 5, this.readerLineHeight()) })
        ForEach(this.readerMixedBlocks(), (item: ReaderMixedItem) => {
          Column() {
            if (item.kind === 'text') {
              Text(item.text)
                .width('100%')
                .fontSize(`${this.readerConfig.fontSize}vp`)
                .textAlign(this.readerConfig.justifyText === true ? TextAlign.JUSTIFY : TextAlign.Start)
                .copyOption(this.readerConfig.selectText === false ? CopyOptions.None : CopyOptions.LocalDevice)
                .fontFamily(this.resolvedReaderFont())
                .fontWeight(this.readerFontWeight())
                .letterSpacing(this.readerConfig.letterSpacing)
                .lineHeight(this.readerLineHeight())
                .fontColor(this.readerTextColor())
                .margin({ bottom: this.readerConfig.paragraphSpacing })
            } else if (item.kind === 'image') {
              ReaderInlineImage({
                url: item.url,
                maxHeight: Math.max(200, this.readerViewportHeight * 0.6),
                dark: this.useDarkAppearance(),
                onTap: (): void => { this.openMediaBlock(item.index, true); }
              })
                .width('100%').margin({ bottom: this.readerConfig.paragraphSpacing })
            } else {
              this.buildMixedMediaRow(item)
            }
          }.width('100%').onAreaChange((_: Area, area: Area) => {
            const top = Number(area.position.y);
            if (item.kind === 'text') this.paragraphTops.set(item.paragraph, top);
            this.mixedBlockLayouts.set(item.index, { top: top, height: Number(area.height) });
            if (this.mixedResumePosition?.blockIndex === item.index) {
              this.tryRestoreReaderPosition(false);
              this.updateMixedResumePosition();
            }
          })
        }, (item: ReaderMixedItem): string => `${this.readerBodyRequest}:${item.key}`)
        this.buildChapterReviewCard()
      }
      .width('100%')
      .onAreaChange((oldValue: Area, newValue: Area) => {
        this.onReaderContentAreaChange(Number(newValue.height));
      })
    }
    .width('100%')
    .layoutWeight(1)
    .attributeModifier(new AppScrollBar<ScrollAttribute>(this.useDarkAppearance())).padding({ right: APP_SCROLL_BAR_GUTTER })
    .onAreaChange((oldValue: Area, newValue: Area) => {
      this.onReaderScrollAreaChange(Math.max(0, Number(newValue.width) - APP_SCROLL_BAR_GUTTER), Number(newValue.height));
    })
    .onDidScroll((_x: number, y: number, state: ScrollState) => {
      this.trackAdaptiveScroll('reader', 'reader-body', y, state);
      this.onReaderScroll();
    })
    .onTouch((event: TouchEvent) => {
      if (event.type !== TouchType.Down || this.mixedResumePosition === null) return;
      this.mixedResumePosition = null;
      this.cancelReaderRestore();
    })
    .onScrollStop(() => {
      this.trackAdaptiveScroll('reader', 'reader-body', 0, ScrollState.Idle);
      this.onReaderScroll(true);
      this.saveCurrentReadingPosition();
    })
  }

  @Builder
  private buildStandardReaderBody() {
    Column() {
      this.buildReaderBands(true)
      if (this.shelfMessageIsError && this.shelfMessage.length > 0) {
        Text(this.shelfMessage)
          .width('100%')
          .fontSize(13)
          .lineHeight(19)
          .fontColor('#FFC23B30')
      }
      if (this.readerContentFailure()) {
        Column() {
          this.buildReaderContentFailure('重试本章', (): void => { this.retryReaderContent(); })
        }.width('100%').layoutWeight(1).justifyContent(FlexAlign.Center)
      } else if (this.readerConfig.pageMode === 1 && !this.readerMixedChapter() &&
        (this.readerContentPending() || this.contentParagraphs.length > 0)) {
        this.buildPagedReader()
      } else if (this.readerContentPending() && this.contentParagraphs.length === 0 && !this.readerMixedChapter()) {
        Stack() {
          if (this.readerInitialContentWaiting()) this.buildReaderLoading()
        }.layoutWeight(1).width('100%')
      } else if (this.contentParagraphs.length === 0 && !this.readerMixedChapter()) {
        Text('正文规则没有返回可显示的内容')
          .width('100%')
          .layoutWeight(1)
          .textAlign(TextAlign.Center)
          .fontColor(this.readerSecondaryTextColor())
      } else if (this.readerMixedChapter()) {
        // 混合章节内联图文与音视频，强制滚动排版以保证原文顺序与图片原位。
        this.buildMixedScrollingReader()
      } else {
        Scroll(this.readerScroller) {
          Column() {
            this.buildChapterOpening({ gap: readerChapterGap(this.readerConfig.chapterTitleGapLines ?? 5, this.readerLineHeight()) })
            ForEach(this.contentParagraphs, (paragraph: string, index: number) => {
              Text(this.scrollingParagraphUsesSpans(index) ? '' : paragraph) {
                if (this.scrollingParagraphUsesSpans(index)) {
                  this.chapterSearchSpans({ parts: this.scrollingSearchParts(paragraph, index) })
                  this.reviewBubble({ paragraph: index + 1 })
                }
              }
                .width('100%')
                .fontSize(`${this.readerConfig.fontSize}vp`)
                .textAlign(this.readerConfig.justifyText === true ? TextAlign.JUSTIFY : TextAlign.Start)
               .copyOption(this.readerConfig.selectText === false ? CopyOptions.None : CopyOptions.LocalDevice)
                .editMenuOptions(this.readerTextMenu(paragraph, index + 1))
                .onTextSelectionChange((start: number, end: number) => { this.readerTextSelection = start >= 0 && end > start; })
                .fontFamily(this.resolvedReaderFont())
                .fontWeight(this.readerFontWeight())
                .letterSpacing(this.readerConfig.letterSpacing)
                .lineHeight(this.readerLineHeight())
                .fontColor(this.readerTextColor())
                .backgroundColor(this.readerSpeechParagraphBackground(this.paragraphOffsets[index] ?? 0, paragraph.length))
                .margin({ bottom: this.readerConfig.paragraphSpacing })
                .onAreaChange((_: Area, area: Area) => {
                  this.paragraphTops.set(index, Number(area.position.y));
                })
            }, (_paragraph: string, index: number) =>
              `${this.readerBodyRequest}:${index}:${this.reviewBubbleKey(index + 1)}`)
            this.buildChapterReviewCard()
          }
          .width('100%')
          .onAreaChange((oldValue: Area, newValue: Area) => {
            this.onReaderContentAreaChange(Number(newValue.height));
          })
        }
        .width('100%')
        .layoutWeight(1)
        .attributeModifier(new AppScrollBar<ScrollAttribute>(this.useDarkAppearance())).padding({ right: APP_SCROLL_BAR_GUTTER })
        .onAreaChange((oldValue: Area, newValue: Area) => {
          this.onReaderScrollAreaChange(Math.max(0, Number(newValue.width) - APP_SCROLL_BAR_GUTTER), Number(newValue.height));
        })
        .onDidScroll((_x: number, y: number, state: ScrollState) => {
          this.trackAdaptiveScroll('reader', 'reader-body', y, state);
          this.onReaderScroll();
        })
        .onScrollStop(() => {
          this.trackAdaptiveScroll('reader', 'reader-body', 0, ScrollState.Idle);
          this.onReaderScroll(true);
          this.saveCurrentReadingPosition();
        })
      }

      Blank().height(this.readerBodyFooterGap())
      this.buildReaderBands(false)
    }
    .width('100%').height('100%')
    .padding({ left: this.readerConfig.contentPaddingLeft, right: this.readerConfig.contentPaddingRight })
    .onClick((event: ClickEvent) => {
      const fraction = event.x / Math.max(1, Number(event.target.area.width));
      if (this.readerRefreshHit(event.windowX, event.windowY) || this.readerTextSelection || this.reviewTarget !== null) return;
      const zones = this.readerConfig.tapZoneActions;
      if (zones !== undefined) {
        this.runReaderTapAction(readerGridTapAction(zones, fraction,
          event.y / Math.max(1, Number(event.target.area.height))));
      } else if (fraction >= this.readerConfig.tapZoneLeft && fraction < 1 - this.readerConfig.tapZoneRight) {
        this.onReaderCenterTap();
      }
    })
  }

  @Builder
  private readerMenuItem(label: string, panel: string, icon: string, action: () => void) {
    Row() {
      ReaderActionButton({ icon: icon, label: label, dark: this.readerToolbarDark(), palette: this.readerControlPalette(), showLabel: true,
        selected: panel !== '' && this.readerImmersivePanel === panel, action: action,
         longAction: panel === 'toc' ? (): void => this.openReaderBookDetail() : null })
    }.layoutWeight(1)
  }

  private seekReaderProgress(percent: number, wholeBook: boolean): void {
    if (this.currentChapter === null || this.readerContentPending() || this.readerContentFailure()) return;
    let fraction = Math.max(0, Math.min(1, percent / 100));
    if (wholeBook) {
      const readable = this.chapters.filter((chapter: BookChapter): boolean => !chapter.isVolume);
      if (readable.length === 0) return;
      const position = fraction * readable.length;
      const index = Math.min(readable.length - 1, Math.floor(position));
      const chapter = readable[index];
      fraction = position - index;
      if (chapter.index !== this.currentChapter.index) {
        void this.openChapter(chapter, fraction === 1, null, null, '', true, -1, fraction);
        return;
      }
    }
    if (this.chapterMedia !== null || this.isEpubReader()) return;
    if (this.readerConfig.pageMode === 1) {
      this.restorePagedReaderPosition(0, this.contentRequestId, fraction);
    } else {
      this.restoreReaderPosition(0, this.contentRequestId, fraction);
    }
  }

  @Builder
  private readerProgressSlider(value: number, wholeBook: boolean) {
    Slider({ value: value, min: 0, max: 100, step: 0.1, style: SliderStyle.NONE })
      .width('100%').height(30)
      .trackThickness(14).trackBorderRadius(7).selectedBorderRadius(7)
      .trackColor(this.readerToolbarDark() ? '#FF5E6167' : '#FFD6D8DD').selectedColor(this.readerAccentColor())
      .enabled(this.currentChapter !== null && !this.readerContentPending() && this.readerContentFailure().length === 0)
      .accessibilityText(wholeBook ? '全书进度' : '本章进度')
      .onChange((percent: number, mode: SliderChangeMode) => {
        if (mode === SliderChangeMode.End || mode === SliderChangeMode.Click) this.seekReaderProgress(percent, wholeBook);
      })
  }

  @Builder
  private buildReaderProgress() {
    Row({ space: 8 }) {
      ReaderActionButton({ icon: 'previous', label: '上一章', dark: this.readerToolbarDark(), palette: this.readerControlPalette(),
        available: this.currentChapter !== null && !this.contentLoading &&
          this.hasReadableChapter(this.currentChapter.index - 1, -1), action: (): void => {
            if (this.currentChapter !== null) this.openChapterAt(this.currentChapter.index - 1);
          } })
      Column({ space: 1 }) {
        Text(this.chapterMedia === null ? `本章剩余 ${Math.round(100 - this.readerChapterPercent())}%` : '媒体进度见播放或翻页控制')
          .fontSize(12).fontColor(this.readerControlPalette()?.text ?? readerControlInk(this.readerToolbarDark(), true)).width('100%')
        if (this.chapterMedia === null && !this.isEpubReader()) {
          this.readerProgressSlider(this.readerChapterPercent(), false)
        }
        Text(`全书约剩余 ${Math.round(100 - readerBookProgress(this.chapters, this.currentChapter?.index ?? -1,
          this.readerChapterPercent()))}%`).fontSize(12).fontColor(this.readerControlPalette()?.text ?? readerControlInk(this.readerToolbarDark(), true)).width('100%')
        this.readerProgressSlider(readerBookProgress(this.chapters, this.currentChapter?.index ?? -1,
          this.readerChapterPercent()), true)
      }.layoutWeight(1)
      ReaderActionButton({ icon: 'next', label: '下一章', dark: this.readerToolbarDark(), palette: this.readerControlPalette(),
        available: this.currentChapter !== null && !this.contentLoading &&
          this.hasReadableChapter(this.currentChapter.index + 1, 1), action: (): void => {
            if (this.currentChapter !== null) this.openChapterAt(this.currentChapter.index + 1);
          } })
    }.width('100%').padding({ left: 8, right: 8, top: 9, bottom: 9 })
      .attributeModifier(new ReaderToolbarGlass(this.readerToolbarDark(), this.readerControlPalette()?.panel ?? ''))
  }

  @Builder
  private buildReaderUtilityActions() {
    Row({ space: 8 }) {
      ReaderActionButton({ icon: 'search', label: '章内搜索', dark: this.readerToolbarDark(), palette: this.readerControlPalette(),
        available: this.contentParagraphs.length > 0, action: (): void => this.openChapterSearch() })
      ReaderActionButton({ icon: 'switch', label: '换源', dark: this.readerToolbarDark(), palette: this.readerControlPalette(),
        available: this.canSwitchReaderSource(),
        action: (): void => this.openSourceSwitch() })
      ReaderActionButton({ icon: 'refresh', label: '刷新本章', dark: this.readerToolbarDark(), palette: this.readerControlPalette(),
        available: this.canRefreshReaderChapter(),
        action: (): void => { void this.refreshReaderChapter(); } })
      ReaderActionButton({ icon: 'addBookmark', label: '添加书签', dark: this.readerToolbarDark(), palette: this.readerControlPalette(),
        available: this.contentParagraphs.length > 0, action: (): void => { this.openBookmarks(true); } })
    }.width('100%').justifyContent(FlexAlign.SpaceEvenly)
  }

  @Builder
  private buildScrollingReaderControls() {
    Column({ space: 8 }) {
      if (this.readerHasBottomPanel()) {
        Column() {
          // 面板内切换（目录／排版／设置／朗读）与其它分段切换共用同一套进入动效。
          ForEach([this.readerImmersivePanel], (panel: string) => {
            Column() {
      if (panel === 'toc') {
        this.buildReaderCatalogHeader(false)
        if (this.isEpubReader()) this.buildEpubToc()
        else this.buildImmersiveTocPanel()
      }
      else if (panel === 'appearance' && this.isEpubReader()) {
        Column({ space: 8 }) {
          Text('默认保留书籍排版。仅可重排页可套用本机阅读器的基准字号和行距，固定版式不变。')
            .fontSize(14).fontColor(this.readerMenuPalette().text)
          this.readerSwitch('使用阅读器字号与行距', this.epubCustomTypography,
            !this.contentLoading && this.contentError.length === 0,
            (enabled: boolean): void => { this.setEpubTypography(enabled); })
          this.buildReaderTapZoneEntry()
        }.width('100%').padding(12)
      } else if (panel === 'appearance') this.buildReaderSettings()
      else if (panel === 'settings') this.buildReaderBehaviorSettings()
      else if (panel === 'speech') this.buildReaderSpeechPanel()
            }.width('100%').layoutWeight(1).transition(this.appReveal(-4))
          }, (panel: string): string => panel)
        }.width('100%').layoutWeight(1).padding(12)
          .attributeModifier(new ReaderToolbarGlass<ColumnAttribute>(this.readerToolbarDark(), this.readerControlPalette()?.panel ?? ''))
          .shadow({ radius: 8, color: '#26000000', offsetY: 3 })
      }
      if (this.readerImmersivePanel.length === 0 && this.visualChapter?.kind === 'image') {
        Row({ space: 8 }) {
          if (this.readerConfig.pageMode === 1) {
            ReaderActionButton({ icon: 'previous', label: '上一页', dark: this.readerToolbarDark(), palette: this.readerControlPalette(),
              available: this.galleryPage > 0 || this.galleryHasPrevious,
              action: (): void => this.galleryActions.turn(-1) })
          }
          Text(`${this.galleryPage + 1} / ${this.galleryCount}`).layoutWeight(1).fontColor(this.readerMenuPalette().text)
          if (this.readerConfig.pageMode === 1) {
            Button('缩放').attributeModifier(this.buttonGlass()).onClick(() => this.galleryActions.zoom())
            ReaderActionButton({ icon: 'next', label: '下一页', dark: this.readerToolbarDark(), palette: this.readerControlPalette(),
              available: this.galleryPage + 1 < this.galleryCount || this.galleryHasNext,
              action: (): void => this.galleryActions.turn(1) })
          }
        }.width('100%').padding(5).attributeModifier(new ReaderToolbarGlass(this.readerToolbarDark(), this.readerControlPalette()?.panel ?? ''))
      }
      if (this.readerImmersivePanel.length === 0) this.buildReaderProgress()
      Column({ space: 2 }) {
        if (this.readerImmersivePanel.length === 0) this.buildReaderUtilityActions()
        Row({ space: 2 }) {
          this.readerMenuItem('目录', 'toc', 'toc', (): void => this.openReaderImmersivePanel('toc'))
          if (!this.isEpubReader() && this.chapterMedia === null && !this.readerMediaKind) {
            this.readerMenuItem('朗读', 'speech', 'speech', (): void => {
              this.openReaderImmersivePanel('speech');
              this.loadSpeechSettings();
              this.updateSpeechSources(() => this.speechSourceStore().load(), '');
            })
          }
          this.readerMenuItem('排版', 'appearance', 'appearance', (): void => this.openReaderImmersivePanel('appearance'))
          this.readerMenuItem('设置', 'settings', 'settings', (): void => this.openReaderImmersivePanel('settings'))
        }.width('100%')
      }.width('100%').padding(5).attributeModifier(new ReaderToolbarGlass(this.readerToolbarDark(), this.readerControlPalette()?.panel ?? ''))
    }.width('100%').height(this.readerHasBottomPanel() ? (this.hoverMode() ? this.sheetMaxHeight() :
        readerBottomPanelHeight(this.availableWidth, this.availableHeight)) : undefined)
      .constraintSize({ maxWidth: 640 }).padding({ left: contentInset(this.availableWidth), right: contentInset(this.availableWidth),
        bottom: this.readerToolbarBottomPadding() }).zIndex(3)
      .onClick(() => {}).transition(this.readerToolbarTransition(10))
  }

  @Builder
  private buildReaderSpeechPanel() {
    Scroll() {
      Column({ space: 12 }) {
        this.speechAction('从当前位置朗读', true, () => !this.contentLoading && this.contentParagraphs.length > 0, () => {
          this.readerImmersivePanel = '';
          this.readerControlsVisible = false;
          this.readAloud();
        })
        this.buildSpeechSettings(false)
      }.width('100%')
    }.width('100%').layoutWeight(1).align(Alignment.Top)
      .attributeModifier(new AppScrollBar<ScrollAttribute>(this.useDarkAppearance())).padding({ right: APP_SCROLL_BAR_GUTTER })
  }

  @Builder
  private buildReaderBehaviorSettings() {
    Scroll() {
      Column({ space: 10 }) {
        Row({ space: 8 }) {
          Text('屏幕方向').layoutWeight(1).fontColor(this.readerMenuPalette().text)
          Select([{ value: '跟随系统' }, { value: '竖屏' }, { value: '横屏' }])
            .attributeModifier(this.optionGlass(true))
            .selected(this.readerConfig.screenOrientation ?? 0)
            .value(['跟随系统', '竖屏', '横屏'][this.readerConfig.screenOrientation ?? 0])
            .enabled(!this.readerConfigSaving).onSelect((index: number) => {
              const config = copyReaderConfig(this.readerConfig);
              config.screenOrientation = index;
              this.updateReaderConfig(config);
            })
        }.width('100%')
        this.buildReaderScreenSettings()
        this.readerBehaviorToggle('隐藏状态栏', this.readerConfig.hideStatusBar === true, 'status')
        this.readerBehaviorToggle('隐藏导航栏', this.readerConfig.hideNavigationBar === true, 'navigation')
        this.readerBehaviorToggle('长按选择文本', this.readerConfig.selectText !== false, 'selection')
        this.buildReaderMotionSetting()
        if (!this.isEpubReader()) {
          this.readerBehaviorToggle('章节预载', this.readerConfig.prefetchChapters !== false, 'prefetch')
        }
        if (!this.isEpubReader()) this.buildReviewSettings()
        if (this.readerConfigMessageIsError) {
          Text(this.readerConfigMessage).width('100%').fontSize(13).fontColor('#FFC23B30')
        }
        if (!this.isEpubReader()) {
          Button('替换规则', { buttonStyle: ButtonStyleMode.NORMAL })
            .attributeModifier(this.actionGlass())
            .width('100%').enabled(this.contentParagraphs.length > 0).onClick(() => { this.openReaderRules(); })
        }
        if (this.chapterMedia === null) {
          this.readerSwitch('本书替换规则', this.usesReplaceRules(this.detailBook),
            this.originalChapterContent !== null && !this.contentLoading && this.contentError.length === 0,
            (enabled: boolean): void => { void this.setChapterReplacement(enabled); })
          if (this.replaceChapterError.length > 0) {
            Text(this.replaceChapterError).width('100%').fontSize(12).fontColor(this.readerMenuPalette().text)
          }
        }
      }.width('100%')
    }.width('100%').layoutWeight(1).align(Alignment.Top)
      .attributeModifier(new AppScrollBar<ScrollAttribute>(this.useDarkAppearance())).padding({ right: APP_SCROLL_BAR_GUTTER })
  }

  @Builder
  private buildReaderScreenSettings() {
    Row({ space: 8 }) {
      Text('屏幕时间').layoutWeight(1).fontColor(this.readerMenuPalette().text)
      Select(READER_SCREEN_TIMEOUT_LABELS.map((label: string): SelectOption => ({ value: label })))
        .attributeModifier(this.optionGlass(true))
        .selected(READER_SCREEN_TIMEOUTS.indexOf(readerScreenTimeout(this.readerConfig)))
        .value(READER_SCREEN_TIMEOUT_LABELS[READER_SCREEN_TIMEOUTS.indexOf(readerScreenTimeout(this.readerConfig))])
        .enabled(this.readerConfigReady && !this.readerConfigSaving).accessibilityText('屏幕时间')
        .onSelect((index: number) => {
          const config = copyReaderConfig(this.readerConfig);
          config.screenTimeoutMinutes = READER_SCREEN_TIMEOUTS[index];
          void this.updateReaderConfig(config);
        })
    }.width('100%')
    Row({ space: 8 }) {
      Column({ space: 1 }) {
        Text('屏幕亮度').width('100%').fontColor(this.readerMenuPalette().text)
        Slider({ value: this.readerBrightnessValue(), min: 1, max: 100, step: 1, style: SliderStyle.NONE })
          .width('100%').height(32).trackThickness(14).trackBorderRadius(7).selectedBorderRadius(7)
          .trackColor(this.readerToolbarDark() ? '#FF5E6167' : '#FFD6D8DD').selectedColor(this.activeAppColors().accent)
          .enabled(this.readerConfigReady && !this.readerConfigSaving).accessibilityText('屏幕亮度')
          .onChange((percent: number, mode: SliderChangeMode) => this.changeReaderBrightness(percent, mode))
          .onTouch((event: TouchEvent) => {
            if (event.type === TouchType.Cancel && this.readerBrightnessPreview !== undefined) {
              this.cancelReaderBrightnessPreview();
              this.syncReaderWindow();
            }
          })
      }.layoutWeight(1)
      Checkbox()
        .width(44).height(44).select(this.readerConfig.followSystemBrightness !== false &&
          this.readerBrightnessPreview === undefined)
        .scale({ x: 1 / 3, y: 1 / 3 })
        .responseRegion({ x: -44, y: -44, width: 132, height: 132 })
        .selectedColor(this.activeAppColors().accent).accessibilityText('跟随系统亮度')
        .enabled(this.readerConfigReady && !this.readerConfigSaving)
        .onChange((follow: boolean) => this.setReaderSystemBrightness(follow))
    }.width('100%').alignItems(VerticalAlign.Bottom)
  }

  @Builder
  private readerSwitch(label: string, isOn: boolean, available: boolean, change: (enabled: boolean) => void) {
    Row({ space: 8 }) {
      Text(label).layoutWeight(1).fontColor(this.readerMenuPalette().text)
      Toggle({ type: ToggleType.Switch, isOn: isOn })
        .selectedColor(this.activeAppColors().accent)
        .accessibilityText(label).enabled(available).onChange(change)
    }.width('100%').constraintSize({ minHeight: 44 })
  }

  @Builder
  private readerBehaviorToggle(label: string, isOn: boolean, option: string) {
    this.readerSwitch(label, isOn, this.readerConfigReady && !this.readerConfigSaving, (enabled: boolean): void => {
      this.setReaderBehavior(option, enabled);
    })
  }

  private setReaderBehavior(option: string, enabled: boolean): void {
    if (!this.readerConfigReady || this.readerConfigSaving) return;
    const config = copyReaderConfig(this.readerConfig);
    switch (option) {
      case 'status': config.hideStatusBar = enabled; break;
      case 'navigation': config.hideNavigationBar = enabled; break;
      case 'prefetch':
        config.prefetchChapters = enabled;
        config.prefetchChaptersConfigured = true;
        break;
      case 'selection':
        config.selectText = enabled;
        this.readerTextSelection = false;
        break;
      case 'motion': config.reduceMotion = enabled; break;
      default: return;
    }
    if (option === 'prefetch') {
      void this.changeChapterPrefetch(config);
    } else {
      void this.updateReaderConfig(config);
    }
  }

  @Builder
  private buildChapterPrefetchSettings() {
    Column({ space: 4 }) {
      this.readerBehaviorToggle('章节预载', this.readerConfig.prefetchChapters !== false, 'prefetch')
      Row({ space: 8 }) {
        Text('前后各预载').layoutWeight(1).fontColor(this.activeAppColors().text)
        Select(READER_PREFETCH_COUNTS.map((count: number): SelectOption => ({ value: `${count} 章` })))
          .attributeModifier(this.optionGlass(true))
          .selected(readerPrefetchCount(this.readerConfig.prefetchChapterCount) - 1)
          .value(`${readerPrefetchCount(this.readerConfig.prefetchChapterCount)} 章`)
          .enabled(this.readerConfigReady && !this.readerConfigSaving && this.readerConfig.prefetchChapters !== false)
          .onSelect((index: number) => {
            if (!this.readerConfigReady || this.readerConfigSaving) return;
            const config = copyReaderConfig(this.readerConfig);
            config.prefetchChapterCount = READER_PREFETCH_COUNTS[index];
            void this.changeChapterPrefetch(config);
          })
      }.width('100%').constraintSize({ minHeight: 44 })
    }.width('100%').padding(14).borderRadius(APP_CARD_RADIUS).backgroundColor(this.contentGroupTint())
  }

  private async changeChapterPrefetch(config: ReaderConfig): Promise<void> {
    this.cancelChapterPrefetch();
    if (!(await this.updateReaderConfig(config))) return;
    const book = this.detailBook;
    const chapter = this.currentChapter;
    const source = this.readingSource;
    if (this.currentPage !== 'reader' || this.contentLoading || book === null || this.isLocalBook(book) ||
      chapter === null || source === null || this.originalChapterContent === null) return;
    this.queueChapterPrefetch(source, book, chapter);
  }

  /** Keep one page per slot. Refill a freed slot after presenting the current face. */
  @Builder
  private buildPagedReader() {
    Column() {
      if (this.readerPageError.length > 0) {
        Text(this.readerPageError)
          .width('100%')
          .layoutWeight(1)
          .fontSize(13)
          .lineHeight(20)
          .fontColor('#FFC23B30')
      } else {
        Stack({ alignContent: Alignment.TopStart }) {
          ForEach([0, 1, 2], (slot: number) => {
            Stack({ alignContent: Alignment.TopStart }) {
              this.buildReaderPageFace(slot)
              if (this.readerPaperFace(slot)) {
                Column().width('18%').height('100%')
                  .position({ x: this.readerTurnDirection > 0 ? '82%' : '0%', y: 0 })
                  .linearGradient({ direction: this.readerTurnDirection > 0 ? GradientDirection.Right : GradientDirection.Left,
                    colors: [['#00000000', 0], ['#48000000', 1]] })
                  .opacity(1 - this.readerTurnProgress * 0.7)
                  .hitTestBehavior(HitTestMode.None)
              }
            }
              .width('100%').height('100%')
              .backgroundColor(this.readerPaperFace(slot) ? this.readerBackgroundColor() : Color.Transparent)
              .visibility(this.readerFaceVisible(slot) ? Visibility.Visible : Visibility.Hidden)
              .accessibilityLevel(this.readerFaceAt(slot).index === this.readerPageIndex ? 'auto' : 'no-hide-descendants')
              .hitTestBehavior(this.readerFaceAt(slot).index === this.readerPageIndex ? HitTestMode.Default : HitTestMode.None)
              .zIndex(this.readerPaperFace(slot) ? 2 : this.readerFaceAt(slot).index === this.readerPageIndex ? 1 : 0)
              .translate({ x: this.readerFaceTranslation(slot) })
              .opacity(this.readerFaceOpacity(slot))
              .rotate({ x: 0, y: 1, z: 0, angle: this.readerPaperFace(slot) ?
                -90 * this.readerTurnDirection * this.readerTurnProgress : 0,
                centerX: this.readerTurnDirection > 0 ? '0%' : '100%', centerY: '50%', perspective: 1000 })
          }, (slot: number): string => slot.toString())
          if (this.readerInitialContentWaiting()) {
            this.buildReaderLoading()
          } else if (this.readerPageCountWaiting) {
            this.buildReaderLoading()
          }
        }.width('100%').layoutWeight(1).clip(true)
      }
    }
    .width('100%')
    .layoutWeight(1)
    .clip(true)
    .onAreaChange((oldValue: Area, newValue: Area) => {
      this.onReaderPagerAreaChange(Number(newValue.width), Number(newValue.height));
    })
  }

  @Builder
  private buildReaderPageFace(slot: number) {
    Column() {
      if (this.readerFaceAt(slot).index === 0) {
        this.buildChapterOpening({ gap: this.pagedChapterGap })
      }
      ForEach(this.readerFaceAt(slot).fragments, (_: ReaderPageFragment, index: number) => {
        Text(this.readerFragmentUsesSpans(slot, index) ? '' : this.readerFragmentAt(slot, index).text) {
          if (this.readerFragmentUsesSpans(slot, index)) {
            this.chapterSearchSpans({ parts: this.readerHighlight(this.readerFragmentAt(slot, index).text,
              this.readerFragmentAt(slot, index).offset) })
            this.reviewBubble({ paragraph: this.readerFragmentAt(slot, index).reviewParagraph })
          }
        }
          .width('100%')
          .fontSize(`${this.readerConfig.fontSize}vp`)
          .textAlign(this.readerConfig.justifyText === true ? TextAlign.JUSTIFY : TextAlign.Start)
          .copyOption(this.readerConfig.selectText === false ? CopyOptions.None : CopyOptions.LocalDevice)
          .editMenuOptions(this.readerTextMenu(this.readerFragmentAt(slot, index).text,
            this.readerFragmentAt(slot, index).reviewParagraph))
          .onTextSelectionChange((start: number, end: number) => {
            if (this.readerFaceAt(slot).index === this.readerPageIndex) this.readerTextSelection = start >= 0 && end > start;
          })
          .fontFamily(this.resolvedReaderFont())
          .fontWeight(this.readerFontWeight())
          .letterSpacing(this.readerConfig.letterSpacing)
          .lineHeight(this.readerLineHeight())
          .wordBreak(WordBreak.BREAK_WORD)
          .fontColor(this.readerTextColor())
          .backgroundColor(this.readerSpeechParagraphBackground(this.readerFragmentAt(slot, index).offset,
            this.readerFragmentAt(slot, index).text.length))
          .margin({ bottom: index < this.readerFaceAt(slot).fragments.length - 1 ? this.readerConfig.paragraphSpacing : 0 })
      }, (_: ReaderPageFragment, index: number): string => index.toString())
      if (this.readerFaceAt(slot).index === this.readerPageTotal - 1 &&
        this.readerFaceAt(slot).fragments.length === 0) {
        Scroll() { this.buildChapterReviewCard() }
          .width('100%').height('100%').align(Alignment.Top).scrollBar(BarState.Off)
      }
    }
    .width('100%').height('100%').justifyContent(FlexAlign.Start)
  }

  private readerFaceAt(slot: number): ReaderPageFaceData {
    if (slot === 0) return this.readerPageFace0;
    return slot === 1 ? this.readerPageFace1 : this.readerPageFace2;
  }

  private readerFragmentAt(slot: number, index: number): ReaderPageFragment {
    return this.readerFaceAt(slot).fragments[index] ?? EMPTY_READER_FRAGMENT;
  }

  private readerFragmentUsesSpans(slot: number, index: number): boolean {
    return this.chapterSearchHit !== null || (this.readerConfig.showParagraphReviews !== false &&
      this.reviewTargets.has(this.readerFragmentAt(slot, index).reviewParagraph));
  }

  private readerFaceReady(index: number): boolean {
    const page = this.readerPages[index];
    if (page === undefined) return true;
    const face = this.readerFaceAt(index % 3);
    return face.index === index && face.revision === this.readerFaceRevision;
  }

  private prepareReaderFace(index: number): void {
    const page = this.readerPages[index];
    if (page === undefined || this.readerFaceReady(index)) return;
    const fragments: ReaderPageFragment[] = [];
    let offset = page.startOffset;
    let low = 0;
    let high = this.paragraphOffsets.length - 1;
    while (low < high) {
      const middle = Math.floor((low + high + 1) / 2);
      if (this.paragraphOffsets[middle] <= offset) low = middle;
      else high = middle - 1;
    }
    let paragraph = low;
    for (const text of page.paragraphs) {
      const end = offset + text.length;
      const fullParagraphEnd = this.paragraphOffsets[paragraph] + (this.contentParagraphs[paragraph]?.length ?? 0);
      const endsParagraph = end === fullParagraphEnd;
      fragments.push({ text: text, offset: offset, reviewParagraph: endsParagraph ? paragraph + 1 : 0 });
      if (endsParagraph) paragraph++;
      offset = end;
    }
    const face: ReaderPageFaceData = { index: index, revision: this.readerFaceRevision, fragments: fragments };
    const slot = index % 3;
    if (slot === 0) this.readerPageFace0 = face;
    else if (slot === 1) this.readerPageFace1 = face;
    else this.readerPageFace2 = face;
  }

  private showReaderPage(index: number): void {
    this.prepareReaderFace(index);
    this.readerPageIndex = index;
  }

  private showReaderOffset(offset: number): boolean {
    if (this.readerPrepared?.cursor.pages[0] !== this.readerPages[0] || this.readerPages.length === 0) return false;
    try {
      const index = readerPageForOffset(this.readerPages, offset);
      this.readerPagedAnchor = offset;
      if (index !== this.readerPageIndex) {
        this.resetPagedTurnVisual();
        this.showReaderPage(index);
        this.queueReaderPageBuffer();
      }
      return true;
    } catch (error) {
      this.failReaderPagination(error);
      return false;
    }
  }

  private readerFaceVisible(slot: number): boolean {
    const index = this.readerFaceAt(slot).index;
    return index >= 0 && (index === this.readerPageIndex || index === this.readerTurnFrom);
  }

  private readerPaperFace(slot: number): boolean {
    return this.readerTurnFrom >= 0 && this.readerTurnMode === 'flip' &&
      this.readerFaceAt(slot).index === this.readerTurnFrom;
  }

  private readerFaceTranslation(slot: number): number {
    if (this.readerTurnFrom < 0 || this.readerTurnMode !== 'slide') return 0;
    const outgoing = this.readerFaceAt(slot).index === this.readerTurnFrom;
    return this.readerTurnDirection * this.readerPagerWidth *
      (outgoing ? -this.readerTurnProgress : 1 - this.readerTurnProgress);
  }

  private readerFaceOpacity(slot: number): number {
    if (this.readerTurnFrom < 0 || this.readerTurnMode !== 'fade') return 1;
    return this.readerFaceAt(slot).index === this.readerTurnFrom ?
      1 - this.readerTurnProgress : this.readerTurnProgress;
  }

  private clearPagedTurnVisual(): void {
    this.readerTurnRevision++;
    this.readerTurnFrom = -1;
    this.readerTurnMode = 'none';
    this.readerTurnProgress = 1;
  }

  private resetPagedTurnVisual(): void {
    this.clearPagedTurnVisual();
    this.lastPagedTurnAt = 0;
  }

  private presentPagedTurn(nextPage: number, direction: number): void {
    const now = Date.now();
    const interrupted = this.readerTurnFrom >= 0 || now - this.lastPagedTurnAt < 150;
    const previous = this.readerPageIndex;
    const hadFace = this.readerFaceReady(nextPage);
    const mode = this.readerConfig.pageTurnAnimation ?? 'none';
    this.lastPagedTurnAt = now;
    this.readerTextSelection = false;
    this.clearPagedTurnVisual();
    this.showReaderPage(nextPage);
    if (!hadFace || interrupted || this.readerConfig.reduceMotion || this.reduceAppMotion() || mode === 'none') return;

    this.readerTurnMode = mode;
    this.readerTurnDirection = direction;
    this.readerTurnFrom = previous;
    this.readerTurnProgress = 0;
    const revision = this.readerTurnRevision;
    const duration = mode === 'flip' ? 240 : mode === 'slide' ? 180 : 130;
    this.getUIContext().animateTo({ duration: duration, curve: Curve.EaseOut,
      expectedFrameRateRange: this.scrollFrameRate.animationRange(this.scrollDisplayId), onFinish: () => {
      if (revision !== this.readerTurnRevision) return;
      this.clearPagedTurnVisual();
      this.queueReaderPageBuffer();
    } }, () => {
      this.readerTurnProgress = 1;
    });
  }

  private chapterOpeningTitle(): string {
    return this.readerConfig.showChapterTitle === true ? formatReaderChapterTitle(this.contentTitle) : '';
  }

  @Builder
  private buildChapterOpening($$: ReaderChapterOpeningArgs) {
    if (this.chapterOpeningTitle().length > 0) {
      ReaderChapterHeading({ title: this.chapterOpeningTitle(), headingSize: readerChapterTitleSize(this.readerConfig),
        family: this.readerConfig.chapterTitleFont ?? this.resolvedReaderFont(),
        color: this.readerConfig.chapterTitleColor ?? this.readerTextColor(), gap: $$.gap })
    }
  }

  private readerBandSubtitle(): string {
    const chapter = this.currentChapter;
    return chapter === null ? '' : `第 ${chapter.index + 1} / ${this.chapters.length} 章 · ${this.fullTextSourceName}${this.contentFromCache ? ' · 沙盒缓存' : ''}`;
  }

  @Builder
  private buildReaderBands(header: boolean) {
    if (header) Blank().height(this.pageLayoutTopInset()).flexShrink(0)
    if (!header) this.buildReaderMediaStrip()
    if ((header && this.currentChapter !== null) || this.showsReaderTips(header ? this.readerConfig.headerTips : this.readerConfig.footerTips) ||
      !header || this.readerConfig.showHeaderLine || (this.readerConfig.headerOffset ?? 0) > 0) {
      Row({ space: 4 }) {
        Column() {
          ReaderPageBand({ config: this.readerConfig, header: header,
            title: header && this.currentChapter !== null ? this.contentTitle : '', subtitle: header ? this.readerBandSubtitle() : '',
            tips: (header ? this.readerConfig.headerTips : this.readerConfig.footerTips).map((tip: number) => this.readerTipText(tip)),
            textColor: this.readerTextColor(), secondaryColor: this.readerSecondaryTextColor(), bodyFamily: this.resolvedReaderFont() })
        }.layoutWeight(1)
        if (header && this.currentChapter !== null && !this.isEpubReader() &&
          (this.chapterMedia === null || this.readerMixedChapter())) {
          Button({ type: ButtonType.Circle, buttonStyle: ButtonStyleMode.NORMAL }) {
            AppSymbol({ icon: $r('sys.symbol.arrow_clockwise'), glyphSize: 16,
              color: this.readerControlPalette()?.icon ?? this.readerSecondaryTextColor() })
          }.width(32).height(32).padding(0).backgroundColor(Color.Transparent)
            .responseRegion({ x: -6, y: -6, width: 44, height: 44 })
            .accessibilityText('刷新本章')
            .enabled(this.canRefreshReaderChapter())
            .onAreaChange((_: Area, area: Area) => { this.readerRefreshArea = area; })
            .onDisAppear(() => { this.readerRefreshArea = null; })
            .onClick(() => { void this.refreshReaderChapter(); })
        }
      }.width('100%')
    }
  }

  @Builder
  private buildReaderMediaStrip() {
    if (this.readingSource !== null && this.readerMediaEntries().length > 0) {
      Scroll() {
        Row({ space: 6 }) {
          ForEach(this.readerMediaEntries(), (entry: ReaderMediaEntry) => {
            Button(entry.label, { buttonStyle: ButtonStyleMode.NORMAL })
              .attributeModifier(this.actionGlass())
              .constraintSize({ minHeight: 30 }).fontSize(11)
              .fontColor(this.readerTextColor())
              .onClick(() => { this.openMediaBlock(entry.index, true); })
          }, (entry: ReaderMediaEntry): string => entry.key)
        }.padding({ left: 12, right: 12 })
      }
      .scrollable(ScrollDirection.Horizontal)
        .attributeModifier(new AppScrollBar<ScrollAttribute>(this.useDarkAppearance())).padding({ bottom: APP_SCROLL_BAR_GUTTER })
      .width('100%').height(34 + APP_SCROLL_BAR_GUTTER)
      .accessibilityGroup(true)
      .accessibilityText(`本章媒体 ${this.readerMediaEntries().length} 项`)
    }
  }

  @Builder
  private buildReaderThemeChoices(dark: boolean) {
    Row({ space: 7 }) {
      ForEach(READER_PALETTES.filter((palette: ReaderPalette): boolean =>
        (palette.id === 3 || palette.id === READER_NIGHT_THEME_ID) === dark), (palette: ReaderPalette) => {
        Button(palette.name, { buttonStyle: ButtonStyleMode.NORMAL })
          .attributeModifier(this.actionGlass())
          .layoutWeight(1).constraintSize({ minHeight: 40 }).fontSize(12)
          .fontColor(palette.text).backgroundColor(palette.background)
          .borderWidth(readerThemeIndex(this.readerConfig, dark) === palette.id ? 2 : 1)
          .borderColor(readerThemeIndex(this.readerConfig, dark) === palette.id ? this.activeAppColors().accent : palette.panel)
          .accessibilitySelected(readerThemeIndex(this.readerConfig, dark) === palette.id)
          .enabled(this.readerConfigReady && !this.readerConfigSaving && !this.readerAssetBusy)
          .onClick(() => this.setReaderTheme(palette.id))
      }, (palette: ReaderPalette): string => palette.id.toString())
      if (this.readerConfig.importedTheme !== null) {
        Button(dark ? '导入主题 · 夜间' : '导入主题 · 日间', { buttonStyle: ButtonStyleMode.NORMAL })
          .attributeModifier(this.actionGlass(readerThemeIndex(this.readerConfig, dark) === (dark ? 5 : 4))).layoutWeight(1).constraintSize({ minHeight: 40 }).fontSize(12)
          .accessibilitySelected(readerThemeIndex(this.readerConfig, dark) === (dark ? 5 : 4))
          .enabled(this.readerConfigReady && !this.readerConfigSaving && !this.readerAssetBusy)
          .onClick(() => this.setReaderTheme(dark ? 5 : 4))
      }
    }.width('100%')
  }

  @Builder
  private readerSettingsAction(label: string, available: boolean, action: () => void) {
    Button(label, { buttonStyle: ButtonStyleMode.NORMAL })
      .attributeModifier(this.actionGlass())
      .layoutWeight(1).constraintSize({ minHeight: 44 })
      .padding({ left: 6, right: 6, top: 6, bottom: 6 })
      .fontSize(14).fontWeight(FontWeight.Medium)
      .labelStyle({ maxLines: 2, overflow: TextOverflow.Ellipsis })
      .accessibilityText(label).enabled(available).onClick(action)
  }

  @Builder
  private buildReaderThemeImport() {
    this.readerSettingsAction('导入主题',
      this.readerConfigReady && !this.readerConfigSaving && !this.readerAssetBusy,
      () => { void this.importReaderTheme(); })
  }

  private async saveNamedTheme(name: string, dark: boolean, reader: boolean, colors: ThemeColors): Promise<boolean> {
    if (!this.appAppearanceReady || this.appAppearanceSaving) return false;
    const current = this.appAppearance.savedThemes ?? [];
    const theme: SavedTheme = { name: name, dark: dark, reader: reader, colors: colors };
    const next = [theme, ...current.filter(item => item.name !== name || item.dark !== dark || item.reader !== reader)];
    const normalized = normalizeSavedThemes(next);
    if (normalized.length !== next.length) return false;
    await this.updateAppAppearance(this.appAppearance.mode, false, this.appAppearance.light,
      this.immersiveLevel(), this.appIconBlur(), this.appNavBlur(), this.appMotionDamping(),
      this.appAppearance.classicDark === true, normalized);
    return !this.appAppearanceError;
  }

  private selectAppTheme(dark: boolean, classic: boolean): void {
    void this.updateAppAppearance(this.appAppearance.mode, dark, null, this.immersiveLevel(), this.appIconBlur(),
      this.appNavBlur(), this.appMotionDamping(), dark ? classic : this.appAppearance.classicDark === true);
  }

  @Builder
  private buildReaderThemeSettings(dark: boolean) {
    this.buildReaderThemeChoices(dark)
    ThemeColorEditor({ glassLevel: this.appNavBlur(), colors: readerVariantPalette(this.readerConfig, dark),
      dark: dark, reduceMotion: this.reduceAppMotion(),
      savedThemes: (this.appAppearance.savedThemes ?? []).filter(item => item.dark === dark && item.reader),
      canEdit: this.readerConfigReady && !this.readerConfigSaving && !this.readerAssetBusy && !this.appAppearanceSaving,
      save: (colors: ThemeColors | null): void => { this.setReaderColors(dark, colors); },
      saveNamed: (name: string, colors: ThemeColors): Promise<boolean> => this.saveNamedTheme(name, dark, true, colors) })
  }

  @Builder
  private buildAppThemeSettings(dark: boolean) {
    Row({ space: 8 }) {
      Button(dark ? '蓝灰夜间' : '经典浅色', { buttonStyle: ButtonStyleMode.NORMAL })
        .attributeModifier(this.actionGlass((dark ? this.appAppearance.dark : this.appAppearance.light) === null &&
          (!dark || !this.appAppearance.classicDark)))
        .enabled(this.appAppearanceReady && !this.appAppearanceSaving).onClick(() => this.selectAppTheme(dark, false))
      if (dark) {
        Button('经典暗色', { buttonStyle: ButtonStyleMode.NORMAL })
          .attributeModifier(this.actionGlass(this.appAppearance.dark === null && this.appAppearance.classicDark === true))
          .enabled(this.appAppearanceReady && !this.appAppearanceSaving).onClick(() => this.selectAppTheme(true, true))
      }
    }.width('100%')
    ThemeColorEditor({ glassLevel: this.appNavBlur(), colors: appColors(this.appAppearance, dark),
      dark: dark, reduceMotion: this.reduceAppMotion(),
      savedThemes: (this.appAppearance.savedThemes ?? []).filter(item => item.dark === dark && !item.reader),
      canEdit: this.appAppearanceReady && !this.appAppearanceSaving,
      save: (colors: ThemeColors | null): void => { this.updateAppAppearance(this.appAppearance.mode, dark, colors); },
      saveNamed: (name: string, colors: ThemeColors): Promise<boolean> => this.saveNamedTheme(name, dark, false, colors) })
  }

  private openThemePage(): void {
    this.editThemeDark = this.useDarkAppearance();
    this.editReaderTheme = false;
    this.currentPage = 'theme';
  }

  @Builder
  private buildThemeScope(label: string, reader: boolean) {
    Button(label, { buttonStyle: ButtonStyleMode.NORMAL })
      .attributeModifier(this.actionGlass(this.editReaderTheme === reader))
      .layoutWeight(1).constraintSize({ minHeight: 40 }).fontWeight(FontWeight.Medium)
      .accessibilitySelected(this.editReaderTheme === reader)
      .onClick(() => { this.editReaderTheme = reader; })
  }

  @Builder
  private buildAppIconBlurSettings() {
    Column({ space: 8 }) {
      Row({ space: 12 }) {
        Text('应用图标模糊').layoutWeight(1).fontWeight(FontWeight.Medium).fontColor(this.activeAppColors().text)
        Select(APP_ICON_BLUR_LABELS.map((label: string): SelectOption => ({ value: label })))
          .attributeModifier(this.optionGlass())
          .selected(this.appIconBlur()).value(APP_ICON_BLUR_LABELS[this.appIconBlur()])
          .accessibilityText(`应用图标模糊 · ${APP_ICON_BLUR_LABELS[this.appIconBlur()]}`)
          .constraintSize({ minHeight: 44 }).enabled(this.appAppearanceReady && !this.appAppearanceSaving)
          .onSelect((level: number) => {
            if (level !== this.appIconBlur()) {
              this.updateAppAppearance(this.appAppearance.mode, false, this.appAppearance.light, this.immersiveLevel(), level);
            }
          })
      }.width('100%')
      Row({ space: 12 }) {
        Stack() {
          Row() {
            Column().width('50%').height('100%').backgroundColor(this.activeAppColors().accent)
            Column().width('50%').height('100%').backgroundColor(this.activeAppColors().background)
          }.width('100%').height('100%')
          Button({ type: ButtonType.Circle, buttonStyle: ButtonStyleMode.NORMAL }) {
             AppSymbol({ icon: $r('sys.symbol.plus'), glyphSize: 20, color: this.appIconColor() })
           }.width(38).height(38).padding(0)
            .attributeModifier(new AppIconGlass(this.appIconBlur(), this.activeAppColors().panel, this.useDarkAppearance(), this.appNavBlur()))
        }.width(72).height(48).borderRadius(8).clip(true).accessibilityLevel('no-hide-descendants')
          .hitTestBehavior(HitTestMode.None)
        Text('预览 · 应用于书架添加、页面返回和发现展开按钮')
          .fontSize(13).fontColor(this.activeAppColors().secondary).layoutWeight(1)
      }.width('100%')
    }.width('100%').padding(14).borderRadius(APP_CARD_RADIUS).backgroundColor(this.activeAppColors().panel)
  }

  @Builder
  private buildAppMotionSettings() {
    Column({ space: 8 }) {
      Row({ space: 12 }) {
        Text('动画阻尼').layoutWeight(1).fontWeight(FontWeight.Medium).fontColor(this.activeAppColors().text)
        Select(APP_MOTION_DAMPING_LABELS.map((label: string): SelectOption => ({ value: label })))
          .attributeModifier(this.optionGlass())
          .selected(this.appMotionDamping()).value(APP_MOTION_DAMPING_LABELS[this.appMotionDamping()])
          .accessibilityText('动画阻尼').constraintSize({ minHeight: 44 })
          .enabled(this.appAppearanceReady && !this.appAppearanceSaving)
          .onSelect((level: number) => {
            if (level !== this.appMotionDamping()) {
              void this.updateAppAppearance(this.appAppearance.mode, false, this.appAppearance.light,
                this.immersiveLevel(), this.appIconBlur(), this.appNavBlur(), level);
            }
          })
      }.width('100%')
      if (this.reduceAppMotion()) {
        Text('减少动效已开启，优先使用简化动画').width('100%').fontSize(13).fontColor(this.activeAppColors().secondary)
      }
    }.width('100%').padding(14).borderRadius(APP_CARD_RADIUS).backgroundColor(this.activeAppColors().panel)
  }

  @Builder
  private buildThemePage() {
    Column({ space: 16 }) {
      this.buildBackHeader('主题')
      Scroll() {
        Column({ space: 16 }) {
          Row({ space: 12 }) {
            Text('深浅色模式').layoutWeight(1).fontWeight(FontWeight.Medium).fontColor(this.activeAppColors().text)
            Select(APPEARANCE_LABELS.map((label: string): SelectOption => ({ value: label })))
              .attributeModifier(this.optionGlass())
              .selected(this.appAppearance.mode).value(APPEARANCE_LABELS[this.appAppearance.mode])
              .accessibilityText('深浅色模式').enabled(this.appAppearanceReady && !this.appAppearanceSaving)
              .onSelect((mode: number) => {
                if (mode !== this.appAppearance.mode) this.updateAppAppearance(mode, false, this.appAppearance.light);
              })
          }.width('100%').padding(14).borderRadius(APP_CARD_RADIUS).backgroundColor(this.activeAppColors().panel)

          this.buildAppMotionSettings()
          Row({ space: 12 }) {
            Text('导航栏选中时显示名称').layoutWeight(1).fontWeight(FontWeight.Medium)
              .fontColor(this.activeAppColors().text)
            Toggle({ type: ToggleType.Switch, isOn: this.appAppearance.showSelectedNavLabel !== false })
              .selectedColor(this.activeAppColors().accent).accessibilityText('导航栏选中时显示名称')
              .enabled(this.appAppearanceReady && !this.appAppearanceSaving)
              .onChange((enabled: boolean) => {
                const next = normalizeAppAppearance(this.appAppearance);
                if (next.showSelectedNavLabel === enabled) return;
                next.showSelectedNavLabel = enabled;
                void this.saveAppAppearance(next);
              })
          }.width('100%').padding(14).borderRadius(APP_CARD_RADIUS).backgroundColor(this.activeAppColors().panel)
          this.buildAppIconBlurSettings()
          this.buildSubscriptionDisplaySettings()
          if (this.appWallpaperReady) {
            Column() {
              AppWallpaperEditor({ colors: this.activeAppColors(), value: this.appWallpaper,
                viewportWidth: this.backdropWidth || this.windowWidth,
                viewportHeight: this.backdropHeight || this.windowHeight,
                onSave: (value: AppWallpaperConfig): void => { this.appWallpaper = value; } })
            }.width('100%').padding(14).borderRadius(APP_CARD_RADIUS).backgroundColor(this.activeAppColors().panel)
          }

          Column({ space: 10 }) {
            Row({ space: 8 }) {
              Text('导航栏与按钮玻璃').layoutWeight(1).fontWeight(FontWeight.Medium).fontColor(this.activeAppColors().text)
              Select(APP_NAV_BLUR_LABELS.map((label: string): SelectOption => ({ value: label })))
                .attributeModifier(this.optionGlass())
                .selected(this.appNavBlur()).value(APP_NAV_BLUR_LABELS[this.appNavBlur()])
                .accessibilityText(`导航栏与按钮玻璃 · ${APP_NAV_BLUR_LABELS[this.appNavBlur()]}`)
                .constraintSize({ minHeight: 44 }).enabled(this.appAppearanceReady && !this.appAppearanceSaving)
                .onSelect((level: number) => {
                  if (level !== this.appNavBlur()) {
                    const next = normalizeAppAppearance(this.appAppearance);
                    next.navBlur = level;
                    next.navBlurConfigured = true;
                    void this.saveAppAppearance(next);
                  }
                })
            }.width('100%')
            Stack() {
              Row() {
                Column().layoutWeight(2).height('100%').backgroundColor(this.activeAppColors().accent)
                Column().layoutWeight(1).height('100%').backgroundColor(this.activeAppColors().background)
                Column().layoutWeight(1).height('100%').backgroundColor(this.activeAppColors().text)
                Column().layoutWeight(2).height('100%').backgroundColor(this.activeAppColors().accent)
                Column().layoutWeight(2).height('100%').backgroundColor(this.activeAppColors().background)
              }.width('100%').height('100%')
              Row({ space: 12 }) {
                Stack() {
                  this.buildMainGlassSurface(36)
                  Row({ space: 14 }) {
                    this.buildMainTabIcon('shelf', 0.8, this.appIconColor())
                    this.buildMainTabIcon('explore', 0.8, this.appIconColor())
                  }
                }.layoutWeight(1).height(36).borderRadius(18).clip(true)
                Button({ type: ButtonType.Circle, buttonStyle: ButtonStyleMode.NORMAL }) {
                  AppSymbol({ icon: $r('sys.symbol.magnifyingglass'), glyphSize: 17, color: this.appIconColor() })
                }.width(36).height(36).padding(0)
                  .attributeModifier(new AppIconGlass(this.appIconBlur(), this.activeAppColors().panel,
                    this.useDarkAppearance(), this.appNavBlur()))
              }.width('86%').height('100%')
            }.width('100%').height(56).borderRadius(12).clip(true).accessibilityLevel('no-hide-descendants')
              .hitTestBehavior(HitTestMode.None)
          }.width('100%').padding(14).borderRadius(APP_CARD_RADIUS).backgroundColor(this.activeAppColors().panel)

          Row({ space: 12 }) {
            Text('沉浸光感').layoutWeight(1).fontWeight(FontWeight.Medium).fontColor(this.activeAppColors().text)
            Select(IMMERSIVE_LABELS.map((label: string): SelectOption => ({ value: label })))
              .attributeModifier(this.optionGlass())
              .selected(this.immersiveLevel()).value(IMMERSIVE_LABELS[this.immersiveLevel()])
              .accessibilityText('沉浸光感').enabled(this.appAppearanceReady && !this.appAppearanceSaving)
              .onSelect((level: number) => {
                if (level !== this.immersiveLevel()) {
                  this.updateAppAppearance(this.appAppearance.mode, false, this.appAppearance.light, level);
                }
              })
          }.width('100%').padding(14).borderRadius(APP_CARD_RADIUS).backgroundColor(this.activeAppColors().panel)

          Column({ space: 14 }) {
            Row({ space: 8 }) {
              this.buildThemeScope('应用与书架', false)
              this.buildThemeScope('阅读器', true)
            }.width('100%')
            Row({ space: 8 }) {
              Text('编辑配色').layoutWeight(1).fontColor(this.activeAppColors().text)
              Select([{ value: '浅色配色' }, { value: '暗色配色' }])
                .attributeModifier(this.optionGlass())
                .selected(this.editThemeDark ? 1 : 0).value(this.editThemeDark ? '暗色配色' : '浅色配色')
                .accessibilityText('编辑配色')
                .onSelect((value: number) => { this.editThemeDark = value === 1; })
            }.width('100%')
            if (this.editReaderTheme) {
              if (this.editThemeDark) { this.buildReaderThemeSettings(true) }
              else { this.buildReaderThemeSettings(false) }
              Row() { this.buildReaderThemeImport() }.width('100%')
            } else if (this.editThemeDark) {
              this.buildAppThemeSettings(true)
            } else {
              this.buildAppThemeSettings(false)
            }
            if (this.appAppearanceError || this.readerConfigMessageIsError) {
              Text(this.editReaderTheme ? this.readerConfigMessage : this.appAppearanceError)
                .width('100%').fontSize(12).fontColor('#FFC23B30')
            }
          }.width('100%').padding(14).borderRadius(APP_CARD_RADIUS).backgroundColor(this.activeAppColors().panel)
        }.width('100%').padding({ bottom: 16 + this.settingsGestureInset() })
      }.width('100%').layoutWeight(1).align(Alignment.Top).scrollBar(BarState.Off)
    }.width('100%').height('100%').padding({ left: contentInset(this.availableWidth), right: contentInset(this.availableWidth),
      top: this.mainPageTopPadding() })
  }

  @Builder
  private buildReaderAssetSettings() {
    Row({ space: 8 }) {
      this.readerSettingsAction(this.readerConfig.fontAsset.length > 0 ? '更换字体' : '导入字体',
        this.readerConfigReady && !this.readerConfigSaving && !this.readerAssetBusy,
        () => { void this.changeReaderAsset(true, false); })
      this.readerSettingsAction(this.selectedBackgroundAsset().length > 0 ? '更换背景' : '导入背景',
        this.readerConfigReady && !this.readerConfigSaving && !this.readerAssetBusy,
        () => { void this.changeReaderAsset(false, false); })
      this.buildReaderThemeImport()
    }.width('100%')
    if (this.readerConfig.fontAsset.length > 0 || this.selectedBackgroundAsset().length > 0) {
      Row({ space: 8 }) {
        if (this.readerConfig.fontAsset.length > 0) {
          this.readerSettingsAction('恢复内置字体', !this.readerConfigSaving && !this.readerAssetBusy,
            () => { void this.changeReaderAsset(true, true); })
        }
        if (this.selectedBackgroundAsset().length > 0) {
          this.readerSettingsAction(this.usingImportedReaderTheme() ? '移除主题图片' : '恢复主题背景',
            !this.readerConfigSaving && !this.readerAssetBusy, () => { void this.changeReaderAsset(false, true); })
        }
      }.width('100%')
    }
  }

  private readerPageTurnOption(): number {
    return Math.max(0, READER_PAGE_TURN_MODES.indexOf(this.readerConfig.pageTurnAnimation ?? ''));
  }

  @Builder
  private buildReaderPageTurnSetting() {
    Row({ space: 12 }) {
      Text('翻页动画').layoutWeight(1).fontColor(this.readerMenuPalette().text)
      Select(READER_PAGE_TURN_LABELS.map((label: string): SelectOption => ({ value: label })))
        .attributeModifier(this.optionGlass(true))
        .selected(this.readerPageTurnOption()).value(READER_PAGE_TURN_LABELS[this.readerPageTurnOption()])
        .selectedOptionBgColor(this.activeAppColors().accent)
        .selectedOptionFontColor(colorOn(this.activeAppColors().accent))
        .optionFontColor(this.readerMenuPalette().text)
        .accessibilityText('翻页动画').constraintSize({ minHeight: 44 })
        .enabled(this.readerConfigReady && !this.readerConfigSaving)
        .onSelect((index: number): void => {
          if (index < 0 || index >= READER_PAGE_TURN_MODES.length || index === this.readerPageTurnOption()) return;
          const config = copyReaderConfig(this.readerConfig);
          config.pageTurnAnimation = READER_PAGE_TURN_MODES[index];
          this.updateReaderConfig(config);
        })
    }.width('100%')
  }

  @Builder
  private buildReaderSettings() {
    Scroll() {
      Column({ space: 12 }) {
        this.buildReaderLayoutEntry()
        if (this.detailBook === null || !WebBookStore.isWebBook(this.detailBook)) this.buildReaderTapZoneEntry()
        Row({ space: 8 }) {
          Button('分页阅读', { buttonStyle: ButtonStyleMode.NORMAL })
            .attributeModifier(this.actionGlass(this.readerConfig.pageMode === 1))
            .layoutWeight(1)
            .constraintSize({ minHeight: 36 })
            .fontSize(13)
            .backgroundColor(this.readerConfig.pageMode === 1 ? (this.readerControlPalette()?.accent ?? this.activeAppColors().accent) : this.readerPanelColor())
            .fontColor(this.readerConfig.pageMode === 1 ? colorOn((this.readerControlPalette()?.accent ?? this.activeAppColors().accent)) :
              this.readerMenuPalette().text)
            .accessibilitySelected(this.readerConfig.pageMode === 1)
            .enabled(this.readerConfigReady && !this.readerConfigSaving && !this.contentLoading)
            .onClick(() => {
              this.setReaderPageMode(1);
            })
          Button('滚动阅读', { buttonStyle: ButtonStyleMode.NORMAL })
            .attributeModifier(this.actionGlass(this.readerConfig.pageMode === 0))
            .layoutWeight(1)
            .constraintSize({ minHeight: 36 })
            .fontSize(13)
            .backgroundColor(this.readerConfig.pageMode === 0 ? (this.readerControlPalette()?.accent ?? this.activeAppColors().accent) : this.readerPanelColor())
            .fontColor(this.readerConfig.pageMode === 0 ? colorOn((this.readerControlPalette()?.accent ?? this.activeAppColors().accent)) :
              this.readerMenuPalette().text)
            .accessibilitySelected(this.readerConfig.pageMode === 0)
            .enabled(this.readerConfigReady && !this.readerConfigSaving && !this.contentLoading)
            .onClick(() => {
              this.setReaderPageMode(0);
            })
        }
        .width('100%')
        if (this.readerConfig.pageMode === 1 && !this.isEpubReader() && this.chapterMedia === null) {
          this.buildReaderPageTurnSetting()
        }
        if (this.useDarkAppearance()) { this.buildReaderThemeSettings(true) }
        else { this.buildReaderThemeSettings(false) }
        this.buildReaderAssetSettings()
        if (this.readerConfigMessage.length > 0) {
          Text(this.readerConfigMessage)
            .width('100%')
            .fontSize(12)
            .lineHeight(18)
            .fontColor(this.readerConfigMessageIsError ? '#FFC23B30' : this.readerMenuPalette().secondary)
        }
      }
      .width('100%')
    }
    .width('100%')
    .layoutWeight(1)
    .align(Alignment.Top)
    .attributeModifier(new AppScrollBar<ScrollAttribute>(this.useDarkAppearance(), this.currentPage === 'reader'))
    .padding({ right: this.currentPage === 'reader' ? APP_SCROLL_BAR_GUTTER : 0 })
  }

  @Builder
  private buildReaderTapZoneEntry() {
    Button('触控区域', { buttonStyle: ButtonStyleMode.NORMAL })
      .attributeModifier(this.actionGlass()).width('100%').constraintSize({ minHeight: 44 })
      .enabled(this.readerConfigReady && !this.readerConfigSaving && !this.readerContentPending() &&
        this.readerContentFailure().length === 0)
      .onClick(() => {
        this.readerLayoutError = '';
        this.readerTapZoneDraft = this.readerConfig.tapZoneActions?.slice() ?? defaultReaderTapZones();
      })
  }

  private setReaderTapZoneAction(index: number, action: number): void {
    if (this.readerTapZoneDraft === null || this.readerConfigSaving) return;
    const actions = this.readerTapZoneDraft.slice();
    actions[index] = action;
    this.readerTapZoneDraft = actions;
    this.readerLayoutError = '';
  }

  private closeReaderTapZoneEditor(): void {
    if (this.readerConfigSaving) return;
    this.readerTapZoneDraft = null;
    this.readerLayoutError = '';
  }

  private async saveReaderTapZoneEditor(): Promise<void> {
    const actions = this.readerTapZoneDraft;
    if (actions === null || !actions.includes(READER_TAP_MENU) || this.readerConfigSaving) return;
    const config = copyReaderConfig(this.readerConfig);
    config.tapZoneActions = actions.slice();
    if (await this.updateReaderConfig(config)) this.closeReaderTapZoneEditor();
    else this.readerLayoutError = this.readerConfigMessageIsError ? this.readerConfigMessage : '触控区域暂不可保存，请重试';
  }

  private readerTapZoneLabel(index: number): string {
    return READER_TAP_ACTION_LABELS[this.readerTapZoneDraft?.[index] ?? index % 3];
  }

  @Builder
  private buildReaderTapZoneCell(index: number) {
    Button({ type: ButtonType.Normal, buttonStyle: ButtonStyleMode.TEXTUAL }) {
      Text(this.readerTapZoneLabel(index))
        .fontSize(14).fontWeight(FontWeight.Medium).fontColor(this.readerMenuPalette().text)
        .padding({ left: 12, right: 12, top: 6, bottom: 6 }).borderRadius(16)
        .backgroundColor(colorWithAlpha(this.readerPanelColor(), 0.95))
    }.layoutWeight(1).height('100%').padding(0).borderRadius(0)
      .backgroundColor(colorWithAlpha(this.readerBackgroundColor(), 0.42))
      .border({ width: 1, color: colorWithAlpha(this.readerMenuPalette().text, 0.28) })
      .accessibilityText(`${READER_TAP_ZONE_POSITIONS[index]}，${this.readerTapZoneLabel(index)}`)
      .enabled(!this.readerConfigSaving)
      .bindMenu(READER_TAP_ACTION_LABELS.map((label: string, action: number): MenuElement => ({
        value: label, action: (): void => this.setReaderTapZoneAction(index, action)
      })))
  }

  @Builder
  private buildReaderTapZoneGrid() {
    Column() {
      ForEach([0, 1, 2], (row: number) => {
        Row() {
          ForEach([row * 3, row * 3 + 1, row * 3 + 2], (index: number) => {
            this.buildReaderTapZoneCell(index)
          }, (index: number): string => String(index))
        }.width('100%').layoutWeight(1)
      }, (row: number): string => String(row))
    }.width('100%').height('100%')
  }

  @Builder
  private buildReaderTapZoneToolbar() {
    Column() {
      Column({ space: 2 }) {
        Row({ space: 6 }) {
          Button('取消', { buttonStyle: ButtonStyleMode.TEXTUAL }).height(44)
            .fontColor(this.readerMenuPalette().text).padding({ left: 6, right: 6 }).enabled(!this.readerConfigSaving)
            .onClick(() => this.closeReaderTapZoneEditor())
          Text('触控区域').layoutWeight(1).fontSize(16).fontWeight(FontWeight.Medium).maxLines(1)
            .fontColor(this.readerMenuPalette().text)
          Button('恢复默认', { buttonStyle: ButtonStyleMode.TEXTUAL }).height(44)
            .fontColor(this.readerMenuPalette().text).padding({ left: 6, right: 6 }).enabled(!this.readerConfigSaving)
            .onClick(() => {
              this.readerTapZoneDraft = defaultReaderTapZones();
              this.readerLayoutError = '';
            })
          Button(this.readerConfigSaving ? '保存中…' : '完成', { buttonStyle: ButtonStyleMode.NORMAL })
            .height(40).padding({ left: 12, right: 12 }).backgroundColor(this.readerAccentColor())
            .fontColor(colorOn(this.readerAccentColor()))
            .enabled(!this.readerConfigSaving && this.readerTapZoneDraft?.includes(READER_TAP_MENU) === true)
            .onClick(() => { void this.saveReaderTapZoneEditor(); })
        }.width('100%')
        if (this.readerLayoutError || this.readerTapZoneDraft?.includes(READER_TAP_MENU) !== true) {
          Text(this.readerLayoutError || '至少保留一格用于打开菜单').width('100%')
            .fontSize(13).fontColor(this.readerMenuPalette().text).padding({ bottom: 8 })
        }
      }.width('100%').constraintSize({ maxWidth: 480 }).padding({ left: 10, right: 8, top: 2, bottom: 2 })
        .attributeModifier(new ReaderToolbarGlass<ColumnAttribute>(this.readerToolbarDark(), this.readerControlPalette()?.panel ?? ''))
    }.width('100%').padding({ left: 12, right: 12 }).position({ x: 0, y: this.pageTopInset + this.pageLayoutTopInset() + 8 })
  }

  private backReaderLayout(): void {
    if (this.readerConfigSaving) return;
    this.readerLayoutError = '';
    this.readerLayoutRoute = this.readerLayoutRoute === '排版' ? '' : '排版';
  }

  private async confirmReaderLayout(config: ReaderConfig): Promise<void> {
    if (await this.updateReaderConfig(config)) this.backReaderLayout();
    else this.readerLayoutError = this.readerConfigMessageIsError ? this.readerConfigMessage : '阅读设置暂不可保存，请重试';
  }

  @Builder
  private buildReaderLayoutEntry() {
    Row() {
      this.readerSettingsAction('排版', this.readerConfigReady && !this.readerConfigSaving,
        () => { this.readerLayoutRoute = '排版'; })
    }.width('100%')
  }

  @Builder
  private buildReaderLayoutOverlay() {
    WithTheme({ theme: nativeControlTheme(this.activeAppColors()) }) {
      Stack({ alignContent: Alignment.Bottom }) {
        if (this.currentPage === 'reader') {
          Column().width('100%').height('100%').backgroundColor('#66000000')
            .onClick(() => this.dismissReaderControls())
        } else {
          Column().width('100%').height('100%').backgroundColor(this.activeAppColors().background)
            .expandSafeArea([SafeAreaType.SYSTEM, SafeAreaType.CUTOUT], [SafeAreaEdge.TOP, SafeAreaEdge.BOTTOM])
        }
        if (this.readerLayoutRoute === '排版') {
          Column({ space: 12 }) {
            if (this.currentPage === 'settings') {
              this.buildPageBackHeader('排版', this.appTitleColor(), this.activeAppColors().panel, () => this.backReaderLayout(),
                this.appIconBlur(), this.appIconColor())
            } else {
              this.buildPageBackHeader('排版', this.readerTextColor(), this.readerBackgroundColor(), () => this.backReaderLayout())
            }
            Scroll() {
              Column({ space: 8 }) {
                ForEach(['正文', '章首标题', '页眉', '页脚', '正文边距'], (section: string) => {
                  Button(section).attributeModifier(this.buttonGlass()).width('100%')
                    .constraintSize({ minHeight: 44 }).onClick(() => { this.readerLayoutRoute = section; })
                }, (section: string) => section)
              }.width('100%').padding({ bottom: 16 + this.settingsGestureInset() })
            }.width('100%').layoutWeight(1).align(Alignment.Top).scrollBar(BarState.Off)
          }.width('100%').height('100%').constraintSize({ maxWidth: appDialogMaxWidth(this.availableWidth) }).borderRadius(24)
            .padding({ left: 18, right: 18, top: this.readerLayoutTopPadding() })
            .backgroundColor(this.currentPage === 'settings' ? this.activeAppColors().background : this.readerPanelColor())
            .hitTestBehavior(HitTestMode.Default).transition(this.routeTransition('readerLayout'))
        } else {
          Column() {
            ReaderLayoutEditor({ current: this.readerConfig, section: this.readerLayoutRoute,
               appStyle: this.currentPage === 'settings' ? this.activeAppColors() : null,
               appGlassLevel: this.appNavBlur(), reduceMotion: this.reduceAppMotion(),
              colors: this.activeReaderPalette(), topInset: this.readerLayoutTopPadding(), bottomInset: this.settingsGestureInset(),
              title: this.currentPage === 'reader' ? this.contentTitle : '',
              chapterOpening: this.currentPage === 'reader' ? formatReaderChapterTitle(this.contentTitle) : '灯火',
              subtitle: this.currentPage === 'reader' ? this.readerBandSubtitle() : '',
              excerpt: this.currentPage === 'reader' ? (this.contentParagraphs[0]?.slice(0, 100) ?? '') : '',
              customFont: this.resolvedReaderFont(), saving: this.readerConfigSaving, saveError: this.readerLayoutError,
              close: (): void => this.backReaderLayout(), confirm: (config: ReaderConfig): void => { this.confirmReaderLayout(config); }
            })
          }.width('100%').height('100%').constraintSize({ maxWidth: appDialogMaxWidth(this.availableWidth) }).clip(true)
            .transition(this.routeTransition('readerLayout'))
        }
      }.width('100%').attributeModifier(new SettingsOverlayEdgeLayout(
        this.usesSettingsEdgeLayout() && !this.keyboardVisible)).hitTestBehavior(HitTestMode.Default)
        .transition(appNoticeTransition(this.reduceAppMotion()))
    }
  }

  private backupAvailable(): boolean {
    return this.shelfReady && this.sourceReady && this.readerConfigReady && !this.shelfSaving && !this.sourceSaving &&
      !this.readerConfigSaving && !this.readerAssetBusy && !this.cacheClearing && !this.cacheOperationBlocked();
  }

  private clearBackupPreview(): void {
    this.backupPreview = null;
    this.backupRows = [];
    this.backupSelection = [];
  }

  private setBackupSection(id: BackupSection, selected: boolean): void {
    const next = this.backupSelection.filter(section => section !== id);
    if (selected) next.push(id);
    this.backupSelection = next;
  }

  private selectableBackupSections(): BackupSection[] {
    return this.backupRows.filter(row => row.count > 0).map(row => row.id);
  }

  private async operateBackup(operation: string): Promise<void> {
    if (this.backupBusy || !this.backupAvailable()) return;
    this.backupBusy = true;
    this.backupMessage = '';
    try {
      const context = this.getUIContext().getHostContext() as common.UIAbilityContext;
      const service = new LocalBackupService(context, this.browserSession.dataStore(context));
      if (operation === 'export') {
        if (await service.selectExport()) this.showOperationNotice('本地 ZIP 备份已导出');
      } else if (operation === 'preview') {
        this.clearBackupPreview();
        const preview = await service.selectPreview(this.readerConfig);
        if (preview === null) return;
        this.backupRows = backupSections(preview);
        this.backupSelection = preview.android ? [] : this.selectableBackupSections().filter(id => id !== 'reader' && id !== 'settings');
        this.backupPreview = preview;
      } else if (operation === 'merge' && this.backupPreview !== null && this.backupSelection.length > 0) {
        const selection = this.backupSelection.slice();
        if (selection.includes('subscriptions') || selection.includes('favorites')) this.subscriptionStartup = null;
        let restored: BackupMergeResult | null = null;
        try {
          restored = await service.merge(this.backupPreview, selection);
        } finally {
          if (restored?.shelfBooks != null) {
            await this.loadShelf(restored.shelfBooks);
            this.showImportedShelfBooks();
          } else if (restored === null && (selection.includes('books') || selection.includes('localBooks'))) {
            await this.loadShelf();
          }
          if (selection.includes('sources')) {
            this.importedSources = await this.sourceStore?.loadSources() ?? [];
            this.rebuildSourceIndex();
            this.syncSearchSources();
            this.refreshSourceGroups();
            await this.refreshSourceAuthLabels();
          }
          if (selection.includes('bookmarks') || selection.includes('localBooks')) this.bookmarksReady = false;
          if (selection.includes('reader')) await this.loadReaderConfig();
          if (selection.includes('settings')) {
            await this.loadAppAppearance();
            await this.loadAppWallpaper();
            await this.loadShelfDisplay();
            await this.loadBrowserPreferences();
            await this.loadSpeechSettings();
          }
          if (selection.includes('settings') || selection.includes('browserBookmarks')) {
            this.browserSession.execute('reload-backup-settings');
          }
          if (selection.includes('rules')) await this.loadReplaceRules();
        }
        this.clearBackupPreview();
        if (restored.shelfBooks !== null) this.queueImportedBookDetails(restored.shelfBooks);
        const skippedBookmarks = restored.skippedBookmarks;
        this.showOperationNotice(skippedBookmarks === 0 ? '已恢复所选项目' :
          `已恢复所选项目，跳过 ${skippedBookmarks} 条未匹配到本机书架的书签`);
      }
    } catch (error) {
      this.backupMessage = error instanceof Error && /^(?:备份|无法识别|合并失败|JSON 备份)/.test(error.message) ?
        error.message : '本地备份操作失败，请检查文件和本机存储';
    } finally {
      this.backupBusy = false;
      void this.fillImportedBookDetails();
    }
  }

  @Builder
  private buildBackupSectionRow(row: BackupSectionRow) {
    Row({ space: 12 }) {
      Column({ space: 4 }) {
        Text(row.id === 'reader' && row.count > 0 ?
          (this.backupPreview?.assets.length ? `${row.label} · 含 ${this.backupPreview.assets.length} 个资源` : row.label) :
          `${row.label} · ${row.count > 0 ? row.count : '无可恢复数据'}`)
          .width('100%').fontSize(14).fontColor(this.activeAppColors().text)
        if (row.files.length > 0) {
          Text(row.files.join('、')).width('100%').fontSize(12).fontColor(this.activeAppColors().secondary)
        }
      }.layoutWeight(1).alignItems(HorizontalAlign.Start)
      Toggle({ type: ToggleType.Switch, isOn: this.backupSelection.includes(row.id) })
        .accessibilityText(row.label).enabled(!this.backupBusy && row.count > 0)
        .onChange((selected: boolean) => { this.setBackupSection(row.id, selected); })
    }.width('100%').constraintSize({ minHeight: 46 })
  }

  @Builder
  private buildLocalBackupPage() {
    Column({ space: 14 }) {
      this.buildBackHeader('本地备份')
      Scroll() {
        Column({ space: 12 }) {
          Text('备份书架与进度、本机 TXT／EPUB、网页书、书签、书源、订阅、替换规则、朗读音源、阅读及 App 全局设置。')
            .width('100%').fontSize(14).lineHeight(22).fontColor(this.activeAppColors().text)
          Text('用系统文件选择器保存 ZIP。支持恢复新版 ZIP、旧版鸿蒙 JSON 和安卓版阅读 ZIP。')
            .width('100%').fontSize(12).lineHeight(19).fontColor(this.activeAppColors().secondary)
          Text('ZIP 未加密，含私人阅读资料和源配置。登录会话、浏览历史和可重新下载的缓存留在原设备。分享前请检查手工填写的请求头和带参数的网址。')
            .width('100%').fontSize(12).lineHeight(19).fontColor(this.activeAppColors().secondary)
          Button('导出鸿蒙备份', { buttonStyle: ButtonStyleMode.NORMAL }).attributeModifier(this.actionGlass()).width('100%').enabled(!this.backupBusy && this.backupAvailable())
            .onClick((): void => { this.operateBackup('export'); })
          Button('选择本地备份', { buttonStyle: ButtonStyleMode.NORMAL }).attributeModifier(this.actionGlass()).width('100%').enabled(!this.backupBusy && this.backupAvailable())
            .onClick((): void => { this.operateBackup('preview'); })
          if (this.backupPreview !== null) {
            Column({ space: 10 }) {
              Text(this.backupPreview.android ? '安卓版备份预览' : '鸿蒙版备份预览')
                .width('100%').fontWeight(FontWeight.Medium)
              Text('勾选恢复项目后合并到对应位置。').width('100%').fontSize(14)
              Row({ space: 10 }) {
                Button('全选', { buttonStyle: ButtonStyleMode.NORMAL }).attributeModifier(this.actionGlass()).enabled(!this.backupBusy && this.selectableBackupSections().length > 0)
                  .onClick(() => { this.backupSelection = this.selectableBackupSections(); })
                Button('清空选择', { buttonStyle: ButtonStyleMode.NORMAL }).attributeModifier(this.actionGlass()).enabled(!this.backupBusy && this.backupSelection.length > 0)
                  .onClick(() => { this.backupSelection = []; })
              }.width('100%')
              ForEach(this.backupRows, (row: BackupSectionRow) => {
                this.buildBackupSectionRow(row)
              }, (row: BackupSectionRow) => row.id)
              if (this.backupPreview.omittedBookmarks > 0) {
                Text(`有 ${this.backupPreview.omittedBookmarks} 条书签无法通过此备份迁移`).width('100%').fontSize(13)
              }
              if (this.backupPreview.omittedSources > 0 || this.backupPreview.omittedRules > 0) {
                Text(`已跳过 ${this.backupPreview.omittedSources} 个无效书源、${this.backupPreview.omittedRules} 条无效替换规则`)
                  .width('100%').fontSize(13)
              }
              if (this.backupPreview.omittedBooks > 0) {
                Text(`有 ${this.backupPreview.omittedBooks} 本书无法通过此备份迁移`).width('100%').fontSize(13)
              }
              if ((this.backupPreview.omittedFavorites ?? 0) > 0) {
                Text(`已跳过 ${this.backupPreview.omittedFavorites ?? 0} 条无法迁移的订阅收藏`).width('100%').fontSize(13)
              }
              if (this.backupPreview.android && (this.backupPreview.data.bookmarks?.length ?? 0) > 0) {
                Text('书签需要匹配本机书架。若书还未迁移，请同时勾选书架。').width('100%').fontSize(13).lineHeight(19)
              }
              if (this.backupPreview.data.books.length > 0) {
                Text(this.backupPreview.android ? '保留较新的阅读章节，安卓章内位置从章首恢复。' :
                  '同一本书保留较新的进度，翻页模式一致时恢复章内位置。')
                  .width('100%').fontSize(13).lineHeight(19)
              }
              if ((this.backupPreview.unsupportedFiles?.length ?? 0) > 0) {
                Text(`跳过 ${this.backupPreview.unsupportedFiles?.length ?? 0} 个暂不支持的文件`)
                  .width('100%').fontSize(13).fontColor(this.activeAppColors().secondary)
                Text(this.backupPreview.unsupportedFiles?.slice(0, 5).join('、') ?? '')
                  .width('100%').fontSize(12).maxLines(3).textOverflow({ overflow: TextOverflow.Ellipsis })
              }
              Row({ space: 10 }) {
                Button('取消预览', { buttonStyle: ButtonStyleMode.NORMAL }).attributeModifier(this.actionGlass()).layoutWeight(1).enabled(!this.backupBusy)
                  .onClick(() => { this.clearBackupPreview(); })
                Button(this.backupSelection.length ? `恢复所选 (${this.backupSelection.length})` : '恢复所选', { buttonStyle: ButtonStyleMode.NORMAL })
                  .attributeModifier(this.actionGlass(true)).layoutWeight(1)
                  .enabled(!this.backupBusy && this.backupAvailable() && this.backupSelection.length > 0)
                  .onClick(() => { this.operateBackup('merge'); })
              }.width('100%')
            }.width('100%').padding(16).borderRadius(APP_CARD_RADIUS).backgroundColor(this.activeAppColors().panel)
          }
          if (this.backupBusy) {
            LoadingProgress().width(24).height(24)
          }
          if (this.backupMessage) {
            Text(this.backupMessage).width('100%').fontSize(14)
              .fontColor('#FFC23B30')
          }
        }.width('100%').padding({ top: 16, bottom: 18 + this.settingsGestureInset() })
      }.layoutWeight(1).width('100%').align(Alignment.Top).scrollBar(BarState.Off)
    }.width('100%').height('100%').padding({ left: contentInset(this.availableWidth), right: contentInset(this.availableWidth),
        top: this.mainPageTopPadding() })
  }

  @Builder
  private buildReaderMotionSetting() {
    this.readerBehaviorToggle('减少动效', this.readerConfig.reduceMotion, 'motion')
    if (this.systemReduceMotion) {
      Text('系统已关闭动画').fontSize(12).fontColor(this.readerMenuPalette().secondary)
    }
  }

  private async installSpeechVoice(): Promise<void> {
    if (this.speechSettingsBusy || this.speechSettings.voice === 0) return;
    this.speechSettingsBusy = true;
    try {
      const installed = await downloadSpeechVoice(this.speechSettings.voice);
      this.getUIContext().getPromptAction().showToast({ message: installed ? '所选离线音色已安装' : '请在系统窗口确认下载' });
    } catch (_) {
      this.speechSettingsMessage = '此设备暂无法下载所选离线音色';
    } finally {
      this.speechSettingsBusy = false;
    }
  }

  private speechTimerLabel(minutes: number): string {
    return minutes === 0 ? '关闭定时' : `${minutes} 分钟`;
  }

  @Builder
  private speechHeading(title: string, detail: string) {
    Column({ space: 6 }) {
      Text(title).width('100%').fontSize(20).fontWeight(FontWeight.Bold).fontColor(this.activeAppColors().text)
      Text(detail).width('100%').fontSize(14).fontColor(this.activeAppColors().secondary)
    }.width('100%').alignItems(HorizontalAlign.Start)
  }

  private speechSectionBackground(manage: boolean): string {
    return manage || this.useDarkAppearance() ? this.activeAppColors().panel : '#FFFFFFFF';
  }

  @Builder
  private buildSpeechSettings(manage: boolean = true) {
    Column({ space: 12 }) {
      Column({ space: 12 }) {
        Text('当前朗读音源').width('100%').fontSize(20).fontWeight(FontWeight.Bold).fontColor(this.activeAppColors().text)
        Text(this.speechSourceName()).width('100%').fontSize(14).fontColor(this.activeAppColors().secondary)
        if (manage) {
          Button('管理音源', { buttonStyle: ButtonStyleMode.NORMAL })
            .attributeModifier(this.actionGlass()).width('100%')
            .constraintSize({ minHeight: 46 }).onClick(() => this.openSpeechSources())
        } else {
          Text('可在「我的 → 文字朗读」更换音源。').width('100%').fontSize(14)
            .fontColor(this.activeAppColors().secondary)
        }
      }.width('100%').padding(16).borderRadius(APP_CARD_RADIUS).backgroundColor(this.speechSectionBackground(manage))
      Column({ space: 12 }) {
        this.speechHeading('系统声音', '仅在使用系统朗读时生效，更改后下次启动朗读生效。')
        Row({ space: 8 }) {
          Text('系统音色').layoutWeight(1).fontSize(16).fontColor(this.activeAppColors().text)
          Select(SPEECH_VOICE_LABELS.map((label: string): SelectOption => ({ value: label })))
            .attributeModifier(this.optionGlass())
            .selected(this.speechSettings.voice).value(SPEECH_VOICE_LABELS[this.speechSettings.voice])
            .constraintSize({ minHeight: 44 }).accessibilityDescription('朗读声音').enabled(!this.speechSettingsBusy)
            .onSelect((index: number) => this.setSpeechSettings(index, this.speechSettings.timerMinutes))
        }.width('100%')
        Button('下载所选离线音色', { buttonStyle: ButtonStyleMode.NORMAL })
          .attributeModifier(this.actionGlass()).width('100%')
          .constraintSize({ minHeight: 44 })
          .enabled(this.speechSettings.voice > 0 && !this.speechSettingsBusy).onClick(() => this.installSpeechVoice())
      }.width('100%').padding(16).borderRadius(APP_CARD_RADIUS).backgroundColor(this.speechSectionBackground(manage))
      Column({ space: 12 }) {
        this.speechHeading('播放偏好', '语速更改从下一句生效，可设置定时停止或连续朗读。')
        Row({ space: 8 }) {
          Text('朗读语速').layoutWeight(1).fontSize(16).fontColor(this.activeAppColors().text)
          Select(SPEECH_RATES.map((rate: number): SelectOption => ({ value: `${rate}×` })))
            .attributeModifier(this.optionGlass())
            .selected(SPEECH_RATES.indexOf(this.speechSettings.speed ?? 1)).value(`${this.speechSettings.speed ?? 1}×`)
            .constraintSize({ minHeight: 44 }).accessibilityDescription('朗读语速').enabled(!this.speechSettingsBusy)
            .onSelect((index: number) => this.setSpeechSettings(this.speechSettings.voice,
              this.speechSettings.timerMinutes, SPEECH_RATES[index]))
        }.width('100%')
        Row({ space: 8 }) {
          Text('定时停止').layoutWeight(1).fontSize(16).fontColor(this.activeAppColors().text)
          Select(SPEECH_TIMER_OPTIONS.map((minutes: number): SelectOption => ({ value: this.speechTimerLabel(minutes) })))
            .attributeModifier(this.optionGlass())
            .selected(SPEECH_TIMER_OPTIONS.indexOf(this.speechSettings.timerMinutes)).value(this.speechTimerLabel(this.speechSettings.timerMinutes))
            .constraintSize({ minHeight: 44 }).accessibilityDescription('朗读定时停止').enabled(!this.speechSettingsBusy)
            .onSelect((index: number) => this.setSpeechSettings(this.speechSettings.voice, SPEECH_TIMER_OPTIONS[index]))
        }.width('100%')
        Row({ space: 8 }) {
          Text('读完自动继续下一章').layoutWeight(1).fontSize(16).fontColor(this.activeAppColors().text)
          Toggle({ type: ToggleType.Switch, isOn: this.speechSettings.continuous ?? true })
            .selectedColor(this.activeAppColors().accent)
            .responseRegion({ x: 0, y: '-25%', width: '100%', height: '150%' }).enabled(!this.speechSettingsBusy)
            .accessibilityText('读完自动继续下一章')
            .onChange((enabled: boolean) => this.setSpeechSettings(this.speechSettings.voice,
              this.speechSettings.timerMinutes, this.speechSettings.speed ?? 1, enabled))
        }.width('100%').constraintSize({ minHeight: 44 })
      }.width('100%').padding(16).borderRadius(APP_CARD_RADIUS).backgroundColor(this.speechSectionBackground(manage))
      if (this.speechSettingsMessage.length > 0) {
        Text(this.speechSettingsMessage).width('100%').fontSize(14).fontColor(this.activeAppColors().text)
      }
    }.width('100%').alignItems(HorizontalAlign.Start)
  }

  @Builder
  private speechAction(label: string, primary: boolean, ready: () => boolean, action: () => void) {
    Button(label, { buttonStyle: ButtonStyleMode.NORMAL })
      .attributeModifier(this.actionGlass(primary)).width('100%')
      .constraintSize({ minHeight: primary ? 46 : 44 }).fontSize(14)
      .enabled(ready()).onClick(action)
  }

  @Builder
  private buildSpeechSources() {
    Column({ space: 12 }) {
      Column({ space: 10 }) {
        Text('系统朗读').width('100%').fontSize(20).fontWeight(FontWeight.Bold).fontColor(this.activeAppColors().text)
        Text(this.speechSettings.sourceId ? '不使用网络音源时，可切回系统语音。' : '当前使用 · 不发送正文给网络音源')
          .width('100%').fontSize(14).fontColor(this.activeAppColors().secondary)
        if (this.speechSettings.sourceId) {
          this.speechAction('切换到系统朗读', true, () => !this.speechSourceBusy && !this.speechSettingsBusy, () => this.selectSpeechSource(''))
        }
      }.width('100%').padding(16).borderRadius(APP_CARD_RADIUS).backgroundColor(this.activeAppColors().panel)
      Column({ space: 10 }) {
        this.speechHeading('导入网络音源', '支持 Legado HTTP 朗读音源。启用后，朗读文字会发送到所选服务；试听只发送固定示例，并会替换正在播放的内容。')
        this.speechAction('导入本地音源 JSON', true, () => !this.speechSourceBusy,
          () => this.updateSpeechSources(() => this.speechSourceStore().importFile(), '已读取本地音源'))
        Row({ space: 8 }) {
          Button('从链接导入', { buttonStyle: ButtonStyleMode.NORMAL })
            .attributeModifier(this.actionGlass()).layoutWeight(1).constraintSize({ minHeight: 44 })
            .accessibilitySelected(this.speechSourceInputMode === 'url').enabled(!this.speechSourceBusy)
            .onClick(() => { this.speechSourceInput = ''; this.speechSourceInputMode = 'url'; })
          Button('粘贴 JSON', { buttonStyle: ButtonStyleMode.NORMAL })
            .attributeModifier(this.actionGlass()).layoutWeight(1).constraintSize({ minHeight: 44 })
            .accessibilitySelected(this.speechSourceInputMode === 'json').enabled(!this.speechSourceBusy)
            .onClick(() => { this.speechSourceInput = ''; this.speechSourceInputMode = 'json'; })
        }.width('100%')
        if (this.speechSourceInputMode === 'url') {
          TextInput({ text: this.speechSourceInput, placeholder: 'HTTP 或 HTTPS 音源 JSON 链接' })
            .type(InputType.URL).width('100%').constraintSize({ minHeight: 48 }).enabled(!this.speechSourceBusy)
            .fontColor(this.activeAppColors().text).backgroundColor(this.activeAppColors().background)
            .accessibilityText('音源 JSON 链接').onChange((value: string) => { this.speechSourceInput = value; })
        } else if (this.speechSourceInputMode === 'json') {
          TextArea({ text: this.speechSourceInput, placeholder: '粘贴单个或多个 Legado HTTP 朗读音源' }).barState(BarState.Off)
            .height(132).width('100%').enabled(!this.speechSourceBusy)
            .fontColor(this.activeAppColors().text).backgroundColor(this.activeAppColors().background)
            .accessibilityText('朗读音源 JSON').onChange((value: string) => { this.speechSourceInput = value; })
        }
        if (this.speechSourceInputMode) {
          this.speechAction('确认导入音源', true, () => !this.speechSourceBusy && this.speechSourceInput.trim().length > 0, () => {
            const input = this.speechSourceInput;
            const mode = this.speechSourceInputMode;
            this.updateSpeechSources(() => mode === 'url' ? this.speechSourceStore().importUrl(input) :
              this.speechSourceStore().importJson(input), '音源已导入');
          })
          this.speechAction('取消', false, () => !this.speechSourceBusy,
            () => { this.speechSourceInputMode = ''; this.speechSourceInput = ''; })
        }
      }.width('100%').padding(16).borderRadius(APP_CARD_RADIUS).backgroundColor(this.activeAppColors().panel)
      if (this.speechSourceBusy) LoadingProgress().width(28).height(28).accessibilityText('正在处理音源')
      if (this.speechSourceMessage.length > 0 || this.speechSettingsMessage.length > 0) {
        Text(this.speechSourceMessage || this.speechSettingsMessage).width('100%').fontSize(15)
          .fontColor(this.activeAppColors().text).padding(12).borderRadius(APP_CARD_RADIUS).backgroundColor(this.activeAppColors().panel)
      }
      Text(`已导入音源 · ${this.speechSources.length}`).width('100%').fontSize(20)
        .fontWeight(FontWeight.Bold).fontColor(this.activeAppColors().text)
      Text(this.speechSources.length === 0 ? '暂无网络音源，仍可以使用系统朗读。' : '选定音源后会在下次启动朗读时使用。')
        .width('100%').fontSize(14).fontColor(this.activeAppColors().secondary)
      ForEach(this.speechSources, (source: SpeechSource) => {
        this.buildSpeechSourceRow(source)
      }, (source: SpeechSource) => source.id + ':' + (source.lastUpdateTime ?? 0))
    }.width('100%').alignItems(HorizontalAlign.Start)
  }

  @Builder
  private buildSpeechSourceRow(source: SpeechSource) {
    Column({ space: 8 }) {
      Text(source.name).width('100%').fontSize(17).fontWeight(FontWeight.Medium).fontColor(this.activeAppColors().text)
      if (source.id === this.speechSettings.sourceId) {
        Text('当前使用').width('100%').fontSize(14).fontColor(this.activeAppColors().secondary)
      }
      if (speechSourceUnsupported(source).length > 0) {
        Text(speechSourceUnsupported(source)).width('100%').fontSize(14).fontColor(this.activeAppColors().secondary)
      } else if (source.id !== this.speechSettings.sourceId) {
        this.speechAction('设为朗读音源', true, () => !this.speechSourceBusy && !this.speechSettingsBusy,
          () => this.selectSpeechSource(source.id))
      }
      Row({ space: 8 }) {
        Button('试听固定示例', { buttonStyle: ButtonStyleMode.NORMAL })
          .attributeModifier(this.actionGlass()).layoutWeight(1).constraintSize({ minHeight: 44 })
          .accessibilityDescription(source.name).enabled(!this.speechSourceBusy && speechSourceUnsupported(source).length === 0)
          .onClick(() => { NativeAudioService.shared.previewSpeechSource(source); })
        Button('删除', { buttonStyle: ButtonStyleMode.NORMAL })
          .attributeModifier(this.actionGlass()).constraintSize({ minHeight: 44 })
          .accessibilityText(`删除音源：${source.name}`).enabled(!this.speechSourceBusy && !this.speechSettingsBusy)
          .onClick(() => this.confirmRemoveSpeechSource(source))
      }.width('100%')
    }.width('100%').padding(16).borderRadius(APP_CARD_RADIUS).backgroundColor(this.activeAppColors().panel)
  }

  private surfaceSeparator(): string {
    return this.useDarkAppearance() ? '#20FFFFFF' : '#19000000';
  }

  private contentGroupTint(): string {
    const panel = this.activeAppColors().panel;
    return this.useDarkAppearance() ? `#66${panel.slice(-6)}` : panel;
  }

  private settingsEntryIcon(title: string): string {
    switch (title) {
      case '书源管理': return 'toc';
      case '书架管理': return 'book';
      case '主题': return 'palette';
      case '阅读设置': return 'appearance';
      case '文字朗读': return 'speech';
      case '替换规则': return 'switch';
      case '本地备份': return 'archive';
      case '下载管理器': return 'download';
      case '缓存管理': return 'storage';
      case '浏览器设置': return 'globe';
      default: return 'info';
    }
  }

  @Builder
  private buildSettingsEntry(title: string, summary: string, action: () => void) {
    Button({ type: ButtonType.Normal, buttonStyle: ButtonStyleMode.TEXTUAL }) {
      Row({ space: 12 }) {
        AppSymbol({ icon: appActionSymbol(this.settingsEntryIcon(title)), glyphSize: 22,
          color: this.activeAppColors().icon ?? this.activeAppColors().accent })
        Column({ space: 3 }) {
          Text(title).fontSize('16fp').fontWeight(FontWeight.Medium).fontColor(this.activeAppColors().text)
          Text(summary).fontSize('13fp').fontColor(this.activeAppColors().secondary)
        }.layoutWeight(1).alignItems(HorizontalAlign.Start)
        AppSymbol({ icon: $r('sys.symbol.chevron_right'), glyphSize: 16, color: this.activeAppColors().icon ?? this.activeAppColors().secondary })
      }.width('100%').padding({ left: 16, right: 16, top: 10, bottom: 10 })
    }.width('100%').constraintSize({ minHeight: 58 }).padding(0)
      .attributeModifier(new AppActionRow(this.appNavBlur(), this.activeAppColors().background, 0,
        this.reduceAppMotion())).accessibilityText(title)
      .accessibilityDescription(summary).onClick(action)
  }

  @Builder
  private buildSettingsDivider() {
    Divider().color(this.surfaceSeparator()).margin({ left: 50, right: 16 })
  }

  @Builder
  private buildShelfDisplaySettings() {
    Column({ space: 14 }) {
      Row({ space: 12 }) {
        Text('展示方式').layoutWeight(1).fontSize(16).fontColor(this.activeAppColors().text)
        Select([{ value: '封面网格' }, { value: '列表' }])
          .attributeModifier(this.optionGlass())
          .selected(this.shelfDisplay.grid ? 0 : 1).value(this.shelfDisplay.grid ? '封面网格' : '列表')
          .constraintSize({ minHeight: 46 }).accessibilityDescription('书架展示方式')
          .enabled(!this.shelfDisplayLoading && !this.shelfDisplaySaving)
          .onSelect((index: number) => this.setShelfDisplay(index === 0, this.shelfDisplay.columns))
      }.width('100%')
      if (this.shelfDisplay.grid) {
        Row({ space: 12 }) {
          Text('封面列数').layoutWeight(1).fontSize(16).fontColor(this.activeAppColors().text)
          Select(SHELF_COLUMN_OPTIONS.map((count: number): SelectOption => ({ value: `${count} 列` })))
            .attributeModifier(this.optionGlass())
            .selected(SHELF_COLUMN_OPTIONS.indexOf(this.shelfDisplay.columns)).value(`${this.shelfDisplay.columns} 列`)
            .constraintSize({ minHeight: 46 }).accessibilityDescription('封面列数')
            .enabled(!this.shelfDisplayLoading && !this.shelfDisplaySaving)
            .onSelect((index: number) => this.setShelfDisplay(true, SHELF_COLUMN_OPTIONS[index]))
        }.width('100%')
        Text('点封面打开书籍，长按可查看详情或目录。窄窗口会自动减少列数。')
          .width('100%').fontSize(13).fontColor(this.activeAppColors().secondary)
      }
      Divider().color(this.activeAppColors().background)
      Row({ space: 12 }) {
        Text('最近阅读封面轮播').layoutWeight(1).fontSize(16).fontColor(this.activeAppColors().text)
        Toggle({ type: ToggleType.Switch, isOn: this.shelfDisplay.recentCarousel !== false })
          .enabled(!this.shelfDisplayLoading && !this.shelfDisplaySaving)
          .accessibilityText('最近阅读封面轮播')
          .onChange((value: boolean) => this.setShelfDisplay(this.shelfDisplay.grid, this.shelfDisplay.columns, undefined, value))
      }.width('100%').constraintSize({ minHeight: 48 })
      Divider().color(this.activeAppColors().background)
      Row({ space: 12 }) {
        Column({ space: 4 }) {
          Text('临时阅读记录').fontSize(16).fontColor(this.activeAppColors().text)
          Text(`最近阅读 ${this.recentReading.length} 条，未入架书籍的临时进度保留 7 天`)
            .fontSize(13).fontColor(this.activeAppColors().secondary)
        }.layoutWeight(1)
        Button('清理', { buttonStyle: ButtonStyleMode.NORMAL })
          .constraintSize({ minHeight: 44 }).fontSize(14)
          .fontColor(this.activeAppColors().text)
          .attributeModifier(this.appControlGlass<ButtonAttribute>(this.activeAppColors().panel))
          .enabled(this.recentReading.some((entry: RecentReadingEntry): boolean => !entry.shelved))
          .onClick(() => { void this.clearTemporaryReading(); })
      }.width('100%')
      Divider().color(this.activeAppColors().background)
      Row({ space: 12 }) {
        Column({ space: 4 }) {
          Text('智感握姿').fontSize(16).fontColor(this.activeAppColors().text)
          Text(supportsShelfSmartReach() ? '续读按钮随左手或右手握持移动' : '当前设备固定在右侧')
            .fontSize(13).fontColor(this.activeAppColors().secondary)
        }.layoutWeight(1).alignItems(HorizontalAlign.Start)
        Toggle({ type: ToggleType.Switch, isOn: this.shelfDisplay.smartReach === true && supportsShelfSmartReach() })
          .enabled(supportsShelfSmartReach() && !this.shelfDisplayLoading && !this.shelfDisplaySaving)
          .accessibilityText('智感握姿')
          .onChange((value: boolean) => this.setShelfDisplay(this.shelfDisplay.grid, this.shelfDisplay.columns, value))
      }.width('100%').constraintSize({ minHeight: 48 })
      if (this.shelfDisplayError) {
        Text(this.shelfDisplayError).width('100%').fontSize(13).fontColor(this.activeAppColors().text)
      }
    }.width('100%').padding(16).borderRadius(APP_CARD_RADIUS).backgroundColor(this.activeAppColors().panel)
  }

  private async loadSubscriptionDisplay(): Promise<void> {
    try {
      this.subscriptionColumns = await new SubscriptionDisplayStore(this.appearanceContext()).load();
    } catch (_) {
      this.subscriptionDisplayError = '无法读取订阅布局设置';
    } finally {
      this.subscriptionDisplayLoading = false;
      this.subscriptionDisplayBusy = false;
    }
  }

  private async setSubscriptionColumns(columns: number): Promise<void> {
    if (this.subscriptionDisplayBusy || columns === this.subscriptionColumns ||
      !SUBSCRIPTION_COLUMN_OPTIONS.includes(columns)) return;
    this.subscriptionDisplayBusy = true;
    this.subscriptionDisplayError = '';
    try {
      await new SubscriptionDisplayStore(this.appearanceContext()).save(columns);
      this.subscriptionColumns = columns;
      this.subscriptionOffset = 0;
    } catch (_) {
      this.subscriptionDisplayError = '无法保存订阅布局设置，请重试';
    } finally {
      this.subscriptionDisplayBusy = false;
    }
  }

  @Builder
  private buildSubscriptionDisplaySettings() {
    Column({ space: 8 }) {
      Row({ space: 12 }) {
        Text('订阅图标列数').layoutWeight(1).fontSize('16fp').fontColor(this.activeAppColors().text)
        Select(SUBSCRIPTION_COLUMN_OPTIONS.map((count: number): SelectOption => ({ value: `${count} 列` })))
          .attributeModifier(this.optionGlass()).selected(SUBSCRIPTION_COLUMN_OPTIONS.indexOf(this.subscriptionColumns))
          .value(`${this.subscriptionColumns} 列`).constraintSize({ minHeight: 46 })
          .enabled(!this.subscriptionDisplayBusy).accessibilityText('订阅图标列数')
          .onSelect((index: number) => this.setSubscriptionColumns(SUBSCRIPTION_COLUMN_OPTIONS[index]))
      }.width('100%')
      if (this.subscriptionDisplayError) {
        Text(this.subscriptionDisplayError).width('100%').fontSize('13fp').fontColor(this.activeAppColors().secondary)
      }
    }.width('100%').padding(16).borderRadius(APP_CARD_RADIUS).backgroundColor(this.activeAppColors().panel)
  }

  @Builder
  private buildSettingsPage() {
    Stack({ alignContent: Alignment.Top }) {
      ForEach([this.settingsSection], (section: string) => {
        Column() { this.buildSettingsContent(section) }.width('100%').height('100%')
          .transition(this.routeTransition('settings', true))
      }, (section: string): string => section)
    }.width('100%').height('100%')
  }

  @Builder
  private buildSettingsContent(section: string) {
    Column({ space: 14 }) {
      if (section) {
        this.buildBackHeader(section === 'reading' ? '阅读设置' : section === 'speechSources' ?
          '管理音源' : section === 'speech' ? '文字朗读' : section === 'about' ? 'App 说明' :
          section === 'shelf' ? '书架管理' : section === 'browser' ? '浏览器' : '缓存管理')
        Scroll() {
          Column({ space: 14 }) {
            if (section === 'reading') {
              this.buildChapterPrefetchSettings()
              this.readerBehaviorToggle('长按选择文本', this.readerConfig.selectText !== false, 'selection')
              this.buildReaderMotionSetting()
              this.buildReaderLayoutEntry()
              this.buildReaderAssetSettings()
              if (this.readerConfigMessageIsError || this.readerConfigMessage === '阅读主题已导入') {
                Text(this.readerConfigMessage).fontSize(12)
                  .fontColor(this.readerConfigMessageIsError ? '#FFC23B30' : this.activeAppColors().text)
              }
            } else if (section === 'speech') {
              this.buildSpeechSettings()
            } else if (section === 'speechSources') {
              this.buildSpeechSources()
            } else if (section === 'about') {
              AppAbout({ colors: this.activeAppColors(), glassLevel: this.appNavBlur(), reduceMotion: this.reduceAppMotion() })
            } else if (section === 'shelf') {
              this.buildShelfDisplaySettings()
            } else if (section === 'browser') {
              BrowserSettings({ colors: this.activeAppColors(), glassLevel: this.appNavBlur(),
                reduceMotion: this.reduceAppMotion(), config: this.browserPreferences,
                currentAddress: this.browserSession.address, clearCache: (): boolean => this.clearBrowserCache(),
                 openSection: (section: string): void => this.openBrowserSectionFromSettings(section),
                 importBookmarks: (entries: BrowserEntry[]): Promise<BrowserBookmarkMerge> =>
                   this.browserSession.importBookmarks(this.getUIContext().getHostContext() as common.UIAbilityContext, entries),
                update: (value: BrowserPreferences): void => { this.saveBrowserPreferences(value); } })
              if (this.browserPreferencesError) {
                Text(this.browserPreferencesError).fontColor(this.activeAppColors().secondary).fontSize(13)
              }
            } else {
              this.buildCacheSettings()
            }
          }.width('100%').constraintSize({ maxWidth: 760 }).padding({ bottom: 16 + this.settingsGestureInset() })
        }.width('100%').layoutWeight(1).align(Alignment.Top).scrollBar(BarState.Off)
      } else {
        if (this.readerSection.length === 0) this.buildRootHeader('我的')
        else this.buildBackHeader('设置与缓存')
        Scroll(this.settingsScroller) {
          Column({ space: 8 }) {
            if (this.readerSection.length === 0) {
              Column() {
                this.buildSettingsEntry('书源管理', '导入、编辑与管理书源', () => this.openSourceManager('settings'))
              }.width('100%').borderRadius(APP_CARD_RADIUS).clip(true).backgroundColor(this.contentGroupTint())
            }
            Text('显示与阅读').width('100%').fontSize(13).fontColor(this.activeAppColors().secondary)
              .padding({ left: 12, top: 4 })
            Column() {
              if (this.readerSection.length === 0) {
                this.buildSettingsEntry('书架管理', this.shelfDisplay.grid ? `封面网格 · ${this.shelfDisplay.columns} 列` : '列表',
                  () => { this.settingsSection = 'shelf'; })
                this.buildSettingsDivider()
              }
              this.buildSettingsEntry('主题', APPEARANCE_LABELS[this.appAppearance.mode], () => this.openThemePage())
              this.buildSettingsDivider()
              this.buildSettingsEntry('阅读设置', '排版、阅读动效与主题导入', () => { this.settingsSection = 'reading'; })
              this.buildSettingsDivider()
              this.buildSettingsEntry('文字朗读', '音源、系统声音、语速与定时', () => {
                this.settingsSection = 'speech';
                this.loadSpeechSettings();
                this.updateSpeechSources(() => this.speechSourceStore().load(), '');
              })
            }.width('100%').borderRadius(APP_CARD_RADIUS).clip(true).backgroundColor(this.contentGroupTint())
            Text('数据与存储').width('100%').fontSize(13).fontColor(this.activeAppColors().secondary)
              .padding({ left: 12, top: 12 })
            Column() {
              this.buildSettingsEntry('替换规则', '管理正文和标题的替换规则', () => {
                this.currentPage = 'replaceRules';
                this.loadReplaceRules();
              })
              this.buildSettingsDivider()
              this.buildSettingsEntry('本地备份', '导入与导出阅读数据', () => {
                this.backupMessage = '';
                this.currentPage = 'localBackup';
              })
              this.buildSettingsDivider()
              this.buildSettingsEntry('下载管理器', '下载进度、失败重试与导出', () => this.openBookDownloads(false))
              this.buildSettingsDivider()
              this.buildSettingsEntry('缓存管理', '查看占用空间和清理离线缓存', () => {
                this.settingsSection = 'cache';
                this.cacheMessage = '';
                this.cacheMessageIsError = false;
                this.refreshCacheManagement();
              })
              if (this.readerSection.length === 0) {
                this.buildSettingsDivider()
                this.buildSettingsEntry('浏览器设置', '外观、安全、Cookie 和缓存', () => { this.settingsSection = 'browser'; })
                this.buildSettingsDivider()
                this.buildSettingsEntry('App 说明', '产品介绍、版本与开源致谢', () => { this.settingsSection = 'about'; })
              }
            }.width('100%').borderRadius(APP_CARD_RADIUS).clip(true).backgroundColor(this.contentGroupTint())
            Row().height(this.rootPageBottomPadding()).flexShrink(0).accessibilityLevel('no')
          }.width('100%').constraintSize({ maxWidth: 760 })
        }.width('100%').layoutWeight(1).align(Alignment.Top).scrollBar(BarState.Off)
          .initialOffset({ xOffset: 0, yOffset: this.settingsOffset })
          .onDidScroll((_x: number, y: number, state: ScrollState) => {
          this.settingsOffset = Math.max(0, this.settingsScroller.currentOffset().yOffset);
          this.trackScrollingFrost('settings', y, state);
        })
      }
    }.width('100%').height('100%').padding({ left: contentInset(this.availableWidth), right: contentInset(this.availableWidth),
      top: this.mainPageTopPadding() })
  }

  private async loadBrowserPreferences(): Promise<void> {
    try {
      this.browserPreferencesStore = new BrowserPreferencesStore(this.appearanceContext());
      this.browserPreferences = await this.browserPreferencesStore.load();
    } catch (_) {
      this.browserPreferencesError = '无法读取浏览器设置';
    } finally {
      this.browserPreferencesLoading = false;
    }
  }

  private async saveBrowserPreferences(value: BrowserPreferences): Promise<void> {
    const store = this.browserPreferencesStore;
    if (store === null) return;
    this.browserPreferences = value;
    this.browserPreferencesError = '';
    try {
      await store.save(value);
    } catch (_) {
      this.browserPreferencesError = '无法保存浏览器设置';
    }
  }

  private clearBrowserCache(): boolean {
    try {
      if (!this.browserSession.clearCache()) this.controller.removeCache(true);
      return true;
    } catch (_) {
      return false;
    }
  }

  @Builder
  private buildCacheSettings() {
    Column({ space: 14 }) {
    Column({ space: 10 }) {
      Text('网络缓存总览')
        .width('100%')
        .fontSize(18)
        .fontWeight(FontWeight.Medium)
        .fontColor(this.activeAppColors().text)
      Text(`总占用 ${formatCacheSize(cacheStatsTotalBytes(this.cacheSummary))} · ${this.cacheSummary.directoryCount} 个缓存目录`)
        .width('100%')
        .fontSize(14)
        .fontColor(this.activeAppColors().text)
      Text(`正文及图片 ${formatCacheSize(this.cacheSummary.chapterBytes)} · 已缓存 ${this.cacheSummary.chapterCount} 章`)
        .width('100%')
        .fontSize(13)
        .fontColor(this.activeAppColors().secondary)
      Text(`自动缓存 ${this.cacheSummary.automaticChapterCount} 章 · 主动下载 ${this.cacheSummary.manualChapterCount} 章`)
        .width('100%').fontSize(13).fontColor(this.activeAppColors().secondary)
      Text(`目录快照：${this.cacheSummary.tocCount} 份 · ${formatCacheSize(this.cacheSummary.tocBytes)}`)
        .width('100%')
        .fontSize(13)
        .fontColor(this.activeAppColors().secondary)
      Text(`临时及其他残留：${formatCacheSize(this.cacheSummary.otherBytes)}`)
        .width('100%')
        .fontSize(13)
        .fontColor(this.activeAppColors().secondary)
      Text('统计包含已移出书架后遗留的网络缓存，不包含本地 TXT／EPUB、封面、书源或 Preferences。')
        .width('100%')
        .fontSize(11)
        .lineHeight(17)
        .fontColor(this.activeAppColors().secondary)
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
    .padding(16)
    .borderRadius(APP_CARD_RADIUS)
    .backgroundColor(this.contentGroupTint())

    if (this.cacheLoading || this.cacheClearing) {
      Row({ space: 10 }) {
        LoadingProgress().width(24).height(24)
        Text(this.cacheClearing ? '正在清理并重新统计…' : '正在统计实际沙盒文件…')
          .fontSize(14)
          .fontColor(this.activeAppColors().secondary)
      }
      .width('100%')
      .justifyContent(FlexAlign.Center)
    }
    if (this.cacheOperationBlocked()) {
      Text('正在下载或读取章节，完成后再清理缓存。')
        .width('100%')
        .fontSize(12)
        .fontColor('#FFC23B30')
    }
    if (this.cacheMessage.length > 0) {
      Text(this.cacheMessage)
        .width('100%')
        .fontSize(13)
        .lineHeight(19)
        .fontColor(this.cacheMessageIsError ? '#FFC23B30' : this.appAccentForeground())
    }

    Button('刷新缓存统计', { buttonStyle: ButtonStyleMode.NORMAL })
      .attributeModifier(this.actionGlass())
      .width('100%')
      .constraintSize({ minHeight: 40 })
      .fontSize(14)
      .fontColor(this.appAccentForeground())
      .enabled(!this.cacheLoading && !this.cacheClearing && !this.shelfSaving)
      .onClick(() => {
        this.cacheMessage = '';
        this.refreshCacheManagement();
      })

    Column({ space: 10 }) {
      Text('按类型清理')
        .width('100%')
        .fontSize(16)
        .fontWeight(FontWeight.Medium)
        .fontColor(this.activeAppColors().text)
      Button('清理全部正文和图片', { buttonStyle: ButtonStyleMode.NORMAL })
        .attributeModifier(this.actionGlass(false, true))
        .width('100%')
        .constraintSize({ minHeight: 38 })
        .fontSize(13)
        .enabled(this.cacheSummary.chapterBytes > 0 && !this.cacheClearing && !this.shelfSaving &&
          !this.cacheOperationBlocked())
        .onClick(() => {
          this.confirmCacheClear('allChapters');
        })
      Button('清理全部目录缓存', { buttonStyle: ButtonStyleMode.NORMAL })
        .attributeModifier(this.actionGlass(false, true))
        .width('100%')
        .constraintSize({ minHeight: 38 })
        .fontSize(13)
        .enabled(this.cacheSummary.tocCount > 0 && !this.cacheClearing && !this.shelfSaving &&
          !this.cacheOperationBlocked())
        .onClick(() => {
          this.confirmCacheClear('allTocs');
        })
      Button('清理离线音视频', { buttonStyle: ButtonStyleMode.NORMAL })
        .attributeModifier(this.actionGlass(false, true)).width('100%').constraintSize({ minHeight: 38 }).fontSize(13)
        .enabled(!this.cacheClearing && !this.shelfSaving && !this.cacheOperationBlocked())
        .onClick(() => this.confirmCacheClear('allMedia'))
      Button('清空全部网络缓存', { buttonStyle: ButtonStyleMode.NORMAL })
        .attributeModifier(this.actionGlass(false, true))
        .width('100%')
        .constraintSize({ minHeight: 38 })
        .fontSize(13)
        .enabled(cacheStatsTotalBytes(this.cacheSummary) > 0 && !this.cacheClearing && !this.shelfSaving &&
          !this.cacheOperationBlocked())
        .onClick(() => {
          this.confirmCacheClear('allNetwork');
        })
    }
    .width('100%')
    .padding(16)
    .borderRadius(APP_CARD_RADIUS)
    .backgroundColor(this.contentGroupTint())

    Text('按书籍清理')
      .width('100%')
      .fontSize(18)
      .fontWeight(FontWeight.Medium)
      .fontColor(this.activeAppColors().text)
    if (this.cacheBookStats.length === 0 && !this.cacheLoading) {
      Text('当前书架网络书籍没有可显示的缓存。孤立目录仍可通过上方“清空全部网络缓存”处理。')
        .width('100%')
        .fontSize(13)
        .lineHeight(20)
        .fontColor(this.activeAppColors().secondary)
        .padding(16)
        .borderRadius(APP_CARD_RADIUS)
        .backgroundColor(this.contentGroupTint())
    }
    ForEach(this.cacheBookStats, (item: BookCacheView) => {
      Column({ space: 9 }) {
        Text(item.book.name)
          .width('100%')
          .fontSize(17)
          .fontWeight(FontWeight.Medium)
          .fontColor(this.activeAppColors().text)
        Text(item.book.originName)
          .width('100%')
          .fontSize(12)
          .fontColor(this.activeAppColors().secondary)
        Text(`正文及图片 ${formatCacheSize(item.stats.chapterBytes)} · 已缓存 ${item.stats.chapterCount} 章`)
          .width('100%')
          .fontSize(13)
          .fontColor(this.activeAppColors().text)
        Text(`自动缓存 ${item.stats.automaticChapterCount} 章 · 主动下载 ${item.stats.manualChapterCount} 章`)
          .width('100%').fontSize(12).fontColor(this.activeAppColors().secondary)
        Text(`目录 ${item.stats.tocCount > 0 ? '已缓存' : '未缓存'} · ${formatCacheSize(item.stats.tocBytes)} · 其他 ${formatCacheSize(item.stats.otherBytes)}`)
          .width('100%')
          .fontSize(12)
          .fontColor(this.activeAppColors().secondary)
        Row({ space: 8 }) {
          Button('清正文和图片', { buttonStyle: ButtonStyleMode.NORMAL })
            .attributeModifier(this.actionGlass(false, true))
            .layoutWeight(1)
            .constraintSize({ minHeight: 36 })
            .fontSize(12)
            .enabled(item.stats.chapterBytes > 0 && !this.cacheClearing && !this.shelfSaving &&
              !this.cacheOperationBlocked())
            .onClick(() => {
              this.confirmCacheClear('bookChapters', item.book);
            })
          Button('清目录', { buttonStyle: ButtonStyleMode.NORMAL })
            .attributeModifier(this.actionGlass(false, true))
            .layoutWeight(1)
            .constraintSize({ minHeight: 36 })
            .fontSize(12)
            .enabled(item.stats.tocCount > 0 && !this.cacheClearing && !this.shelfSaving &&
              !this.cacheOperationBlocked())
            .onClick(() => {
              this.confirmCacheClear('bookToc', item.book);
            })
          Button('全部清理', { buttonStyle: ButtonStyleMode.NORMAL })
            .attributeModifier(this.actionGlass(false, true))
            .layoutWeight(1)
            .constraintSize({ minHeight: 36 })
            .fontSize(12)
            .enabled(cacheStatsTotalBytes(item.stats) > 0 && !this.cacheClearing && !this.shelfSaving &&
              !this.cacheOperationBlocked())
            .onClick(() => {
              this.confirmCacheClear('bookAll', item.book);
            })
        }
        .width('100%')
      }
      .width('100%')
      .alignItems(HorizontalAlign.Start)
      .padding(16)
      .borderRadius(APP_CARD_RADIUS)
      .backgroundColor(this.contentGroupTint())
    }, (item: BookCacheView) => `${item.book.origin}|${item.book.bookUrl}|${item.stats.chapterCount}|` +
      `${item.stats.tocCount}|${cacheStatsTotalBytes(item.stats)}`)

    Text('安全边界：所有清理只针对网络章节缓存目录。删除缓存不会移出书籍，也不会重置阅读进度；清理目录后，离线阅读可能需要先联网恢复目录。')
      .width('100%')
      .fontSize(12)
      .lineHeight(18)
      .fontColor(this.activeAppColors().secondary)
      .padding({ left: 4, right: 4, bottom: 12 })
    }.width('100%')
  }

  /** 原生登录页：网页只负责网站登录交互，Cookie 与源变量仍由原生 Preferences 管理。 */
  @Builder
  private buildSourceLoginPage() {
    Column({ space: 14 }) {
      this.buildSourceRefreshHeader('登录与源变量', this.sourceLoginSource)
      Scroll(this.sourceLoginScroller) {
        Column({ space: 14 }) {
          if (this.sourceLoginSource !== null) {
            Text(this.sourceLoginSource.bookSourceName)
              .width('100%')
              .fontSize(22)
              .fontWeight(FontWeight.Medium)
              .fontColor(this.activeAppColors().text)
            Text(this.sourceLoginSource.bookSourceUrl)
              .width('100%')
              .fontSize(11)
              .lineHeight(17)
              .fontColor(this.activeAppColors().secondary)
          }
          Text(this.sourceLoginStatus)
            .width('100%')
            .fontSize(13)
            .fontColor(this.appAccentForeground())
          if (this.sourceLoginBusy && !this.sourceVerificationActive) {
            Row({ space: 10 }) {
              LoadingProgress().width(24).height(24)
              Text('正在处理，请稍候…')
                .fontSize(14)
                .fontColor(this.activeAppColors().secondary)
            }
            .width('100%')
          }
          if (this.sourceLoginMessage.length > 0) {
            Text(this.sourceLoginMessage)
              .width('100%')
              .fontSize(13)
              .lineHeight(20)
              .fontColor(this.sourceLoginMessageIsError ? '#FFC23B30' : this.appAccentForeground())
              .padding(12)
              .borderRadius(10)
              .backgroundColor(this.contentGroupTint())
          }

          if (this.sourceWebLoginUrl.length > 0) {
            Text(this.sourceVerificationActive ? this.sourceVerificationTitle : '网页登录')
              .width('100%')
              .fontSize(17)
              .fontWeight(FontWeight.Medium)
              .fontColor(this.activeAppColors().text)
            if (this.sourceVerificationCode) {
              if (this.sourceVerificationPrompt) {
                Text(this.sourceVerificationPrompt).width('100%').fontSize(16)
                  .fontColor(this.activeAppColors().text).padding(12)
              } else {
                Image(this.sourceWebLoginUrl).width('100%').height(180).objectFit(ImageFit.Contain)
                  .backgroundColor(this.contentGroupTint())
              }
              TextInput({ text: this.sourceVerificationValue,
                placeholder: this.sourceVerificationPrompt ? '按上方提示输入' : '输入图片中显示的验证码' })
                .width('100%')
                .height(44)
                .onChange((value: string) => {
                  this.sourceVerificationValue = value;
                })
            } else {
              // 这是登录／验证专用网页；不注册规则桥，底层阅读界面与规则执行不依赖此 Web 组件。
              Web({ src: '', controller: this.webLoginController })
                .verticalScrollBarAccess(false)
                .javaScriptAccess(true)
                .domStorageAccess(!isInlineSourceHtmlUrl(this.sourceWebLoginUrl))
                .fileAccess(false)
                .mixedMode(MixedMode.None)
                 .geolocationAccess(false)
                 .onPermissionRequest((event) => { event.request.deny(); })
                 .onShowFileSelector((event) => {
                   event.result.handleFileList([]);
                   return true;
                 })
                .onControllerAttached(() => {
                  this.loadSourceWebPage();
                })
                .onPageBegin((event) => {
                  if (event.url !== 'about:blank' && this.sourceWebLoginUrl.length > 0) {
                    this.startSourceWebLoad();
                  }
                })
                .onPageEnd((event) => {
                  if (event.url === 'about:blank' || this.sourceWebLoginUrl.length === 0 || this.sourceWebError.length > 0) {
                    return;
                  }
                  const session: number = this.sourceWebSession;
                  if (this.sourceVerificationActive && this.sourceVerificationPreloadJs.trim().length > 0) {
                    this.webLoginController.runJavaScript(this.sourceVerificationPreloadJs).then(() => {
                      if (session === this.sourceWebSession) this.finishSourceWebLoad();
                    }).catch(() => {
                      if (session === this.sourceWebSession) this.finishSourceWebLoad('网页预处理脚本执行失败');
                    });
                  } else {
                    this.finishSourceWebLoad();
                  }
                  if (!this.sourceVerificationActive) this.syncWebLoginCookie();
                })
                .onErrorReceive((event) => {
                  if (event.request.isMainFrame() && this.sourceWebLoginUrl.length > 0) {
                    this.finishSourceWebLoad(`网页加载失败（${event.error.getErrorCode()}）`);
                  }
                })
                .onHttpErrorReceive((event) => {
                  if (event.request.isMainFrame() && this.sourceWebLoginUrl.length > 0) {
                    this.finishSourceWebLoad(`网页返回 HTTP ${event.response.getResponseCode()}`);
                  }
                })
                .width('100%')
                .height(420)
                .borderRadius(12)
              if (this.sourceWebLoading || this.sourceWebError.length > 0) {
                Text(this.sourceWebLoading ? '正在加载书源网页…' : this.sourceWebError)
                  .width('100%')
                  .fontSize(14)
                  .fontColor(this.sourceWebLoading ? this.activeAppColors().secondary : '#FFC23B30')
              }
            }
            if (this.sourceVerificationActive) {
              Row({ space: 10 }) {
                Button(this.sourceVerificationAwaiting ? '完成验证并继续' : '关闭网页', { buttonStyle: ButtonStyleMode.NORMAL })
                  .attributeModifier(this.actionGlass())
                  .layoutWeight(1)
                  .constraintSize({ minHeight: 42 })
                  .enabled(!this.sourceVerificationAwaiting || (!this.sourceWebLoading && this.sourceWebError.length === 0))
                  .onClick(() => {
                    if (this.sourceVerificationAwaiting) {
                      this.completeSourceVerification();
                    } else {
                      this.closeSourceVerification();
                    }
                  })
                if (this.sourceVerificationAwaiting) {
                  Button('取消验证', { buttonStyle: ButtonStyleMode.NORMAL })
                    .attributeModifier(this.actionGlass())
                    .layoutWeight(1)
                    .constraintSize({ minHeight: 42 })
                    .backgroundColor('#FFC23B30')
                    .onClick(() => {
                      this.cancelSourceVerification('用户取消了书源验证');
                    })
                }
              }
              .width('100%')
            } else {
              Button('保存网页登录 Cookie', { buttonStyle: ButtonStyleMode.NORMAL })
                .attributeModifier(this.actionGlass())
                .width('100%')
                .constraintSize({ minHeight: 42 })
                .enabled(!this.sourceLoginBusy)
                .onClick(() => {
                  this.syncWebLoginCookie();
                })
            }
          }

          if (!this.sourceVerificationActive && this.sourceLoginRows.length > 0) {
            Text('原生登录表单')
              .width('100%')
              .fontSize(17)
              .fontWeight(FontWeight.Medium)
              .fontColor(this.activeAppColors().text)
            ForEach(this.sourceLoginRows, (row: SourceLoginRow) => {
              Column({ space: 7 }) {
                Text(this.sourceLoginRowLabel(row))
                  .width('100%')
                  .fontSize(13)
                  .fontColor(this.activeAppColors().secondary)
                if (row.type === 'text' || row.type === 'password') {
                  TextInput({ text: this.sourceLoginValues[row.name] || '', placeholder: row.name })
                    .width('100%')
                    .height(44)
                    .type(row.type === 'password' ? InputType.Password : InputType.Normal)
                    .backgroundColor(this.activeAppColors().background)
                    .enabled(!this.sourceLoginBusy)
                    .onChange((value: string) => {
                      this.updateSourceLoginValue(row.name, value);
                    })
                } else if (row.type === 'select' || row.type === 'toggle') {
                  Button(this.sourceLoginValues[row.name] || row.defaultValue || '点击选择', { buttonStyle: ButtonStyleMode.NORMAL })
                    .attributeModifier(this.actionGlass())
                    .width('100%')
                    .constraintSize({ minHeight: 42 })
                    .enabled(!this.sourceLoginBusy)
                    .onClick(() => {
                      this.cycleSourceLoginValue(row);
                    })
                } else if (row.type === 'button') {
                  Button(this.sourceLoginRowLabel(row), { buttonStyle: ButtonStyleMode.NORMAL })
                    .attributeModifier(this.actionGlass())
                    .width('100%')
                    .constraintSize({ minHeight: 42 })
                    .enabled(!this.sourceLoginBusy)
                    .onClick(() => {
                      this.executeSourceLoginAction(row.action);
                    })
                }
              }
              .width('100%')
              .padding(12)
              .borderRadius(10)
              .backgroundColor(this.contentGroupTint())
            }, (row: SourceLoginRow) => `${row.name}|${row.type}|${row.action}`)
            Button(this.sourceLoginBusy ? '正在执行…' : '保存并执行登录', { buttonStyle: ButtonStyleMode.NORMAL })
              .attributeModifier(this.actionGlass(true))
              .width('100%')
              .constraintSize({ minHeight: 44 })
              .enabled(!this.sourceLoginBusy)
              .onClick(() => {
                this.submitSourceLogin();
              })
          }

          if (!this.sourceVerificationActive) {
            Column({ space: 10 }) {
              Text('源变量')
                .width('100%')
                .fontSize(17)
                .fontWeight(FontWeight.Medium)
                .fontColor(this.activeAppColors().text)
              if (this.sourceLoginVariable !== this.sourceLoginSavedVariable) {
                Text('源变量尚未保存。请先保存，再运行需要它的登录或探索规则。')
                  .width('100%')
                  .fontSize(12)
                  .fontColor(this.activeAppColors().secondary)
              }
              TextArea({ text: this.sourceLoginVariable, placeholder: '输入当前书源的源变量' }).barState(BarState.Off)
                .width('100%')
                .height(120)
                .fontSize(14)
                .backgroundColor(this.activeAppColors().background)
                .enabled(!this.sourceLoginBusy)
                .onChange((value: string) => {
                  this.sourceLoginVariable = value;
                })
              Button('保存源变量', { buttonStyle: ButtonStyleMode.NORMAL })
                .attributeModifier(this.actionGlass(true))
                .width('100%')
                .constraintSize({ minHeight: 42 })
                .enabled(!this.sourceLoginBusy)
                .onClick(() => {
                  this.saveCurrentSourceVariable();
                })
            }
            .width('100%')
            .padding(14)
            .borderRadius(APP_CARD_RADIUS)
            .backgroundColor(this.contentGroupTint())

            Button('清除登录状态', { buttonStyle: ButtonStyleMode.NORMAL })
              .attributeModifier(this.actionGlass(false, true))
              .width('100%')
              .constraintSize({ minHeight: 42 })
              .enabled(!this.sourceLoginBusy)
              .onClick(() => {
                this.confirmClearSourceLogin();
              })
            Text('清除当前书源的登录信息、登录请求头和 Cookie。已保存的源变量会保留。')
              .width('100%')
              .fontSize(12)
              .lineHeight(18)
              .fontColor(this.activeAppColors().secondary)
              .padding({ left: 4, right: 4, bottom: 12 })
          }
        }
        .width('100%').padding({ bottom: 20 + this.settingsGestureInset() })
      }
      .width('100%')
      .layoutWeight(1)
      .scrollBar(BarState.Off)
    }
    .width('100%')
    .height('100%')
    .padding({ left: contentInset(this.availableWidth), right: contentInset(this.availableWidth),
        top: this.mainPageTopPadding() })
  }

  @Builder
  private buildBackHeader(title: string) {
    this.buildPageBackHeader(title, this.appTitleColor(), this.activeAppColors().panel, () => this.goBack(),
      this.readerSection.length === 0 ? this.appIconBlur() : -1, this.appIconColor())
  }

  @Builder
  private buildPageBackHeader(title: string, foreground: string, surface: string, action: () => void,
    appIconBlur: number = -1, iconColor: string = '') {
    Row({ space: 8 }) {
      this.buildHeaderBackButton(iconColor || foreground, surface, action, appIconBlur)
      Text(title).layoutWeight(1).fontSize('22fp').maxLines(2)
        .textOverflow({ overflow: TextOverflow.Ellipsis }).fontWeight(FontWeight.Medium).fontColor(foreground)
    }.width('100%').constraintSize({ minHeight: 48 })
  }

  @Builder
  private buildHeaderBackButton(foreground: string, surface: string, action: () => void, appIconBlur: number) {
    RoundBackButton({ arrowColor: foreground, circleColor: surface, appIconBlur: appIconBlur,
      appIconDark: this.useDarkAppearance(), navigationGlassLevel: this.appNavBlur(),
      reduceMotion: this.systemReduceMotion || this.readerConfig.reduceMotion, action: action })
  }

  private showsMainNavigation(): boolean {
    return this.readerSection.length === 0 && (this.currentPage === 'shelf' || this.currentPage === 'explore' ||
      (this.currentPage === 'browser' && this.browserSection === 'main') ||
      (this.currentPage === 'settings' && !this.settingsSection) || (this.currentPage === 'subscriptions' && this.subscriptionSection === 'sources'));
  }

  private usesSettingsEdgeLayout(): boolean {
    return this.currentPage === 'settings' || this.currentPage === 'theme' ||
      this.currentPage === 'sources' || this.currentPage === 'sourceEdit' || this.currentPage === 'sourceLogin' ||
      this.currentPage === 'localBackup' || this.currentPage === 'replaceRules';
  }

  private settingsGestureInset(): number {
    if (!this.usesSettingsEdgeLayout() || this.keyboardVisible || !mainPageExtendsBottom()) return 0;
    return Math.max(28, this.pageBottomInset, this.readerNavigationInset);
  }

  private readerLayoutTopPadding(): number {
    // The standalone settings editor extends its own overlay. The reader's editor keeps native avoidance.
    return this.pageTopInset + (this.usesSettingsEdgeLayout() && !this.keyboardVisible &&
      this.extendsMainPageTop() ? this.systemTopInset : 0);
  }

  private browserReading(): boolean {
    return this.currentPage === 'browser' && this.browserSection === 'main' && !this.browserHome;
  }

  private browserToolsBottom(): number {
    const systemInset = !this.keyboardVisible && mainPageExtendsBottom() ?
      Math.max(this.pageBottomInset, this.readerNavigationInset) : 0;
    if (this.floatingMainNavVisible()) {
      return mainScrollTail(true, 0) + (mainPageExtendsBottom() ? Math.max(28, systemInset) : 0);
    }
    return Math.max(12, systemInset + 8);
  }

  private selectMainPage(page: string): void {
    if (page === this.currentPage) return;
    if (this.currentPage === 'explore') this.cancelExploreTextTimers();
    if (page === 'browser') this.browserReturnPage = 'shelf';
    if (page === 'explore') {
      this.openExplorePage();
    } else if (page === 'settings') {
      this.openSettingsPage();
    } else {
      this.currentPage = page;
    }
  }

  private appMotionDamping(): number {
    return normalizeAppMotionDamping(this.appAppearance.motionDamping);
  }

  private appAnimationCurve(swiper: boolean = false): Curve | ICurve {
    return appMotionCurve(this.appMotionDamping(), swiper);
  }

  private reduceAppMotion(): boolean {
    return this.systemReduceMotion || this.readerConfig.reduceMotion;
  }

  private onWindowOrientationEvent(): void {
    if (this.currentPage === 'reader' && this.videoFullscreen) this.syncReaderWindow('rotation');
    if (this.windowOrientationEvent.sequence === 0 || this.reduceAppMotion() || !this.showsMainNavigation()) {
      this.navRotationOpacity = 1;
      return;
    }
    this.navRotationOpacity = 0.93;
    this.getUIContext().animateTo({ duration: Math.min(APP_PAGE_ENTER_MS, this.windowOrientationEvent.duration), curve: this.appAnimationCurve() }, () => {
      this.navRotationOpacity = 1;
    });
  }

  private tapMainPage(page: string): void {
    if (page === 'shelf' && this.currentPage === 'shelf' && this.shelfSelectingBooks) {
      this.closeShelfSelection();
      return;
    }
    const index = appMainIndex(page);
    if (index < 0 || page === this.currentPage || !this.showsMainNavigation()) return;
    this.mainSwiper.changeIndex(index, !this.reduceAppMotion());
  }

  private prepareMainSwipe(current: number, target: number): void {
    if (!this.showsMainNavigation()) return;
    this.mainSwipeTarget = current === target ? '' : (APP_MAIN_PAGES[target] ?? '');
    if (this.mainSwipeTarget === 'explore') this.prepareExplorePage();
    if (this.mainSwipeTarget === 'shelf') void this.fillImportedBookDetails();
  }

  private commitMainSwipe(index: number): void {
    const page = APP_MAIN_PAGES[index];
    if (page && this.showsMainNavigation()) this.selectMainPage(page);
    this.mainSwipeTarget = '';
  }

  private trackMainChildSwipe(event: TouchEvent): void {
    if (event.type === TouchType.Down) this.mainChildSwipe = true;
    if (event.type === TouchType.Up || event.type === TouchType.Cancel) this.mainChildSwipe = false;
  }

  private resetMainNavigationScroll(): void {
    this.mainNavSwipeStart = null;
    this.mainNavHiddenByScroll = false;
  }

  private trackMainNavigationScroll(event: TouchEvent): void {
    if (event.touches.length !== 1 || event.type === TouchType.Up || event.type === TouchType.Cancel ||
      !this.floatingMainNavVisible() || this.shelfManageOpen || this.shelfSelectingBooks || this.shelfActionBook !== null ||
      this.shelfGroupPickerOpen || this.exploreBookSearchOpen || this.browserToolsPanel || this.readerLayoutRoute) {
      this.mainNavSwipeStart = null;
      return;
    }
    const touch = event.touches[0];
    if (event.type === TouchType.Down) {
      const bottom = this.windowHeight || this.availableHeight;
      const clearance = this.mainNavHiddenByScroll ? 0 : MAIN_NAV_HEIGHT + MAIN_NAV_BOTTOM_GAP;
      this.mainNavSwipeStart = touch.windowY < bottom - clearance - this.pageGestureInset() ? touch : null;
      return;
    }
    const start = this.mainNavSwipeStart;
    if (event.type !== TouchType.Move || start === null || start.id !== touch.id) return;
    const dx = Math.abs(touch.windowX - start.windowX);
    const dy = touch.windowY - start.windowY;
    if (dx > 24 && dx >= Math.abs(dy)) {
      this.mainNavSwipeStart = null;
      return;
    }
    // Restore the bar as soon as the direction is clear. Hiding requires a deliberate scroll.
    if (Math.abs(dy) < (dy < 0 ? 40 : 6) || Math.abs(dy) < dx * 1.4) return;
    this.mainNavSwipeStart = null;
    this.mainNavHiddenByScroll = dy < 0;
  }

  private mainNavigationShown(): boolean {
    return this.floatingMainNavVisible() && (!this.mainNavHiddenByScroll ||
      this.shelfSelectingBooks || this.shelfManageOpen || this.browserToolsPanel.length > 0);
  }

  private trackRouteTouch(event: TouchEvent): void {
    this.trackMainNavigationScroll(event);
    if (event.type === TouchType.Down || event.type === TouchType.Up) this.recordReaderScreenActivity();
    if (event.type === TouchType.Down && event.touches.length === 1) {
      this.tapX = event.touches[0].x;
      this.tapY = event.touches[0].y;
      this.tapAt = Date.now();
    } else if (event.type === TouchType.Cancel || event.touches.length > 1) {
      this.tapAt = 0;
    } else if (event.type === TouchType.Move && event.touches.length === 1 &&
      Math.hypot(event.touches[0].x - this.tapX, event.touches[0].y - this.tapY) > 14) {
      this.tapAt = 0;
    }
  }

  private routeTransition(page: string, subsection: boolean = false): TransitionEffect {
    if (this.reduceAppMotion()) return TransitionEffect.IDENTITY;
    const width = this.availableWidth || this.windowWidth;
    const height = this.availableHeight || this.windowHeight;
    const recentTap = this.tapAt > 0 && Date.now() - this.tapAt <= 450;
    const rail = (subsection && this.mainRailVisible()) || (page !== 'reader' && this.expandedMainRailVisible()) ?
      this.navigationRailWidth() : 0;
    const contentWidth = Math.min(Math.max(0, width - rail), appPageMaxWidth(page));
    const left = rail + Math.max(0, width - rail - contentWidth) / 2;
    const centerX = touchAnchor(recentTap ? this.tapX - left : -1, contentWidth);
    const centerY = touchAnchor(recentTap ? this.tapY : -1, height);
    return appRouteTransition(this.appMotionDamping(), false, subsection, centerX, centerY);
  }

  private mainNavPosition(): number {
    const pageIndex = appMainIndex(this.currentPage);
    if (this.expandedMainRailVisible() && pageIndex < 0) {
      return Math.max(0, appMainIndex(this.lastMainPage));
    }
    return this.mainNavProgress >= 0 && !this.reduceAppMotion() ? this.mainNavProgress : Math.max(0, pageIndex);
  }

  private updateMainNavPosition(index: number, position: number): void {
    if (this.reduceAppMotion() || !Number.isFinite(position)) return;
    const progress = mainNavScrollPosition(index, position);
    if (Math.abs(progress - this.mainNavProgress) >= 0.002) this.mainNavProgress = progress;
  }

  private supportsAppBackDrag(): boolean {
    if (this.currentPage === 'reader' && this.readerDetailOpen) return !this.keyboardVisible;
    if (this.keyboardVisible || this.readerSection.length > 0 || this.showsMainNavigation()) return false;
    return this.currentPage !== 'reader' && this.currentPage !== 'webBook' && this.currentPage !== 'browser' &&
      this.currentPage !== 'sourceLogin' && this.currentPage !== 'sourceEdit' &&
      !(this.currentPage === 'subscriptions' && (this.subscriptionSection === 'article' ||
        this.subscriptionSection === 'favoriteArticle'));
  }

  private activeRouteKey(): string {
    return `${this.currentPage}/${this.settingsSection}/${this.subscriptionSection}${this.readerDetailOpen ? '/detail' : ''}`;
  }

  private releaseAppBackDrag(commit: boolean, velocity: number = 0): void {
    if (!this.backDragRoute) return;
    const route = this.backDragRoute;
    this.backDragRoute = '';
    this.tapAt = 0;
    if (commit && route === this.activeRouteKey() && this.supportsAppBackDrag()) {
      if (this.reduceAppMotion()) {
        this.backDragX = 0;
        this.goBack();
        return;
      }
      const width = this.navigationContentWidth();
      const animation = appLayoutAnimation(false, APP_PAGE_EXIT_MS);
      animation.onFinish = (): void => {
        if (this.backDragX !== width) return;
        if (route === this.activeRouteKey() && this.supportsAppBackDrag()) this.goBack();
        this.backDragX = 0;
      };
      this.getUIContext().animateTo(animation, () => { this.backDragX = width; });
      return;
    }
    if (this.reduceAppMotion()) this.backDragX = 0;
    else this.getUIContext().animateTo({ duration: APP_REVEAL_MS, curve: appDragReleaseCurve(velocity, -this.backDragX, this.appMotionDamping()) },
      () => { this.backDragX = 0; });
  }

  @Builder
  private buildAppBackDragZone() {
    Column().width(30).height('100%').position({ x: 18, y: 0 })
      .hitTestBehavior(HitTestMode.Transparent).accessibilityLevel('no')
      .gesture(PanGesture({ fingers: 1, direction: PanDirection.Right, distance: 10 })
        .onActionStart((): void => {
          if (this.backDragX >= this.navigationContentWidth()) return;
          this.backDragRoute = this.activeRouteKey();
          this.tapAt = 0;
        })
        .onActionUpdate((event: GestureEvent): void => {
          if (!this.backDragRoute) return;
          if (!this.reduceAppMotion()) this.backDragX = backDragOffset(event.offsetX, this.navigationContentWidth());
        })
        .onActionEnd((event: GestureEvent): void => {
          this.releaseAppBackDrag(commitsBackDrag(event.offsetX, event.velocityX, this.navigationContentWidth()), event.velocityX);
        })
        .onActionCancel((): void => this.releaseAppBackDrag(false)))
  }

  /** 悬停态（半折叠）：上半屏放内容，弹层只占下半屏，避免热区压到转轴。 */
  private hoverMode(): boolean {
    return appHoverMode(this.foldStatus, this.availableWidth, this.availableHeight);
  }

  private sheetMaxHeight(): string {
    return appSheetMaxHeight(this.availableWidth, this.availableHeight, this.foldStatus);
  }

  private panelMaxWidth(): number {
    return appPanelMaxWidth(this.availableWidth);
  }

  private isCompactLandscape(): boolean {
    return compactLandscape(this.availableWidth, this.availableHeight);
  }

  private extendsMainPageTop(): boolean {
    return mainPageExtendsBottom();
  }

  private extendsMainPageBottom(): boolean {
    // A docked playback bar occupies the remaining space below the page.
    const dockedPlayer = this.playbackBarVisible() && !this.floatingMainNavVisible() && !this.browserReading();
    return mainPageExtendsBottom() && !this.keyboardVisible && !dockedPlayer;
  }

  private pageGestureInset(): number {
    return this.extendsMainPageBottom() ? Math.max(this.pageBottomInset, this.readerNavigationInset) : 0;
  }

  private pageLayoutTopInset(): number {
    return this.extendsMainPageTop() ? this.systemTopInset : 0;
  }

  private mainPageTopPadding(): number {
    const padding = this.isCompactLandscape() ? 12 : this.pageTopInset;
    return padding + this.pageLayoutTopInset();
  }

  private expandedMainRailVisible(): boolean {
    if (this.readerSection.length > 0 || this.currentPage === 'reader' || this.availableWidth < 600) return false;
    const posture = appFoldPosture(this.foldStatus);
    // An unfolded phone can report UNKNOWN and measure below the generic large-window breakpoint.
    const widePhone = deviceInfo.deviceType === 'phone' && this.availableHeight > 0 &&
      (useMainRail(this.availableWidth, this.availableHeight) || this.availableWidth >= this.availableHeight * 0.85);
    return posture === AppFoldPosture.EXPANDED || (posture === AppFoldPosture.UNKNOWN && widePhone);
  }

  private mainRailVisible(): boolean {
    return this.expandedMainRailVisible() || (this.showsMainNavigation() && useMainRail(this.availableWidth, this.availableHeight));
  }

  private navigationRailWidth(): number {
    const width = mainRailWidth(this.availableWidth, this.availableHeight);
    return this.expandedMainRailVisible() ? width / 2 : width;
  }

  private railTabHeight(): number {
    return this.expandedMainRailVisible() ? 44 : 60;
  }

  private navigationContentWidth(): number {
    const width = this.availableWidth || this.windowWidth;
    return Math.max(0, width - (this.mainRailVisible() ? this.navigationRailWidth() : 0));
  }

  private floatingMainNavVisible(): boolean {
    return this.showsMainNavigation() && !this.mainRailVisible() && !this.keyboardVisible;
  }

  private playbackBarVisible(): boolean {
    return !this.videoFullscreen && this.playback.phase !== 'idle' && this.visualChapter?.kind !== 'video' &&
      !(this.currentPage === 'reader' && this.readerMediaKind === 'audio');
  }

  private isForwardListInput(source: ScrollSource): boolean {
    return source === ScrollSource.DRAG || source === ScrollSource.FLING ||
      source === ScrollSource.OTHER_USER_INPUT || source === ScrollSource.SCROLL_BAR ||
      source === ScrollSource.SCROLL_BAR_FLING;
  }

  @Builder
  private buildBookListEnd(height: number) {
    ListItem() {
      Column().width('100%').height(height + 12).accessibilityLevel('no')
    }.hitTestBehavior(HitTestMode.None).accessibilityLevel('no-hide-descendants')
  }

  private mainPageScrollTail(): number {
    const floating = this.floatingMainNavVisible();
    return mainScrollTail(floating, floating && this.playbackBarVisible() ? this.mainPlaybackHeight : 0) +
      this.pageGestureInset();
  }

  /** 在滚动内容末尾预留底栏、可能的播放条和系统手势区。 */
  private rootPageBottomPadding(): number {
    if (!this.floatingMainNavVisible()) return 16 + this.settingsGestureInset();
    const playback = this.playbackBarVisible() ? this.mainPlaybackHeight : 0;
    return mainScrollTail(true, playback) + this.settingsGestureInset() + 20;
  }

  private shelfCardWidth(): string {
    return shelfCardWidth(this.shelfUsableWidth());
  }

  private readerHasSideToc(): boolean {
    return !this.videoFullscreen && this.readerImmersivePanel === 'toc' && this.readerControlsVisible &&
      useReaderSidePanel(this.availableWidth, this.availableHeight);
  }

  private readerHasBottomPanel(): boolean {
    return this.readerImmersivePanel.length > 0 && !this.readerHasSideToc();
  }

  @Builder
  private buildReaderWorkspace() {
    Stack({ alignContent: Alignment.Bottom }) {
      Row() {
        // Keep the reading view at the same position in the component tree while the TOC moves.
        Column() {
          if (this.readerHasSideToc()) {
            Column({ space: 8 }) {
              this.buildReaderCatalogHeader(true)
              if (this.isEpubReader()) this.buildEpubToc()
              else this.buildImmersiveTocPanel()
            }.width('100%').height('100%')
              .padding({ left: 16, right: 16, top: this.mainPageTopPadding(), bottom: this.readerToolbarBottomPadding() })
              .attributeModifier(new ReaderToolbarGlass<ColumnAttribute>(this.readerToolbarDark(), this.readerControlPalette()?.panel ?? ''))
              .transition(this.readerToolbarTransition(10))
          }
        }.width(this.readerHasSideToc() ? readerSidePanelWidth(this.availableWidth, this.availableHeight) : 0)
          .height('100%')
        Stack() {
          if (this.readerControlsVisible && this.readerTapZoneDraft === null) {
            Column().width('100%').height('100%').accessibilityLevel('no').onClick(() => this.dismissReaderControls())
          }
          Column() { this.buildReaderPage() }.width('100%').height('100%')
            .constraintSize({ maxWidth: this.videoFullscreen ? '100%' :
               this.readerMediaKind.length > 0 || this.chapterMedia !== null ||
               (this.detailBook !== null && WebBookStore.isWebBook(this.detailBook)) ? 2000 : 760 })
        }.layoutWeight(1).height('100%')
      }.width('100%').height('100%').accessibilityLevel(this.readerDetailOpen ? 'no-hide-descendants' : 'auto')
      if (this.readerTapZoneDraft !== null) this.buildReaderTapZoneToolbar()
      if (this.readerDownloadOpen) this.buildReaderDownloadSheet()
      if (this.readerDetailOpen) {
        Stack() {
          Column().width('100%').height('100%').accessibilityLevel('no').onClick(() => {})
          this.buildDetailPage()
        }.width('100%').height('100%')
          .backgroundColor(this.activeAppColors().background).hitTestBehavior(HitTestMode.Default)
          .translate({ x: this.backDragX }).transition(this.routeTransition('detail'))
      }
    }.width('100%').height('100%')
  }

  @Builder
  private buildRailTab(page: string, label: string) {
    Button({ type: this.expandedMainRailVisible() ? ButtonType.Circle : ButtonType.Capsule,
      buttonStyle: ButtonStyleMode.NORMAL }) {
      this.buildMainTabContent(page, this.expandedMainRailVisible() ? 0.5 : 1, true)
    }.width(this.expandedMainRailVisible() ? this.railTabHeight() : '100%').height(this.railTabHeight())
      .padding(0).stateEffect(false)
      .attributeModifier(this.appControlGlass<ButtonAttribute>(this.expandedMainRailVisible() ?
        this.activeAppColors().panel : this.activeAppColors().accent, this.railTabHeight() / 2,
        true, this.expandedMainRailVisible()))
      .enabled(this.showsMainNavigation() && (!this.expandedMainRailVisible() ||
        (!this.readerLayoutRoute && this.shelfActionBook === null && !this.shelfSelectionGroupsOpen)))
      .accessibilityText(label).accessibilitySelected(appMainIndex(page) === Math.round(this.mainNavPosition()))
      .onClick(() => this.tapMainPage(page))
      .gesture(LongPressGesture().onAction(() => {
        if (page === 'browser') this.openBrowserTools();
        else if (page === 'shelf') this.openShelfManagement();
      }))
  }

  @Builder
  private buildMainRail() {
    Scroll() {
      Column() {
        if (this.currentPage === 'shelf' && this.shelfSelectingBooks) this.buildShelfSelectionToolbar(true)
        Stack({ alignContent: Alignment.TopStart }) {
          Column({ space: 8 }) {
            this.buildRailTab('shelf', '书架')
            this.buildRailTab('explore', '发现')
            this.buildRailTab('subscriptions', '订阅')
            this.buildRailTab('browser', '浏览器')
            this.buildRailTab('settings', '我的')
          }.width('100%')
          this.buildMainNavSelection(true)
        }.width(this.expandedMainRailVisible() ? this.railTabHeight() : '100%')
      }.width('100%').padding({ left: this.expandedMainRailVisible() ? 0 : 8,
        right: this.expandedMainRailVisible() ? 0 : 8, top: this.mainPageTopPadding(), bottom: 12 + this.pageGestureInset() })
    }.width(this.navigationRailWidth()).height('100%').flexShrink(0).align(Alignment.Top).scrollBar(BarState.Off)
      .opacity(this.navRotationOpacity)
  }

  @Builder
  private buildRootHeader(title: string) {
    Row() {
      Text(title).layoutWeight(1).fontSize('26fp').fontWeight(FontWeight.Bold).fontColor(this.appTitleColor())
        .maxLines(2).textOverflow({ overflow: TextOverflow.Ellipsis })
    }.width('100%').constraintSize({ minHeight: 44 })
  }

  private mainTabSymbol(page: string): Resource {
    switch (page) {
      case 'shelf': return $r('sys.symbol.book_pages');
      case 'explore': return $r('sys.symbol.heart');
      case 'subscriptions': return $r('sys.symbol.dot_radiowaves_left_and_right');
      case 'browser': return appActionSymbol('globe');
      default: return $r('sys.symbol.person');
    }
  }

  private mainTabLabel(page: string): string {
    if (page === 'shelf') return '书架';
    if (page === 'explore') return '发现';
    if (page === 'subscriptions') return '订阅';
    if (page === 'browser') return '浏览器';
    return '我的';
  }

  @Builder
  private buildMainTabIcon(page: string, sizeScale: number, color: string = this.appIconColor()) {
    AppSymbol({ icon: this.mainTabSymbol(page), glyphSize: MAIN_TAB_ICON_SIZE * sizeScale, color: color })
  }

  @Builder
  private buildMainTabContent(page: string, sizeScale: number, rail: boolean = false) {
    Stack() { this.buildMainTabIcon(page, sizeScale) }
      .width('100%').height('100%').alignContent(Alignment.Center)
      .opacity(1 - mainNavLabelOpacity(appMainIndex(page), this.mainNavPosition()))
      .translate({ x: rail ? 0 : this.mainNavGlyphShift(page), y: rail ? this.mainNavGlyphShift(page) : 0 })
      .hitTestBehavior(HitTestMode.None).accessibilityLevel('no-hide-descendants')
  }

  private mainNavGlyphShift(page: string): number {
    const index = appMainIndex(page);
    const position = this.mainNavPosition();
    return (index - position) * mainNavLabelOpacity(index, position) * 28;
  }

  private liquidNavStretch(): number {
    if (this.appNavBlur() !== APP_LIQUID_GLASS || this.reduceAppMotion()) return 0;
    const position = this.mainNavPosition();
    return Math.sin(Math.PI * (position - Math.floor(position))) * 0.16;
  }

  @Builder
  private buildMainNavSelection(rail: boolean) {
    Stack() {
      ForEach(APP_MAIN_PAGES, (page: string) => {
        Stack() {
          if (this.appAppearance.showSelectedNavLabel !== false) {
            Text(this.mainTabLabel(page))
              .fontSize(rail && this.expandedMainRailVisible() ? 11 : MAIN_TAB_LABEL_SIZE * (rail ? 1 : MAIN_NAV_SCALE))
              .maxLines(1).fontWeight(FontWeight.Bold).fontColor(colorOn(this.activeAppColors().accent))
          } else {
            this.buildMainTabIcon(page, rail ? (this.expandedMainRailVisible() ? 0.5 : 1) : MAIN_NAV_SCALE,
              colorOn(this.activeAppColors().accent))
          }
        }.opacity(mainNavLabelOpacity(appMainIndex(page), this.mainNavPosition()))
          .translate({ x: rail ? 0 : this.mainNavGlyphShift(page), y: rail ? this.mainNavGlyphShift(page) : 0 })
          .hitTestBehavior(HitTestMode.None)
      }, (page: string): string => page)
    }.width(rail ? '100%' : `${100 / APP_MAIN_PAGES.length}%`).height(rail ? this.railTabHeight() : '100%')
      .attributeModifier(this.appControlGlass<StackAttribute>(this.activeAppColors().accent,
        rail ? this.railTabHeight() / 2 : (MAIN_NAV_HEIGHT - 8 * MAIN_NAV_SCALE) / 2, true, true, false, false))
      .scale({ x: rail ? 1 - this.liquidNavStretch() / 3 : 1 + this.liquidNavStretch(),
        y: rail ? 1 + this.liquidNavStretch() : 1 - this.liquidNavStretch() / 3 })
      .translate({ x: rail ? 0 : this.mainNavTrackWidth / APP_MAIN_PAGES.length * this.mainNavPosition(),
        y: rail ? (this.railTabHeight() + 8) * this.mainNavPosition() : 0 })
      .hitTestBehavior(HitTestMode.None).accessibilityLevel('no-hide-descendants')
  }

  @Builder
  private buildMainTab(page: string, label: string) {
    Button({ type: ButtonType.Capsule, buttonStyle: ButtonStyleMode.NORMAL }) {
      this.buildMainTabContent(page, MAIN_NAV_SCALE)
    }.layoutWeight(1).height('100%').padding(0).stateEffect(false)
      .attributeModifier(this.appControlGlass<ButtonAttribute>(this.activeAppColors().accent,
        (MAIN_NAV_HEIGHT - 8 * MAIN_NAV_SCALE) / 2, true, false))
      .accessibilityText(label).accessibilitySelected(this.currentPage === page)
      .onClick(() => this.tapMainPage(page))
      .gesture(LongPressGesture().onAction(() => {
        if (page === 'browser') this.openBrowserTools();
        else if (page === 'shelf') this.openShelfManagement();
      }))
  }

  @Builder
  private buildMainGlassSurface(height: number) {
    if (this.useNativeNavigationGlass()) {
      AppNavigationMaterial({ barHeight: height, panel: this.activeAppColors().background,
        liquid: this.appNavBlur() === APP_LIQUID_GLASS })
      if (this.appNavBlur() === APP_LIQUID_GLASS) {
        Row().width('100%').height('100%').borderRadius(height / 2)
          .attributeModifier(new LiquidGlassRim<RowAttribute>(this.useDarkAppearance()))
          .hitTestBehavior(HitTestMode.None).accessibilityLevel('no')
      }
    } else {
      Row().width('100%').height('100%').borderRadius(height / 2)
        .attributeModifier(this.appNavigationGlass<RowAttribute>(this.activeAppColors().background))
        .hitTestBehavior(HitTestMode.None).accessibilityLevel('no')
    }
  }

  @Builder
  private buildMainNavigation() {
    Stack() {
      this.buildMainGlassSurface(MAIN_NAV_HEIGHT)
      Column() {
        Stack({ alignContent: Alignment.TopStart }) {
          Row() {
            this.buildMainTab('shelf', '书架')
            this.buildMainTab('explore', '发现')
            this.buildMainTab('subscriptions', '订阅')
            this.buildMainTab('browser', '浏览器')
            this.buildMainTab('settings', '我的')
          }.width('100%').height('100%')
          this.buildMainNavSelection(false)
        }.width('100%').height('100%').onAreaChange((_: Area, area: Area) => {
          const width = Number(area.width);
          if (width > 0 && width !== this.mainNavTrackWidth) this.mainNavTrackWidth = width;
        })
      }.width('100%').height('100%').padding(4 * MAIN_NAV_SCALE)
    }
    .width(this.browserReading() ? this.floatingNavWidth() :
      this.availableWidth < 300 ? '100%' : `${MAIN_NAV_SCALE * 100}%`)
    .constraintSize({ maxWidth: MAIN_NAV_MAX_WIDTH })
    .height(MAIN_NAV_HEIGHT).borderRadius(MAIN_NAV_HEIGHT / 2).clip(true)
    .margin({ bottom: this.browserReading() ? MAIN_NAV_BOTTOM_GAP : 0 })
    .translate({ y: this.mainNavigationShown() ? 0 : MAIN_NAV_HEIGHT + MAIN_NAV_BOTTOM_GAP })
    .animation(appNavSlideAnimation(!this.mainNavigationShown(), this.appMotionDamping(), this.reduceAppMotion()))
    .opacity(this.mainNavigationShown() ? (this.browserReading() ? this.navRotationOpacity : 1) : 0)
    .animation(appNavFadeAnimation(!this.mainNavigationShown(), this.reduceAppMotion()))
    .zIndex(1)
    .hitTestBehavior(this.mainNavigationShown() ? HitTestMode.Default : HitTestMode.None)
    .accessibilityLevel(this.mainNavigationShown() ? 'auto' : 'no-hide-descendants')
  }

  @Builder
  private buildPlaybackBar() {
    PlaybackBar({ playback: this.playback, themeIndex: this.activeThemeIndex(),
      paletteOverride: this.currentPage === 'reader' ? this.readerMenuPalette() : null,
      appColors: this.activeAppColors() })
      .transition(this.appSheetTransition())
  }

  private appSheetTransition(): TransitionEffect {
    return appOverlayTransition(this.appMotionDamping(), this.reduceAppMotion(), true);
  }

  private appDialogTransition(): TransitionEffect {
    return appOverlayTransition(this.appMotionDamping(), this.reduceAppMotion(), false);
  }

  private floatingNavWidth(): number {
    const width = this.availableWidth || 360;
    const usable = width - mainNavHorizontalInset(width) * 2;
    return Math.min(MAIN_NAV_MAX_WIDTH, usable * (width < 300 ? 1 : MAIN_NAV_SCALE));
  }

  private shelfResumeSlotWidth(): number {
    return Math.max(44, (this.floatingNavWidth() - 8 * MAIN_NAV_SCALE) / APP_MAIN_PAGES.length);
  }

  private shelfResumeVisible(): boolean {
    return !this.keyboardVisible && !this.shelfManageOpen && this.shelfReadingEntry().length > 0;
  }

  private shelfBottomPadding(): number {
    // 继续阅读已移入书架工具栏，滚动末尾只需避开底栏、播放条和系统手势区。
    return this.mainPageScrollTail() + (this.shelfSelectingBooks && this.floatingMainNavVisible() ? 52 : 0);
  }

  @Builder
  private buildFloatingMainControls() {
    Column() {
      if (this.playbackBarVisible() && !this.browserReading()) {
        Row() { this.buildPlaybackBar() }
          .width('100%').constraintSize({ maxWidth: 480 })
          .borderRadius(16).clip(true).margin({ bottom: 8 })
          .onAreaChange((_: Area, area: Area) => {
            const height = Number(area.height);
            if (height > 0 && height !== this.mainPlaybackHeight) this.mainPlaybackHeight = height;
          })
      }
      if (this.currentPage === 'shelf' && this.shelfSelectingBooks) this.buildShelfSelectionToolbar(false)
      this.buildMainNavigation()
    }.width('100%').padding({ left: mainNavHorizontalInset(this.availableWidth),
      right: mainNavHorizontalInset(this.availableWidth), bottom: MAIN_NAV_BOTTOM_GAP })
      .opacity(this.navRotationOpacity).zIndex(1)
      .hitTestBehavior(this.mainNavigationShown() || this.playbackBarVisible() ? HitTestMode.Default : HitTestMode.None)
  }

  @Builder
  private buildStartupPlaceholder(label: string) {
    Column() {
      LoadingProgress().width(30).height(30).color(this.activeAppColors().accent).accessibilityText(label)
    }.width('100%').layoutWeight(1).justifyContent(FlexAlign.Center)
  }

  @Builder
  private buildSubscriptionRoute() {
    Column({ space: 12 }) {
      if (this.subscriptionSection !== 'sources') {
        this.buildBackHeader(this.subscriptionSection === 'manageSources' ? '订阅源管理' :
          this.subscriptionSection === 'favorites' ? '订阅收藏' :
          this.subscriptionSection === 'add' ? '添加订阅' : '订阅')
      }
      if (this.subscriptionDisplayLoading) {
        this.buildStartupPlaceholder('正在恢复订阅布局')
      } else {
        SubscriptionPage({ appColors: this.activeAppColors(), navigationGlassLevel: this.appNavBlur(),
          reduceMotion: this.reduceAppMotion(), sectionTransition: () => this.routeTransition('subscriptions', true),
          section: $subscriptionSection, sourceOffset: $subscriptionOffset, sourceColumns: this.subscriptionColumns,
          sourceTopPadding: this.mainPageTopPadding(), sourceBottomPadding: this.mainPageScrollTail(),
          sourceDrawingEdges: this.shelfDrawingEdges(), rulesReady: this.jsReady, evaluator: this.evaluator,
          onScrollActivity: (area: string, delta: number, state: ScrollState): void =>
            this.trackAdaptiveScroll('subscriptions', area, delta, state),
           takeStartupData: (): Promise<SubscriptionStartupData | null> | null => {
             const prepared = this.subscriptionStartup;
             this.subscriptionStartup = null;
             return prepared;
           },
          openInBrowser: (address: string): void => this.openInternalBrowser(address, 'subscriptions') })
      }
    }.width('100%').height('100%').padding({ left: contentInset(this.availableWidth), right: contentInset(this.availableWidth),
      top: this.subscriptionSection === 'sources' ? 0 : this.mainPageTopPadding() })
  }

  @Builder
  private buildPageContent(page: string) {
    if (page === 'shelf') {
      this.buildShelfPage()
    } else if (page === 'search') {
      this.buildSearchPage()
    } else if (page === 'explore') {
      this.buildExplorePage()
    } else if (page === 'sources') {
      this.buildSourcesPage()
    } else if (page === 'sourceEdit') {
      this.buildSourceEditPage()
    } else if (page === 'sourceLogin') {
      this.buildSourceLoginPage()
    } else if (page === 'settings') {
      this.buildSettingsPage()
    } else if (page === 'downloads') {
      this.buildBookDownloadManager()
    } else if (page === 'theme') {
      this.buildThemePage()
    } else if (page === 'browser') {
      if (this.browserPreferencesLoading) {
        this.buildStartupPlaceholder('正在读取浏览器设置')
      } else {
        BrowserPage({ session: this.browserSession, section: $browserSection, home: $browserHome,
           desktopMode: $browserDesktopMode, toolsPanel: $browserToolsPanel, canGoBack: $browserCanGoBack,
           appColors: this.activeAppColors(), toolsBottom: this.browserToolsBottom(),
          active: this.currentPage === 'browser', dark: this.browserPreferences.followAppDark && this.useDarkAppearance(),
          safeBrowsing: this.browserPreferences.safeBrowsing, httpsOnly: this.browserPreferences.httpsOnly,
          browserJavaScript: this.browserPreferences.javaScript, adBlock: this.browserPreferences.adBlock,
          reduceMotion: this.reduceAppMotion(), motionDamping: this.appMotionDamping(),
          webTopInset: this.pageLayoutTopInset(),
          sectionTransition: () => this.routeTransition('browser', true),
          expandWebBottomDrawing: !mainPageExtendsBottom() && !this.keyboardVisible,
          topPadding: this.mainPageTopPadding(), bottomPadding: this.mainPageScrollTail(), glassLevel: this.appNavBlur(),
          returnLabel: this.browserReturnPage === 'subscriptions' ? '返回订阅' :
             this.browserReturnPage === 'settings' ? '返回浏览器设置' : '',
           closeSection: (): void => this.closeBrowserSection(),
          returnToApp: (): void => this.returnFromBrowser(),
          convert: (address: string, captured: WebBookPage): void => this.previewBookFromBrowser(address, captured) })
      }
    } else if (page === 'webBook') {
      Column({ space: 12 }) {
        this.buildBackHeader(this.webBookPreview ? '转书预览' : '网页转书')
        WebBookBrowser({ appColors: this.activeAppColors(), preview: $webBookPreview, reduceMotion: this.reduceAppMotion(),
           glassLevel: this.appNavBlur(),
          initialPage: this.webBookBrowserPage, initialAddress: this.webBookBrowserAddress,
          openInBrowser: (address: string): void => this.openInternalBrowser(address, this.browserReturnPage),
          appIconBlur: this.appIconBlur(), appIconDark: this.useDarkAppearance(),
          save: (address: string, title: string, author: string, chapters: WebBookChapter[]): Promise<void> =>
            this.saveWebBook(address, title, author, chapters) })
      }.width('100%').height('100%').padding({ left: contentInset(this.availableWidth), right: contentInset(this.availableWidth),
        top: this.mainPageTopPadding(), bottom: 18 + this.pageGestureInset() })
    } else if (page === 'subscriptions') {
      this.buildSubscriptionRoute()
    } else if (page === 'localBackup') {
      this.buildLocalBackupPage()
    } else if (page === 'replaceRules') {
      Column({ space: 12 }) {
        this.buildBackHeader('替换规则')
        ReplaceRuleManager({ appColors: this.activeAppColors(), appGlassLevel: this.appNavBlur(),
           reduceMotion: this.reduceAppMotion(), rules: $replaceRules, ready: this.replaceRulesReady,
          loadError: this.replaceLoadError, bottomInset: 18 + this.settingsGestureInset() })
      }.width('100%').height('100%').padding({ left: contentInset(this.availableWidth), right: contentInset(this.availableWidth),
        top: this.mainPageTopPadding() })
    } else if (page === 'sourceSwitch') {
      this.buildSourceSwitchPage()
    } else if (page === 'detail') {
      this.buildDetailPage()
    } else if (page === 'toc') {
      this.buildTocPage()
    } else {
      WithTheme({ theme: nativeControlTheme(this.activeAppColors()) }) {
        Stack() {
          this.buildReaderWorkspace()
          if (this.bookmarksVisible) this.buildBookmarks()
          if (this.chapterSearchVisible) this.buildChapterSearch()
          if (this.readerRulesVisible) this.buildReaderRulePanel()
        }.width('100%').height('100%')
      }
    }
  }

  @Builder
  private buildMainRouteItem(page: string) {
    Stack({ alignContent: Alignment.Bottom }) {
      Column() {
        this.buildPageContent(page)
      }.width('100%').height('100%').constraintSize({ maxWidth: appPageMaxWidth(page) })
      if (this.scrollingFrostPage === page && this.currentPage === page) this.buildImmersiveEdgeFrost()
    }.width('100%').height('100%')
  }

  @Builder
  private buildMainPager() {
    Swiper(this.mainSwiper) {
      this.buildMainRouteItem('shelf')
      this.buildMainRouteItem('explore')
      this.buildMainRouteItem('subscriptions')
      this.buildMainRouteItem('browser')
      this.buildMainRouteItem('settings')
    }.width('100%').height('100%').id(MAIN_PAGER_ID)
      .onAppear(() => this.scrollFrameRate.configureSwiper(MAIN_PAGER_ID, this.scrollDisplayId))
      .index(appMainIndex(this.lastMainPage)).loop(false).indicator(false).displayArrow(false)
      .effectMode(EdgeEffect.None).duration(this.reduceAppMotion() ? 0 : APP_PAGE_ENTER_MS)
      .curve(this.reduceAppMotion() ? Curve.Linear : this.appAnimationCurve(true))
      .disableSwipe(!this.showsMainNavigation() || this.keyboardVisible || this.mainChildSwipe ||
         this.browserReading() || (this.currentPage === 'browser' && this.browserToolsPanel.length > 0))
      .onContentDidScroll((_selected: number, index: number, position: number): void => {
        this.updateMainNavPosition(index, position);
      })
      .onAnimationStart((current: number, target: number): void => this.prepareMainSwipe(current, target))
      .onChange((index: number): void => this.commitMainSwipe(index))
      .onAnimationEnd((index: number): void => {
        if (APP_MAIN_PAGES[index] === this.mainSwipeTarget) this.mainSwipeTarget = '';
        this.mainNavProgress = -1;
      })
      .onDisAppear((): void => { this.mainSwipeTarget = ''; this.mainNavProgress = -1; this.mainChildSwipe = false; })
  }

  @Builder
  private buildPage() {
    Stack({ alignContent: Alignment.Top }) {
      Stack({ alignContent: Alignment.Top }) {
        if (this.readerSection.length === 0) {
          Stack() { this.buildMainPager() }.width('100%').height('100%')
            .visibility(appMainIndex(this.currentPage) >= 0 ? Visibility.Visible : Visibility.Hidden)
        }
        // Keep the route host mounted so ArkUI can animate a page being removed on return to a main tab.
        ForEach(this.readerSection.length > 0 || appMainIndex(this.currentPage) < 0 ? [this.currentPage] : [],
          (page: string) => {
            Stack() {
              Column() { this.buildPageContent(page) }.width('100%').height('100%')
              if (this.scrollingFrostPage === page && this.currentPage === page) this.buildImmersiveEdgeFrost()
            }.width('100%').height('100%')
              .constraintSize({ maxWidth: page === 'reader' ? '100%' : appPageMaxWidth(page) })
              .transition(this.routeTransition(page))
          }, (page: string): string => page)
      }.width('100%').height('100%').translate({ x: this.supportsAppBackDrag() && !this.readerDetailOpen ? this.backDragX : 0 })
      if (this.supportsAppBackDrag()) this.buildAppBackDragZone()

      ChapterWebHost({ queue: this.chapterWeb })

      // ArkWeb 仅是辅助规则环境，搜索、探索、详情、目录和正文页均为 ArkUI。
      Web({ src: 'resource://rawfile/rule_sandbox.html', controller: this.controller })
        .javaScriptAccess(true)
        .javaScriptProxy({
          object: this.evaluator.getNativeBridge(),
          name: 'LegadoRuleBridge',
          methodList: ['request', 'loginView', 'verification', 'crypto', 'userAgent', 'refreshExplore', 'toast', 'complete'],
          controller: this.controller
        })
        .domStorageAccess(false)
        .fileAccess(false)
        .blockNetwork(true)
        .mixedMode(MixedMode.None)
        .onLoadIntercept((event) => event.data.isMainFrame() &&
          event.data.getRequestUrl() !== 'resource://rawfile/rule_sandbox.html')
        .onPageBegin(() => {
          this.mainFrameError = '';
        })
        .onPageEnd(() => {
          this.jsReady = true;
           void this.fillImportedBookDetails();
          this.evaluator.setReady(true);
          this.restoreExploreSelection();
          this.refreshSearchScope();
          this.tryRunPendingSearch();
          hilog.info(LOG_DOMAIN, LOG_TAG, 'Rule sandbox loaded.');
        })
        .onErrorReceive((event) => {
          if (event.request.isMainFrame()) {
            this.jsReady = false;
            this.evaluator.setReady(false);
            this.mainFrameError = `规则环境加载失败：${event.error.getErrorInfo()}`;
            this.setError(this.mainFrameError);
          }
        })
        .width(1)
        .height(1)
        .opacity(0).hitTestBehavior(HitTestMode.None).accessibilityLevel('no')

      if (this.mainFrameError.length > 0) {
        Text(this.mainFrameError)
          .width('100%')
          .fontSize(13)
          .fontColor('#FFFFFFFF')
          .backgroundColor('#CCB3261E')
          .padding(12)
      }
    }
    .width('100%')
    .layoutWeight(1)
  }

  private onScrollDisplayChanged(): void {
    this.scrollFrameRate.stop();
    this.scrollFrameRate.configureSwiper(MAIN_PAGER_ID, this.scrollDisplayId);
  }

  private onScrollForegroundChanged(): void {
    if (!this.scrollForeground) this.scrollFrameRate.stop();
  }

  private trackAdaptiveScroll(page: string, owner: string, delta: number, state: ScrollState): void {
    if (page === this.currentPage && this.appPageVisible && this.scrollForeground) {
      this.scrollFrameRate.track(owner, this.scrollDisplayId, delta, state);
    }
  }

  private trackScrollingFrost(page: string, delta: number, state: ScrollState): void {
    this.trackAdaptiveScroll(page, page, delta, state);
    if (page !== this.currentPage || page === 'reader' || !this.appPageVisible || this.keyboardVisible) return;
    if (state === ScrollState.Idle) {
      if (this.scrollingFrostPage === page) this.clearScrollingFrost();
      return;
    }
    if (!Number.isFinite(delta) || delta === 0 ||
      (state !== ScrollState.Scroll && this.scrollingFrostPage !== page)) return;
    if (this.scrollingFrostPage !== page) this.scrollingFrostPage = page;
    this.scrollingFrostDeadline = Date.now() + 120;
    if (this.scrollingFrostTimer < 0) this.scheduleScrollingFrostEnd(120);
  }

  private scheduleScrollingFrostEnd(delay: number): void {
    this.scrollingFrostTimer = setTimeout(() => {
      this.scrollingFrostTimer = -1;
      const remaining = this.scrollingFrostDeadline - Date.now();
      if (remaining > 0) this.scheduleScrollingFrostEnd(remaining);
      else this.clearScrollingFrost();
    }, delay);
  }

  private clearScrollingFrost(): void {
    if (this.scrollingFrostTimer >= 0) clearTimeout(this.scrollingFrostTimer);
    this.scrollingFrostTimer = -1;
    this.scrollingFrostDeadline = 0;
    if (this.scrollingFrostPage) this.scrollingFrostPage = '';
  }

  @Builder
  private buildImmersiveEdgeFrost() {
    if (this.systemTopInset > 0) {
      this.buildImmersiveFrostStrip(true, Math.min(76, this.systemTopInset + 8))
    }
    if (this.currentPage !== 'sources' && !this.keyboardVisible &&
      !((this.appNavBlur() === APP_CLEAR_GLASS || this.appNavBlur() === APP_LIQUID_GLASS) &&
        this.mainNavigationShown()) &&
      (this.floatingMainNavVisible() || !this.playbackBarVisible() || this.browserReading()) &&
      this.readerNavigationInset > 0) {
      this.buildImmersiveFrostStrip(false, Math.min(56, this.readerNavigationInset + 8))
    }
  }

  @Builder
  private buildImmersiveFrostStrip(top: boolean, height: number) {
    // Each strip is a leaf. A transparent full-page wrapper can still leave its children in the hit-test tree.
    Column().width('100%').height(height)
      .position(top ? { top: 0, left: 0 } : { bottom: 0, left: 0 })
      .expandSafeArea([SafeAreaType.SYSTEM, SafeAreaType.CUTOUT], top ? [SafeAreaEdge.TOP] : [SafeAreaEdge.BOTTOM])
      .hitTestBehavior(HitTestMode.None).accessibilityLevel('no')
      .backdropBlur(5)
      .opacity(0.65)
      .linearGradient({ direction: top ? GradientDirection.Bottom : GradientDirection.Top,
        colors: [[`#44${this.activeAppColors().background.slice(-6)}`, 0], ['#00000000', 1]] })
  }

  @Builder
  private buildRouteOverlays() {
    if (this.currentPage === 'shelf' && this.shelfRefreshNotice.length > 0) this.buildShelfRefreshNotice()
    if (this.currentPage === 'shelf' && this.shelfActionBook !== null) this.buildShelfBookActionOverlay(this.shelfActionBook)
    if (this.currentPage === 'shelf' && this.shelfSelectionGroupsOpen) this.buildShelfSelectionGroupOverlay()
    if (this.readerLayoutRoute) this.buildReaderLayoutOverlay()
    if (this.currentPage === 'reader' && this.reviewTarget !== null) this.buildSourceReviewOverlay()
    if (this.currentPage === 'toc' && this.tocDownloadCustomOpen) this.buildTocDownloadDialog()
  }

  build() {
    Stack() {
      if (!this.initialPresentationReady) {
        Column().width('100%').height('100%').backgroundColor($r('sys.color.ohos_id_color_background'))
          .expandSafeArea([SafeAreaType.SYSTEM, SafeAreaType.CUTOUT], [SafeAreaEdge.TOP, SafeAreaEdge.BOTTOM])
      } else {
        // The decoration can occupy the full window independently of the page and its controls.
        Stack() {
          if (this.currentPage === 'reader') {
            this.buildReaderBackground()
          } else {
            Column().width('100%').height('100%').backgroundColor(this.activeAppColors().background)
              .expandSafeArea([SafeAreaType.SYSTEM, SafeAreaType.CUTOUT],
                [SafeAreaEdge.TOP, SafeAreaEdge.BOTTOM, SafeAreaEdge.START, SafeAreaEdge.END])
          }
          if (this.currentPage !== 'reader' && this.appWallpaper.uri) {
            AppWallpaperBackground({ value: this.appWallpaper, viewportWidth: this.backdropWidth || this.windowWidth,
              viewportHeight: this.backdropHeight || this.windowHeight,
              extendSystemBars: !mainPageExtendsBottom() || this.keyboardVisible,
              wash: (this.useDarkAppearance() ? '#99' : '#96') + this.activeAppColors().background.slice(-6) })
          }
        }.attributeModifier(new AppBackdropLayout(!this.keyboardVisible))
          .hitTestBehavior(HitTestMode.None).accessibilityLevel('no-hide-descendants')
          .onAreaChange((_: Area, area: Area): void => {
            if (!mainPageExtendsBottom() || this.currentPage === 'reader' || this.keyboardVisible) return;
            const width = Number(area.width);
            const height = Number(area.height);
            if (width > 0 && height > 0 && (width !== this.backdropWidth || height !== this.backdropHeight)) {
              this.backdropWidth = width;
              this.backdropHeight = height;
            }
          })
        WithTheme({ theme: nativeControlTheme(this.currentPage === 'reader' ?
          this.readerControlPalette() ?? this.activeAppColors() : this.activeAppColors()) }) {
          Column() {
            Stack({ alignContent: Alignment.Bottom }) {
              Row() {
                if (this.mainRailVisible()) this.buildMainRail()
                Stack({ alignContent: Alignment.Bottom }) {
                  Column() { this.buildPage() }.width('100%').height('100%')
                  if (this.currentPage === 'shelf' && this.shelfManageOpen) this.buildShelfManagementOverlay()
                  if (this.mainRailVisible()) this.buildRouteOverlays()
                }.layoutWeight(1).height('100%').clip(this.mainRailVisible())
              }.width('100%').attributeModifier(new MainPageEdgeLayout(this.extendsMainPageTop(),
                  this.extendsMainPageBottom()))
              if (this.floatingMainNavVisible()) {
                if (this.browserReading()) {
                  this.buildMainNavigation()
                } else {
                  this.buildFloatingMainControls()
                }
              }
              if (!this.mainRailVisible()) this.buildRouteOverlays()
            }.width('100%').layoutWeight(1)
            if (this.playbackBarVisible() && !this.floatingMainNavVisible() && !this.browserReading()) this.buildPlaybackBar()
          }.width('100%').height('100%')
        }
      }
    }.width('100%').height('100%')
      .onTouch((event: TouchEvent): void => this.trackRouteTouch(event))
      .onAreaChange((_: Area, area: Area) => {
        const width = Number(area.width);
        const height = Number(area.height);
        if (width > 0 && Math.abs(width - this.availableWidth) >= 1) this.availableWidth = width;
        if (height > 0 && Math.abs(height - this.availableHeight) >= 1) this.availableHeight = height;
      })
  }
}
