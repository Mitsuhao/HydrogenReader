import { APP_SCROLL_BAR_GUTTER, AppScrollBar } from './AppScrollBar';
import { AppSymbol } from './AppSymbol';
import { webview } from '@kit.ArkWeb';
import { common } from '@kit.AbilityKit';
import { url, util } from '@kit.ArkTS';
import { AppCapsuleGlass, AppControlGlass, AppQueryButtonGlass } from './AppNavigationGlass';
import { APP_PAGE_ENTER_MS, APP_PAGE_EXIT_MS, appLayoutAnimation, appNoticeTransition, appOverlayTransition, appRevealTransition, appSpringAnimation } from './AppPageMotion';
import { ReaderActionButton, ReaderToolbarGlass } from './ReaderActionButton';
import { BrowserDownloadsPanel } from './BrowserDownloadsPanel';
import { ThemeColors } from '../core/book/ReaderConfigStore';
import { APP_CARD_RADIUS, colorOn } from '../core/book/AppAppearance';
import { parseWebBookPage, parseWebBookUrl, WebBookPage } from '../core/book/WebBook';
import { BrowserDownloadRecord, browserDownloads } from '../core/browser/BrowserDownloads';
import { BROWSER_AD_RULES_REVISION, BrowserAdRules } from '../core/browser/BrowserAdRules';
import { SHELF_FOREGROUND } from '../core/book/ShelfSmartReach';
import { BROWSER_BOOKMARK_LIMIT, BROWSER_HISTORY_LIMIT, BROWSER_RECENT_LIMIT, BrowserData, BrowserEntry,
  BrowserBookmarkMerge, BrowserStore, browserDestination, browserSuggestions, mergeBrowserBookmarks,
  newBrowserData, prependBrowserEntry } from '../core/browser/BrowserStore';

const DESKTOP_UA: string = 'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/131.0.0.0 Safari/537.36';
const BROWSER_DEFAULT_COLORS: ThemeColors = { background: '#FFF1F3F5', panel: '#FFFFFFFF', text: '#FF202124',
  secondary: '#FF555F6C', accent: '#FF155CF6' };

interface BrowserResource {
  title: string;
  host: string;
  kind: string;
}

const MAX_PAGE_RESOURCES: number = 40;
const MAX_BROWSER_TABS: number = 12;
const MAX_TAB_HISTORY_BYTES: number = 512 * 1024;
const ADDRESS_HEIGHT: number = 56;
const HOME_ICON_SIZE: number = 84;
const HOME_ICON_GAP: number = 14;
const TOP_REVEAL_START: number = 8;

function browserTopRevealDistance(clearance: number): number {
  return Math.max(96, clearance + 24);
}

/** Shrink the address-bar clearance progressively as the page scrolls beneath it. */
function browserTopClearance(clearance: number, scrollY: number): number {
  const progress = Math.max(0, Math.min(1, (scrollY - TOP_REVEAL_START) / browserTopRevealDistance(clearance)));
  return clearance * (1 - progress * progress * (3 - 2 * progress));
}

interface BrowserTab {
  id: number;
  address: string;
  title: string;
  history: Uint8Array | null;
}

function describeBrowserResource(value: string): BrowserResource | null {
  const address = parseWebBookUrl(value);
  if (!address) return null;
  const parsed = url.URL.parseURL(address);
  const filename = parsed.pathname.slice(parsed.pathname.lastIndexOf('/') + 1);
  const extension = filename.split('.').pop()?.toLowerCase() ?? '';
  let kind: string;
  if (/^(apng|avif|gif|heic|ico|jpe?g|png|svg|webp)$/.test(extension)) kind = '图片';
  else if (/^(aac|flac|m4a|mp3|oga|opus|wav)$/.test(extension)) kind = '音频';
  else if (/^(m4v|mov|mp4|ogv|webm)$/.test(extension)) kind = '视频';
  else return null;
  return { title: filename.length <= 64 ? filename : `…${filename.slice(-24)}`, host: parsed.host, kind: kind };
}

/** Retained by Index across app routes. The Web controller is used only while attached. */
export class BrowserSession {
  address: string = '';
  tabs: BrowserTab[] = [{ id: 1, address: '', title: '', history: null }];
  activeTab: number = 1;
  nextTab: number = 2;
  onOpen: ((address: string) => void) | null = null;
  onBack: (() => boolean) | null = null;
  onClearCache: (() => boolean) | null = null;
  onAction: ((action: string) => void) | null = null;
  onImportBookmarks: ((entries: BrowserEntry[]) => Promise<BrowserBookmarkMerge>) | null = null;
  private pendingAction: string = '';
  private store: BrowserStore | null = null;
  private startupData: Promise<BrowserData | null> | null = null;

  prepareStartup(context: common.UIAbilityContext): void {
    this.startupData = this.dataStore(context).load().catch((): BrowserData | null => null);
  }

  async loadStartupData(context: common.UIAbilityContext): Promise<BrowserData> {
    const prepared = this.startupData;
    this.startupData = null;
    return await prepared ?? await this.dataStore(context).load();
  }

  dataStore(context: common.UIAbilityContext): BrowserStore {
    if (this.store === null) this.store = new BrowserStore(context);
    return this.store;
  }

  importBookmarks(context: common.UIAbilityContext, entries: BrowserEntry[]): Promise<BrowserBookmarkMerge> {
    this.startupData = null;
    return this.onImportBookmarks?.(entries) ?? this.dataStore(context).importBookmarks(entries);
  }

  execute(action: string): void {
    if (action === 'reload-backup-settings') this.startupData = null;
    if (this.onAction) this.onAction(action);
    else this.pendingAction = action;
  }

  attachActions(callback: (action: string) => void): void {
    this.onAction = callback;
    const pending = this.pendingAction;
    this.pendingAction = '';
    if (pending) callback(pending);
  }

  open(address: string): void {
    const valid = parseWebBookUrl(address);
    if (!valid) return;
    if (this.onOpen) this.onOpen(valid);
    else this.address = valid;
  }

  back(): boolean {
    return this.onBack?.() ?? false;
  }

  clearCache(): boolean {
    return this.onClearCache?.() ?? false;
  }
}

@Component
export struct BrowserPage {
  session: BrowserSession = new BrowserSession();
  @Link section: string;
  @Link home: boolean;
  @Link desktopMode: boolean;
  @Prop @Watch('syncWebActivity') active: boolean = true;
  @StorageProp(SHELF_FOREGROUND) @Watch('syncWebActivity') private foreground: boolean = true;
  @Link canGoBack: boolean;
  @Prop appColors: ThemeColors | null = null;
  @Prop topPadding: number = 0;
  @Prop bottomPadding: number = 0;
  @Link toolsPanel: string;
  @Prop toolsBottom: number = 12;
  @Prop webTopInset: number = 0;
  @Prop expandWebBottomDrawing: boolean = false;
  @Prop @Watch('applyAdBlock') adBlock: boolean = true;
  @StorageProp(BROWSER_AD_RULES_REVISION) @Watch('applyAdBlock') private adRulesRevision: number = 0;
  @Prop glassLevel: number = 0;
  @Prop dark: boolean = false;
  @Prop @Watch('applySafeBrowsing') safeBrowsing: boolean = true;
  @Prop @Watch('applyHttpsOnly') httpsOnly: boolean = false;
  @Prop browserJavaScript: boolean = true;
  @Prop reduceMotion: boolean = false;
  @Prop motionDamping: number = 2;
  @Prop returnLabel: string = '';
  returnToApp: () => void = () => {};
  closeSection: () => void = () => {};
  sectionTransition: () => TransitionEffect = () => TransitionEffect.IDENTITY;
  convert: (address: string, page: WebBookPage) => void = () => {};
  @State private data: BrowserData = newBrowserData();
  @State private ready: boolean = false;
  @State private tabs: BrowserTab[] = [];
  @State private tabId: number = 1;
  @State private webEpoch: number = 0;
  @StorageProp('legadoKeyboardVisible') private keyboardVisible: boolean = false;
  @StorageProp('legadoWindowHeight') private windowHeight: number = 600;
  @State private viewportHeight: number = 0;
  @State private webScrollY: number = 0;
  @State private navigationVeilOpacity: number = 0;
  @State private initialUrl: string = '';
  @State private attached: boolean = false;
  @State private loaded: boolean = false;
  @State private loading: boolean = false;
  @State private extracting: boolean = false;
  @State private pageUrl: string = '';
  @State private pageTitle: string = '';
  @State private field: string = '';
  @State private suggestionQuery: string = '';
  @State private suggestionsOpen: boolean = false;
  @State private error: string = '';
  @State private resources: BrowserResource[] = [];
  private controller: webview.WebviewController | null = null;
  private pendingHistory: Uint8Array | null = null;
  private store: BrowserStore | null = null;
  private mounted: boolean = true;
  private generation: number = 0;
  private failed: boolean = false;
  private normalUserAgent: string = '';
  private pendingNavigation: string = '';
  private pendingRestoration: boolean = false;
  @State private webSuspended: boolean = false;
  private downloadRunning: boolean = false;
  private stopWatchingDownloads: (() => void) | null = null;
  private backTapTimer: number = -1;
  private backLongPressed: boolean = false;
  private pendingConversion: WebBookPage | null = null;
  private pendingConversionAddress: string = '';

  aboutToAppear(): void {
    this.mounted = true;
    this.tabId = this.session.activeTab;
    this.tabs = this.session.tabs.slice();
    this.pendingHistory = this.tabs.find((tab: BrowserTab): boolean => tab.id === this.tabId)?.history ?? null;
    this.session.onOpen = (address: string): void => this.openAddress(address);
    this.session.onBack = (): boolean => this.backBrowser();
    this.session.onClearCache = (): boolean => this.clearCache();
    this.stopWatchingDownloads = browserDownloads().subscribe((records: BrowserDownloadRecord[]) => {
      const active = records.some((record: BrowserDownloadRecord): boolean => record.status === 'active');
      if (active === this.downloadRunning) return;
      this.downloadRunning = active;
      this.syncWebActivity();
    });
    const ready = this.readData();
    this.session.onImportBookmarks = async (entries: BrowserEntry[]): Promise<BrowserBookmarkMerge> => {
      await ready;
      return this.importBookmarks(entries);
    };
  }

  aboutToDisappear(): void {
    this.cancelBackTap();
    this.rememberTab();
    this.mounted = false;
    this.generation++;
    this.stopWatchingDownloads?.();
    this.stopWatchingDownloads = null;
    this.canGoBack = false;
    this.session.onOpen = null;
    this.session.onBack = null;
    this.session.onClearCache = null;
    this.session.onAction = null;
    this.session.onImportBookmarks = null;
  }

  private context(): common.UIAbilityContext {
    return this.getUIContext().getHostContext() as common.UIAbilityContext;
  }

  private colors(): ThemeColors {
    return this.appColors ?? BROWSER_DEFAULT_COLORS;
  }

  private buttonGlass(primary: boolean = false): AppCapsuleGlass {
    return new AppCapsuleGlass(this.glassLevel, primary ? this.colors().accent : this.colors().panel,
      20, false, true, this.reduceMotion, true, true, !this.dark);
  }

  private notify(message: string): void {
    this.getUIContext().getPromptAction().showToast({ message: message });
  }

  private async readData(): Promise<void> {
    try {
      this.store = this.session.dataStore(this.context());
      const data = await this.session.loadStartupData(this.context());
      if (!this.mounted) return;
      this.data = data;
      this.desktopMode = data.desktop;
    } catch (_) {
      if (!this.mounted) return;
      this.error = '无法读取浏览记录';
    }
    this.ready = true;
    const address = this.session.address;
    if (address) this.openAddress(address, true);
    this.session.attachActions((action: string): void => this.handleAction(action));
  }

  private copyData(): BrowserData {
    return { history: this.data.history, bookmarks: this.data.bookmarks,
      recent: this.data.recent, desktop: this.data.desktop };
  }

  private saveData(data: BrowserData): void {
    this.data = data;
    const store = this.store;
    if (store === null) return;
    store.save(data).catch((): void => {
      if (this.mounted) this.error = '无法保存浏览设置或记录';
    });
  }

  private async importBookmarks(entries: BrowserEntry[]): Promise<BrowserBookmarkMerge> {
    const store = this.store;
    if (store === null) throw new Error('浏览器书签服务尚未就绪');
    if (!this.mounted) return store.importBookmarks(entries);
    const before = this.data;
    const result = mergeBrowserBookmarks(before.bookmarks, entries);
    if (result.added === 0) return result;
    const data = this.copyData();
    data.bookmarks = result.bookmarks;
    this.data = data;
    try {
      await store.save(data);
    } catch (_) {
      if (this.data === data) this.data = before;
      throw new Error('无法保存书签，请稍后重试');
    }
    return result;
  }

  private browserContentTransition(offset: number): TransitionEffect {
    return appRevealTransition(this.motionDamping, this.reduceMotion, offset);
  }

  private animateWebNavigation(): void {
    if (this.reduceMotion || !this.mounted || !this.active || !this.foreground || this.home) return;
    // Animate a separate ArkUI layer so ArkWeb history, playback and input stay on the existing surface.
    this.getUIContext().keyframeAnimateTo({}, [
      { duration: 32, curve: Curve.EaseOut, event: (): void => { this.navigationVeilOpacity = 0.10; } },
      { duration: APP_PAGE_EXIT_MS, curve: Curve.EaseOut, event: (): void => { this.navigationVeilOpacity = 0; } }
    ]);
  }

  private openAddress(value: string, restoring: boolean = false): void {
    const address = parseWebBookUrl(value);
    if (!address) return;
    if (this.httpsOnly && !address.startsWith('https://')) {
      this.error = '仅 HTTPS 已开启，此地址未打开';
      return;
    }
    this.session.address = address;
    if (!this.ready) return;
    if (this.webSuspended || !this.active || !this.foreground) {
      this.pendingNavigation = address;
      this.pendingRestoration = restoring;
      return;
    }
    if (this.controller === null) {
      try {
        this.controller = new webview.WebviewController();
      } catch (_) {
        this.error = '无法初始化网页';
        return;
      }
    }
    this.pendingNavigation = '';
    if (!restoring) this.section = 'main';
    this.home = false;
    this.webScrollY = 0;
    this.pendingConversion = null;
    if (!restoring) this.toolsPanel = '';
    this.field = address;
    this.dismissSuggestions();
    this.resources = [];
    this.error = '';
    this.loaded = false;
    this.loading = true;
    this.failed = false;
    this.generation++;
    if (!restoring) this.animateWebNavigation();
    if (!this.initialUrl) {
      this.initialUrl = address;
    } else if (this.attached) {
      try { this.controller?.loadUrl(address); } catch (_) { this.markFailed('无法打开该网页'); }
    } else {
      this.pendingNavigation = address;
    }
  }

  private submit(value: string): void {
    if (!this.active || !this.ready) return;
    const entry = browserDestination(value);
    if (entry === null) {
      this.error = '请输入搜索词或有效的网页地址';
      return;
    }
    if (entry.kind === 'search') {
      const data = this.copyData();
      data.recent = prependBrowserEntry(data.recent, entry, BROWSER_RECENT_LIMIT);
      this.saveData(data);
    }
    this.openAddress(entry.url);
  }

  private attachWeb(): void {
    const controller = this.controller;
    if (controller === null) return;
    this.attached = true;
    this.applySafeBrowsing();
    this.applyAdBlock();
    this.syncWebActivity();
    try {
      browserDownloads().attach(controller, this.context());
    } catch (_) {
      this.error = '浏览器下载未能初始化';
    }
    try {
      this.normalUserAgent = webview.WebviewController.getDefaultUserAgent();
      if (this.data.desktop) this.controller?.setCustomUserAgent(DESKTOP_UA);
    } catch (_) {
      this.error = '浏览器显示模式未能初始化';
    }
    this.syncWebActivity();
    const history = this.pendingHistory;
    this.pendingHistory = null;
    if (history !== null && history.byteLength > 0 && history.byteLength <= MAX_TAB_HISTORY_BYTES) {
      try {
        this.controller?.restoreWebState(history);
        this.updateBackAvailability();
      } catch (_) {
        // The active tab still opens its saved address if ArkWeb cannot restore its history.
      }
    }
  }

  private syncWebActivity(): void {
    if (!this.mounted) return;
    const suspend = !(this.active && this.foreground) && !this.downloadRunning && !this.extracting;
    if (this.attached && suspend !== this.webSuspended) {
      this.webSuspended = suspend;
      if (suspend) {
        try { this.controller?.pauseAllMedia(); } catch (_) {}
        try { this.controller?.onInactive(); } catch (_) {}
      } else {
        try { this.controller?.onActive(); } catch (_) {}
      }
    }
    if (this.active && this.foreground && this.pendingNavigation && (this.attached || !this.initialUrl)) {
      // Defer the load until ArkUI has applied the updated blockNetwork attribute.
      setTimeout((): void => {
        if (!this.mounted || !this.active || !this.foreground || !this.pendingNavigation) return;
        const address = this.pendingNavigation;
        const restoring = this.pendingRestoration;
        this.pendingNavigation = '';
        this.openAddress(address, restoring);
      }, 0);
    }
    if (this.active && this.foreground && !this.pendingNavigation && this.pendingConversion !== null &&
      this.section === 'main' && !this.home) {
      const page = this.pendingConversion;
      this.pendingConversion = null;
      this.toolsPanel = '';
      this.convert(this.pendingConversionAddress, page);
    }
  }

  private applyAdBlock(): void {
    if (!this.attached) return;
    try {
      this.controller?.enableAdsBlock(this.adBlock && BrowserAdRules.ensure(this.context()));
    } catch (_) {
      if (this.adBlock && this.active) this.notify('此设备暂无法启用广告屏蔽');
    }
  }

  private updateBackAvailability(): void {
    try {
      this.canGoBack = this.attached && !this.home && this.controller?.accessBackward() === true;
    } catch (_) {
      this.canGoBack = false;
    }
  }

  private applySafeBrowsing(): void {
    if (!this.attached) return;
    try {
      this.controller?.enableSafeBrowsing(this.safeBrowsing);
    } catch (_) {
      if (this.mounted) this.error = '无法更新此窗口的网站安全检查';
    }
  }

  private applyHttpsOnly(): void {
    if (!this.httpsOnly || !this.session.address.startsWith('http://')) return;
    this.goHome();
    this.error = '仅 HTTPS 已开启，已退出 HTTP 网页';
  }

  private blocksMainNavigation(value: string): boolean {
    const address = parseWebBookUrl(value);
    if (!address) return true;
    if (this.httpsOnly && !address.startsWith('https://')) {
      this.markFailed('仅 HTTPS 已开启，此地址未打开');
      return true;
    }
    return false;
  }

  private recordResource(value: string): void {
    // Observe the active page's ordinary media requests. Keep only a display name and host in memory.
    if (!this.mounted || this.home || this.failed || this.resources.length >= MAX_PAGE_RESOURCES) return;
    if (this.httpsOnly && !value.startsWith('https://')) return;
    const resource = describeBrowserResource(value);
    if (resource === null || this.resources.some((item: BrowserResource): boolean =>
      item.host === resource.host && item.title === resource.title)) return;
    this.resources = this.resources.concat([resource]);
  }

  private pageBegan(value: string): void {
    if (!this.mounted) return;
    this.generation++;
    this.webScrollY = 0;
    this.failed = false;
    this.loading = true;
    this.loaded = false;
    this.pageTitle = '';
    this.resources = [];
    this.error = '';
    const address = parseWebBookUrl(value);
    if (address && !this.home) this.field = address;
  }

  private pageEnded(value: string): void {
    if (!this.mounted || this.failed || this.home) return;
    const address = parseWebBookUrl(value);
    if (!address) return;
    let title = this.pageTitle;
    try {
      // A completion for a superseded load must not replace the current page or enter history.
      if (parseWebBookUrl(this.controller?.getUrl() ?? '') !== address) return;
      title = this.controller?.getTitle().trim().slice(0, 160) || address;
    } catch (_) {
      if (!title) title = address;
    }
    this.updateBackAvailability();
    this.pageUrl = address;
    if (!this.home) {
      this.session.address = address;
      this.field = address;
    }
    this.pageTitle = title;
    this.updateTab(address, title);
    this.loaded = true;
    this.loading = false;
    const visit: BrowserEntry = { url: address, title: title, kind: 'visit', time: Date.now() };
    const recent = this.data.recent.some((entry: BrowserEntry): boolean => entry.kind === 'search' && entry.url === address) ?
      this.data.recent : prependBrowserEntry(this.data.recent, visit, BROWSER_RECENT_LIMIT);
    const data = this.copyData();
    data.recent = recent;
    data.history = prependBrowserEntry(data.history, visit, BROWSER_HISTORY_LIMIT);
    this.saveData(data);
  }

  private markFailed(message: string): void {
    this.failed = true;
    this.loading = false;
    this.loaded = false;
    this.error = message;
  }

  private dismissSuggestions(): void {
    this.suggestionsOpen = false;
    this.suggestionQuery = '';
  }

  private updateTab(address: string, title: string, history: Uint8Array | null = null): void {
    this.tabs = this.tabs.map((tab: BrowserTab): BrowserTab => tab.id === this.tabId ?
      { id: tab.id, address: address, title: title, history: history } : tab);
    this.session.tabs = this.tabs.slice();
  }

  private rememberTab(): void {
    let history: Uint8Array | null = null;
    if (!this.home && this.loaded && this.attached) {
      try {
        const snapshot = this.controller?.serializeWebState();
        if (snapshot !== undefined && snapshot.byteLength <= MAX_TAB_HISTORY_BYTES) history = snapshot;
      } catch (_) {}
    }
    this.updateTab(this.home ? '' : this.session.address, this.home ? '' : this.pageTitle, history);
  }

  private activateTab(tab: BrowserTab): void {
    this.generation++;
    if (this.attached && !this.downloadRunning) {
      try { this.controller?.stop(); } catch (_) {}
      try { this.controller?.pauseAllMedia(); } catch (_) {}
    }
    this.attached = false;
    this.loaded = false;
    this.loading = false;
    this.canGoBack = false;
    this.pendingNavigation = '';
    this.pendingConversion = null;
    this.webSuspended = false;
    this.webScrollY = 0;
    this.pageUrl = '';
    this.pageTitle = '';
    this.error = '';
    this.resources = [];
    this.dismissSuggestions();
    this.tabId = tab.id;
    this.session.activeTab = tab.id;
    this.section = 'main';
    this.toolsPanel = '';
    this.home = true;
    this.field = '';
    this.initialUrl = '';
    this.session.address = '';
    this.controller = null;
    this.webEpoch++;
    this.pendingHistory = tab.history;
    if (tab.address) this.openAddress(tab.address, true);
  }

  private selectTab(id: number): void {
    if (id === this.tabId) {
      this.toolsPanel = '';
      return;
    }
    if (this.downloadRunning || this.extracting) {
      this.notify('当前网页正在下载或转书，完成后即可切换');
      return;
    }
    const tab = this.tabs.find((entry: BrowserTab): boolean => entry.id === id);
    if (tab === undefined) return;
    this.rememberTab();
    this.activateTab(tab);
  }

  private newTab(): void {
    if (this.tabs.length >= MAX_BROWSER_TABS) {
      this.notify(`最多打开 ${MAX_BROWSER_TABS} 个网页`);
      return;
    }
    if (this.downloadRunning || this.extracting) {
      this.notify('当前网页正在下载或转书，完成后即可切换');
      return;
    }
    this.rememberTab();
    const tab: BrowserTab = { id: this.session.nextTab++, address: '', title: '', history: null };
    this.tabs = this.tabs.concat([tab]);
    this.session.tabs = this.tabs.slice();
    this.activateTab(tab);
  }

  private closeTab(id: number): void {
    const current = id === this.tabId;
    if (current && (this.downloadRunning || this.extracting)) {
      this.notify('当前网页正在下载或转书');
      return;
    }
    const index = this.tabs.findIndex((tab: BrowserTab): boolean => tab.id === id);
    if (index < 0) return;
    this.tabs = this.tabs.filter((tab: BrowserTab): boolean => tab.id !== id);
    if (this.tabs.length === 0) this.tabs = [{ id: this.session.nextTab++, address: '', title: '', history: null }];
    this.session.tabs = this.tabs.slice();
    if (current) this.activateTab(this.tabs[Math.min(index, this.tabs.length - 1)]);
  }

  private goHome(): void {
    this.generation++;
    if (this.loading && this.attached) {
      try { this.controller?.stop(); } catch (_) {}
    }
    this.pendingNavigation = '';
    this.loading = false;
    this.section = 'main';
    this.home = true;
    this.canGoBack = false;
    this.pendingConversion = null;
    this.toolsPanel = '';
    this.resources = [];
    this.session.address = '';
    this.updateTab('', '');
    this.field = '';
    this.error = '';
    this.dismissSuggestions();
  }

  private backBrowser(): boolean {
    if (!this.active) return false;
    if (this.suggestionsOpen) {
      this.dismissSuggestions();
      return true;
    }
    if (this.section !== 'main') {
      this.section = 'main';
      return true;
    }
    if (this.toolsPanel) { this.closeTools(); return true; }
    if (this.home) return false;
    this.goBackWeb();
    return true;
  }

  private goBackWeb(): void {
    if (this.attached) {
      try {
        if (this.controller?.accessBackward()) {
          this.controller?.backward();
          this.animateWebNavigation();
          return;
        }
      } catch (_) {}
    }
    this.goHome();
  }

  private clearCache(): boolean {
    const controller = this.controller;
    if (!this.attached || controller === null) return false;
    try {
      controller.removeCache(true);
      return true;
    } catch (_) {
      return false;
    }
  }

  private refresh(): void {
    if (!this.attached) return;
    try {
      this.controller?.refresh();
      this.animateWebNavigation();
    } catch (_) {
      this.error = '无法刷新此页';
    }
  }

  private toggleDesktop(): void {
    const desktop = !this.data.desktop;
    try {
      if (this.attached) {
        this.controller?.setCustomUserAgent(desktop ? DESKTOP_UA : this.normalUserAgent);
        if (!this.home) this.refresh();
      }
      const data = this.copyData();
      data.desktop = desktop;
      this.saveData(data);
      this.desktopMode = desktop;
      this.notify(desktop ? '已请求桌面网站' : '已切换回移动网站');
    } catch (_) {
      this.error = '无法切换网站显示模式';
    }
  }

  private hasBookmark(): boolean {
    return this.pageUrl.length > 0 && this.data.bookmarks.some((entry: BrowserEntry): boolean => entry.url === this.pageUrl);
  }

  private toggleBookmark(): void {
    if (!this.loaded) return;
    if (this.hasBookmark()) {
      this.removeBookmark(this.pageUrl);
      this.notify('已移除书签');
      return;
    }
    const entry: BrowserEntry = { url: this.pageUrl, title: this.pageTitle || this.pageUrl, time: Date.now(), kind: 'visit' };
    const data = this.copyData();
    data.bookmarks = prependBrowserEntry(data.bookmarks, entry, BROWSER_BOOKMARK_LIMIT);
    this.saveData(data);
    this.notify('已添加书签');
  }

  private removeBookmark(address: string): void {
    const data = this.copyData();
    data.bookmarks = data.bookmarks.filter((entry: BrowserEntry): boolean => entry.url !== address);
    this.saveData(data);
  }

  private handleAction(action: string): void {
    if (action === 'convert') {
      void this.convertPage();
      return;
    }
    if (action === 'reload-backup-settings') {
      this.store?.load().then((data: BrowserData): void => {
        if (!this.mounted) return;
        this.data = data;
        this.desktopMode = data.desktop;
        if (this.normalUserAgent) {
          this.controller?.setCustomUserAgent(data.desktop ? DESKTOP_UA : this.normalUserAgent);
        }
      }).catch((): void => {});
      return;
    }
    this.dismissSuggestions();
    this.error = '';
    this.toolsPanel = '';
    if (action === 'home') {
      this.goHome();
    } else if (action === 'bookmark') {
      if (this.home || !this.loaded) this.notify('打开网页后可添加书签');
      else this.toggleBookmark();
    } else if (action === 'back') {
      if (this.active && !this.home && this.section === 'main' && this.canGoBack) this.goBackWeb();
    } else if (action === 'tabs' && this.active && this.section === 'main') {
      this.toolsPanel = 'tabs';
    } else if (action === 'desktop') {
      this.toggleDesktop();
    } else if (action === 'bookmarks' || action === 'history' || action === 'downloads' || action === 'resources') {
      this.section = action;
    }
  }

  private async convertPage(): Promise<void> {
    if (!this.active || !this.loaded || this.home || this.extracting || !this.pageUrl) return;
    if (!this.browserJavaScript) {
      this.notify('请在浏览器设置中开启 JavaScript 后转书');
      return;
    }
    const controller = this.controller;
    if (controller === null) return;
    this.extracting = true;
    this.syncWebActivity();
    this.error = '';
    const generation = this.generation;
    const address = this.pageUrl;
    try {
      const script = this.context().resourceManager.getRawFileContentSync('web_book_extract.js');
      const raw = await controller.runJavaScript(util.TextDecoder.create('utf-8').decodeToString(script));
      if (!this.mounted || generation !== this.generation || this.section !== 'main') return;
      const page = parseWebBookPage(raw, address);
      if (page.chapters.length === 0 && page.links.length === 0) {
        this.error = '此页未识别到正文或目录，可先打开一章再转书';
        return;
      }
      await webview.WebCookieManager.saveCookieAsync().catch(() => {});
      if (!this.mounted || generation !== this.generation || this.section !== 'main') return;
      this.pendingConversion = page;
      this.pendingConversionAddress = address;
    } catch (_) {
      if (this.mounted && generation === this.generation) this.error = '无法提取此页，请刷新后重试';
    } finally {
      if (this.mounted) {
        this.extracting = false;
        this.syncWebActivity();
      }
    }
  }

  private showsPageRefresh(): boolean {
    return !this.home && this.attached;
  }

  /** 返回和刷新同进同出：只要打开了网页就出现，历史不足时只是变淡。 */
  private showsPageBack(): boolean {
    return !this.home && this.attached;
  }

  private cancelBackTap(): void {
    if (this.backTapTimer < 0) return;
    clearTimeout(this.backTapTimer);
    this.backTapTimer = -1;
  }

  /** 单击返回上一页；双击打开网页列表；长按回主页。 */
  private tapBack(): void {
    if (!this.showsPageBack() || !this.active) return;
    this.dismissSuggestions();
    if (this.backLongPressed) { this.backLongPressed = false; return; }
    if (this.backTapTimer >= 0) {
      this.cancelBackTap();
      this.toolsPanel = 'tabs';
      return;
    }
    this.backTapTimer = setTimeout((): void => {
      this.backTapTimer = -1;
      if (this.goBackEnabled()) this.goBackWeb();
    }, 275);
  }

  private goBackEnabled(): boolean {
    return this.canGoBack && !this.extracting && this.active;
  }

  @Builder
  private pageBackSlot() {
    Stack({ alignContent: Alignment.End }) {
      Button({ type: ButtonType.Circle, buttonStyle: ButtonStyleMode.NORMAL }) {
        AppSymbol({ icon: $r('sys.symbol.arrow_left'), glyphSize: 22, color: this.colors().icon ?? colorOn(this.colors().panel) })
      }.width(46).height(46).padding(0)
        .attributeModifier(new AppControlGlass<ButtonAttribute>(this.glassLevel, this.colors().panel, 23,
          false, true, this.reduceMotion, true, true, !this.dark))
        .accessibilityText('返回上一页')
        .enabled(this.showsPageBack() && this.goBackEnabled())
        .onClick(() => this.tapBack())
        .priorityGesture(LongPressGesture({ repeat: false, duration: 500 }).onAction(() => {
          if (!this.showsPageBack() || !this.active) return;
          this.backLongPressed = true;
          this.cancelBackTap();
          this.dismissSuggestions();
          this.goHome();
        }))
        .opacity(this.canGoBack ? 1 : 0.48)
        // 从搜索框边缘剥离出来：宽度展开由外层裁剪，按钮从框边滑出并短暂淡入。
        .scale({ x: this.showsPageBack() ? 1 : 0.9, y: this.showsPageBack() ? 1 : 0.9 })
        .translate({ x: this.showsPageBack() ? 0 : 5 })
        .opacity(this.showsPageBack() ? (this.canGoBack ? 1 : 0.48) : 0)
        .animation(appSpringAnimation(this.motionDamping, this.reduceMotion))
    }.width(this.showsPageBack() ? 52 : 0).height(46).clip(true)
      .animation(appLayoutAnimation(this.reduceMotion))
      .accessibilityLevel(this.showsPageBack() ? 'auto' : 'no-hide-descendants')
  }

  @Builder
  private pageRefreshSlot() {
    Stack({ alignContent: Alignment.Start }) {
      Button({ type: ButtonType.Circle, buttonStyle: ButtonStyleMode.NORMAL }) {
        AppSymbol({ icon: $r('sys.symbol.arrow_clockwise'), glyphSize: 22, color: this.colors().icon ?? colorOn(this.colors().panel) })
      }.width(46).height(46).padding(0)
        .attributeModifier(new AppControlGlass<ButtonAttribute>(this.glassLevel, this.colors().panel, 23,
          false, true, this.reduceMotion, true, true, !this.dark))
        .accessibilityText('刷新网页')
        .enabled(this.showsPageRefresh() && this.active && !this.extracting)
        .onClick(() => { this.dismissSuggestions(); this.refresh(); })
        .scale({ x: this.showsPageRefresh() ? 1 : 0.9, y: this.showsPageRefresh() ? 1 : 0.9 })
        .translate({ x: this.showsPageRefresh() ? 0 : -5 })
        .opacity(this.showsPageRefresh() ? 1 : 0)
        .animation(appSpringAnimation(this.motionDamping, this.reduceMotion))
    }.width(this.showsPageRefresh() ? 52 : 0).height(46).clip(true)
      .animation(appLayoutAnimation(this.reduceMotion))
      .accessibilityLevel(this.showsPageRefresh() ? 'auto' : 'no-hide-descendants')
  }

  @Builder
  private addressBar() {
    Row({ space: 6 }) {
      this.pageBackSlot()
      TextInput({ text: this.field, placeholder: '输入搜索词或网址' })
        .layoutWeight(1).height(46).maxLength(2048).enterKeyType(EnterKeyType.Search)
        .fontColor(this.colors().text).placeholderColor(this.colors().secondary)
        .accessibilityText('搜索词或网址')
        .attributeModifier(new AppControlGlass<TextInputAttribute>(this.glassLevel, this.colors().panel, 23,
          false, true, this.reduceMotion, false))
        .onFocus(() => { this.suggestionQuery = ''; this.suggestionsOpen = true; })
        .onChange((value: string) => { this.field = value; this.suggestionQuery = value; })
        .onSubmit(() => { this.submit(this.field); })
      this.pageRefreshSlot()
      Button('搜索')
        .attributeModifier(new AppQueryButtonGlass(this.glassLevel, this.colors().accent, this.reduceMotion, !this.dark))
        .enabled(this.ready).onClick(() => { this.submit(this.field); })
    }.width('100%')
  }

  private removeSuggestion(target: BrowserEntry): void {
    const data = this.copyData();
    data.recent = data.recent.filter((entry: BrowserEntry): boolean =>
      entry.kind !== target.kind || entry.url !== target.url);
    this.saveData(data);
  }

  @Builder
  private suggestionList() {
    if (this.suggestionsOpen && browserSuggestions(this.data.recent, this.suggestionQuery).length > 0) {
      Column() {
        ForEach(browserSuggestions(this.data.recent, this.suggestionQuery), (entry: BrowserEntry) => {
          Row({ space: 4 }) {
            Row({ space: 8 }) {
              Text(entry.kind === 'search' ? '搜索' : '网页').fontSize(12).fontColor(this.colors().secondary)
              Text(entry.title || entry.url).maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
                .layoutWeight(1).fontSize(14).fontColor(this.colors().text)
            }.layoutWeight(1).height(44).accessibilityRole(AccessibilityRoleType.BUTTON)
              .accessibilityText(entry.title || entry.url).onClick(() => { this.openAddress(entry.url); })
            Button({ type: ButtonType.Normal, buttonStyle: ButtonStyleMode.TEXTUAL }) {
              AppSymbol({ icon: $r('sys.symbol.xmark'), glyphSize: 16, color: this.colors().icon ?? this.colors().secondary })
            }.width(40).height(44).padding(0).backgroundColor(Color.Transparent)
              .accessibilityRole(AccessibilityRoleType.BUTTON).accessibilityText(`删除记录：${entry.title || entry.url}`)
              .onClick(() => { this.removeSuggestion(entry); })
          }.width('100%').height(44).padding({ left: 10, right: 4 })
        }, (entry: BrowserEntry): string => `${entry.kind}:${entry.url}`)
      }.width('100%').borderRadius(APP_CARD_RADIUS).backgroundColor(this.colors().panel).clip(true)
        .transition(this.browserContentTransition(-6))
    }
  }

  @Builder
  private homeView() {
    Scroll() {
      Column() {
        if (!this.keyboardVisible) {
          Image($r('app.media.app_icon')).width(HOME_ICON_SIZE).height(HOME_ICON_SIZE).borderRadius(24).clip(true)
            .accessibilityDescription('氢阅读').transition(this.browserContentTransition(10))
        }
      }.width('100%').constraintSize({ maxWidth: 560 }).padding({ left: 18, right: 18,
        top: this.keyboardVisible ? 0 : this.homeContentTop(), bottom: 20 + this.bottomPadding })
    }.width('100%').layoutWeight(1).align(Alignment.Top).scrollBar(BarState.Off)
  }

  @Builder
  private browserTool(icon: string, label: string, action: string, available: boolean = true) {
    Row() {
      ReaderActionButton({ icon: icon, label: label, showLabel: true, dark: this.dark, available: available,
         palette: this.colors().icon ? this.colors() : null,
        action: (): void => this.handleAction(action) })
    }.layoutWeight(1).id(`browser-tool-${action}`)
  }

  @Builder
  private browserToolGrid() {
    Row({ space: 2 }) {
      this.browserTool('home', '主页', 'home')
      this.browserTool('bookmark', '书签', 'bookmarks')
      this.browserTool('history', '历史记录', 'history')
      this.browserTool('addBookmark', '添加书签', 'bookmark')
    }.width('100%')
    Row({ space: 2 }) {
      this.browserTool('download', '下载管理', 'downloads')
      this.browserTool('resources', '资源嗅探', 'resources')
      this.browserTool('book', this.extracting ? '提取中…' : '一键转书', 'convert',
        this.active && !this.home && this.loaded && !this.extracting)
      this.browserTool(this.desktopMode ? 'mobile' : 'desktop',
        this.desktopMode ? '移动网站' : '桌面网站', 'desktop')
    }.width('100%')
  }

  private closeTools(): void {
    this.dismissSuggestions();
    this.toolsPanel = '';
  }

  @Builder
  private toolsPopup() {
    Stack({ alignContent: Alignment.Bottom }) {
      Column().width('100%').height('100%').backgroundColor('#40000000')
        .hitTestBehavior(HitTestMode.Block).onClick(() => this.closeTools()).accessibilityLevel('no')
        .transition(appNoticeTransition(this.reduceMotion))
      Column({ space: 4 }) {
        Row({ space: 4 }) {
          Text('浏览器工具').fontSize(16).fontWeight(FontWeight.Medium)
            .fontColor(this.colors().text).layoutWeight(1)
          if (!this.home || this.returnLabel) {
            Button(this.returnLabel || '返回应用', { buttonStyle: ButtonStyleMode.TEXTUAL }).height(44)
              .fontColor(this.colors().text).onClick(() => { this.closeTools(); this.returnToApp(); })
          }
          Button('关闭', { buttonStyle: ButtonStyleMode.TEXTUAL }).height(44).fontColor(this.colors().text)
            .onClick(() => this.closeTools())
        }.width('100%')
        Scroll() {
          Column({ space: 4 }) {
            this.browserToolGrid()
            if (this.error) Text(this.error).fontSize(13).fontColor(this.colors().secondary).width('100%')
          }.width('100%')
        }.width('100%').layoutWeight(1).align(Alignment.Top)
          .attributeModifier(new AppScrollBar<ScrollAttribute>(this.dark)).padding({ right: APP_SCROLL_BAR_GUTTER })
      }.width('100%').height(186).constraintSize({ maxWidth: 420, maxHeight: '78%' }).padding(10)
        .attributeModifier(new ReaderToolbarGlass<ColumnAttribute>(this.dark, this.colors().icon ? this.colors().panel : ''))
        .id('browser-tools-popup')
        .margin({ left: 12, right: 12, bottom: this.toolsBottom }).hitTestBehavior(HitTestMode.Default)
        .transition(appOverlayTransition(this.motionDamping, this.reduceMotion, true))
    }.width('100%').height('100%').hitTestBehavior(HitTestMode.Default).zIndex(4)
  }

  @Builder
  private webPage(epoch: number) {
    Web({ src: this.initialUrl, controller: this.controller! })
      .verticalScrollBarAccess(false)
      .fileAccess(false).mixedMode(MixedMode.None).javaScriptAccess(this.browserJavaScript).domStorageAccess(true)
      .blockNetwork(this.webSuspended)
      .multiWindowAccess(false).allowWindowOpenMethod(false).geolocationAccess(false)
      .darkMode(this.dark ? WebDarkMode.On : WebDarkMode.Off).forceDarkAccess(this.dark)
      .onControllerAttached(() => { if (this.webEpoch === epoch) this.attachWeb(); })
      .onScroll((event) => {
        if (this.home || this.section !== 'main' || this.webEpoch !== epoch || !Number.isFinite(event.yOffset)) return;
        // Scrolling farther down the page does not require another view layout.
        const end = TOP_REVEAL_START + browserTopRevealDistance(this.webHeaderClearance());
        const offset = Math.max(0, Math.min(end, event.yOffset));
        if (this.webScrollY !== offset) this.webScrollY = offset;
      })
      .onPermissionRequest((event) => { event.request.deny(); })
      .onShowFileSelector((event) => {
        event.result.handleFileList([]);
        return true;
      })
      .onLoadIntercept((event) => event.data.isMainFrame() && this.blocksMainNavigation(event.data.getRequestUrl()))
      .onResourceLoad((event) => { if (this.webEpoch === epoch) this.recordResource(event.url); })
      .onPageBegin((event) => { if (this.webEpoch === epoch) this.pageBegan(event.url); })
      .onPageEnd((event) => { if (this.webEpoch === epoch) this.pageEnded(event.url); })
      .onRefreshAccessedHistory(() => this.updateBackAvailability())
      .onTitleReceive((event) => { if (this.webEpoch === epoch) this.pageTitle = event.title.trim().slice(0, 160); })
      .onErrorReceive((event) => {
        if (this.webEpoch === epoch && event.request.isMainFrame()) this.markFailed('网页加载失败，请检查地址或网络后重试');
      })
      .onHttpErrorReceive((event) => {
        if (this.webEpoch === epoch && event.request.isMainFrame()) this.markFailed(`网页服务器返回 HTTP ${event.response.getResponseCode()}`);
      })
      .width('100%').height('100%')
      .backgroundColor(this.colors().background)
      .expandSafeArea(this.expandWebBottomDrawing ? [SafeAreaType.SYSTEM] : [],
        this.expandWebBottomDrawing ? [SafeAreaEdge.BOTTOM] : [])
      .visibility(!this.home && this.section === 'main' ? Visibility.Visible : Visibility.None)
  }

  @Builder
  private entries(bookmarks: boolean) {
    Scroll() {
      Column({ space: 6 }) {
        if ((bookmarks ? this.data.bookmarks : this.data.history).length === 0) {
          Text(bookmarks ? '暂无书签' : '暂无浏览记录').fontColor(this.colors().secondary).padding(10)
        } else if (!bookmarks) {
          Button('清除历史记录', { buttonStyle: ButtonStyleMode.TEXTUAL }).fontColor(this.colors().accent)
            .constraintSize({ minHeight: 44 })
            .onClick(() => {
              const data = this.copyData();
              data.history = [];
              data.recent = [];
              this.saveData(data);
            })
        }
        ForEach(bookmarks ? this.data.bookmarks : this.data.history, (entry: BrowserEntry) => {
          Row({ space: 6 }) {
            Button({ type: ButtonType.Normal, buttonStyle: ButtonStyleMode.TEXTUAL }) {
              Column({ space: 3 }) {
                Text(entry.title).maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
                  .width('100%').fontSize(15).fontColor(this.colors().text)
                Text(entry.url).maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
                  .width('100%').fontSize(11).fontColor(this.colors().secondary)
              }.width('100%')
            }.layoutWeight(1).height(54).onClick(() => { this.openAddress(entry.url); })
            if (bookmarks) {
              Button('移除', { buttonStyle: ButtonStyleMode.TEXTUAL }).height(44)
                .fontColor(this.colors().text).onClick(() => { this.removeBookmark(entry.url); })
            }
          }.width('100%').borderRadius(APP_CARD_RADIUS).backgroundColor(this.colors().panel)
        }, (entry: BrowserEntry): string => `${entry.url}:${entry.time}`)
      }.width('100%').padding({ bottom: 12 + this.bottomPadding })
    }.width('100%').layoutWeight(1).align(Alignment.Top).attributeModifier(new AppScrollBar<ScrollAttribute>(this.dark))
      .padding({ right: APP_SCROLL_BAR_GUTTER })
  }

  @Builder
  private resourcePanel() {
    Scroll() {
      Column({ space: 6 }) {
        if (this.home || this.resources.length === 0) {
          Text(this.home ? '打开网页后可查看本页请求过的图片和音视频' : '此页暂未发现可识别的图片或音视频')
            .width('100%').padding(10).fontSize(14).fontColor(this.colors().secondary)
        } else {
          ForEach(this.resources, (resource: BrowserResource) => {
            Row({ space: 10 }) {
              Text(resource.kind).fontSize(12).fontColor(this.colors().accent)
              Column({ space: 2 }) {
                Text(resource.title).width('100%').fontSize(14).fontColor(this.colors().text)
                  .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
                Text(resource.host).width('100%').fontSize(11).fontColor(this.colors().secondary)
                  .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
              }.layoutWeight(1)
            }.width('100%').padding(10).borderRadius(APP_CARD_RADIUS).backgroundColor(this.colors().panel)
          }, (resource: BrowserResource): string => `${resource.host}/${resource.title}`)
        }
      }.width('100%').padding({ bottom: 12 + this.bottomPadding })
    }.width('100%').layoutWeight(1).align(Alignment.Top)
      .attributeModifier(new AppScrollBar<ScrollAttribute>(this.dark)).padding({ right: APP_SCROLL_BAR_GUTTER })
  }

  private sectionTitle(section: string): string {
    if (section === 'bookmarks') return '书签';
    if (section === 'history') return '历史记录';
    if (section === 'downloads') return '下载管理';
    return '页面资源';
  }

  @Builder
  private sectionPanel(section: string) {
    Column({ space: 8 }) {
      Row({ space: 10 }) {
        Button('返回').height(44).fontColor(this.colors().text).attributeModifier(this.buttonGlass())
          .onClick(() => { this.closeSection(); this.error = ''; })
        Text(this.sectionTitle(section)).fontWeight(FontWeight.Bold).fontSize(20).fontColor(this.colors().title ?? this.colors().text)
      }.width('100%')
      if (section === 'bookmarks') {
        this.entries(true)
      } else if (section === 'history') {
        this.entries(false)
      } else if (section === 'downloads') {
        BrowserDownloadsPanel({ colors: this.colors(), navigationGlassLevel: this.glassLevel, reduceMotion: this.reduceMotion })
      } else {
        this.resourcePanel()
      }
    }.width('100%').layoutWeight(1).padding({ left: 16, right: 16 })
  }

  @Builder
  private sectionError() {
    if (this.error) {
      Text(this.error).fontSize(13).fontColor(this.colors().secondary)
        .width('100%').padding({ left: 16, right: 16, top: 4, bottom: 4 })
    }
  }

  private webHeaderClearance(): number {
    return Math.max(this.webTopInset, this.topPadding) + ADDRESS_HEIGHT;
  }

  private homeContentTop(): number {
    const top = Math.max(this.webTopInset, this.topPadding);
    const height = this.viewportHeight || this.windowHeight;
    const usableHeight = height - top - this.bottomPadding;
    const groupHeight = HOME_ICON_SIZE + HOME_ICON_GAP + ADDRESS_HEIGHT;
    return top + Math.max(8, Math.round(usableHeight * 0.44 - groupHeight / 2));
  }

  private addressY(): number {
    if (this.home && !this.keyboardVisible) return this.homeContentTop() + HOME_ICON_SIZE + HOME_ICON_GAP;
    return Math.max(this.webTopInset, this.topPadding) + 4;
  }

  @Builder
  private sharedAddress() {
    Row() {
      Column({ space: 6 }) {
        this.addressBar()
        this.suggestionList()
      }.width('100%').constraintSize({ maxWidth: 560 }).padding({ left: 14, right: 14 })
    }.width('100%').justifyContent(FlexAlign.Center).position({ x: 0, y: this.addressY() })
      .animation(appLayoutAnimation(this.reduceMotion, APP_PAGE_ENTER_MS))
      .hitTestBehavior(HitTestMode.Default).zIndex(2)
  }

  @Builder
  private tabPicker() {
    Stack({ alignContent: Alignment.Bottom }) {
      Column().width('100%').height('100%').backgroundColor('#55000000')
        .hitTestBehavior(HitTestMode.Block).onClick(() => this.closeTools()).accessibilityLevel('no')
        .transition(appNoticeTransition(this.reduceMotion))
      Column({ space: 12 }) {
        Row({ space: 8 }) {
          Text(`网页 · ${this.tabs.length}`).layoutWeight(1).fontSize(18).fontWeight(FontWeight.Medium)
            .fontColor(this.colors().text)
          Button('新建网页').attributeModifier(this.buttonGlass(true)).fontColor(colorOn(this.colors().accent))
            .onClick(() => this.newTab())
          Button('关闭').attributeModifier(this.buttonGlass()).fontColor(this.colors().text).onClick(() => this.closeTools())
        }.width('100%')
        Grid() {
          ForEach(this.tabs, (tab: BrowserTab) => {
            GridItem() {
              Column({ space: 6 }) {
                Row() {
                  Text(tab.id === this.tabId ? '当前网页' : '网页').fontSize(12).fontColor(this.colors().secondary)
                  Blank()
                  Button({ type: ButtonType.Normal, buttonStyle: ButtonStyleMode.TEXTUAL }) {
                    AppSymbol({ icon: $r('sys.symbol.xmark'), glyphSize: 16, color: this.colors().icon ?? this.colors().text })
                  }.width(42).height(42).padding(0).accessibilityText(`关闭${tab.title || '网页'}`)
                    .onClick(() => this.closeTab(tab.id))
                }.width('100%')
                Column({ space: 4 }) {
                  Text(tab.title || (tab.address ? '正在加载' : '主页')).fontSize(15).fontColor(this.colors().text)
                    .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis }).width('100%')
                  Text(tab.address).fontSize(11).fontColor(this.colors().secondary)
                    .maxLines(2).textOverflow({ overflow: TextOverflow.Ellipsis }).width('100%')
                }.width('100%').layoutWeight(1).accessibilityRole(AccessibilityRoleType.BUTTON)
                  .onClick(() => this.selectTab(tab.id))
              }.width('100%').height(115).padding(8).borderRadius(APP_CARD_RADIUS).backgroundColor(this.colors().panel)
                .border({ width: tab.id === this.tabId ? 1 : 0, color: this.colors().accent })
            }
          }, (tab: BrowserTab): string => `${tab.id}:${tab.title}:${tab.address}:${tab.id === this.tabId}`)
        }.columnsTemplate('1fr 1fr').columnsGap(10).rowsGap(10).width('100%').layoutWeight(1)
          .attributeModifier(new AppScrollBar<GridAttribute>(this.dark)).padding({ right: APP_SCROLL_BAR_GUTTER })
      }.width('100%').height('62%').constraintSize({ maxWidth: 580 }).padding(12)
        .attributeModifier(new ReaderToolbarGlass<ColumnAttribute>(this.dark, this.colors().icon ? this.colors().panel : ''))
        .margin({ left: 12, right: 12, bottom: this.toolsBottom })
        .transition(appOverlayTransition(this.motionDamping, this.reduceMotion, true))
    }.width('100%').height('100%').zIndex(4)
  }

  build() {
    Stack({ alignContent: Alignment.Bottom }) {
      if (this.initialUrl && this.controller !== null) {
        Column() {
          ForEach([this.webEpoch], (epoch: number) => { this.webPage(epoch) }, (epoch: number): string => `${epoch}`)
        }.width('100%').height('100%')
          .padding({ top: browserTopClearance(this.webHeaderClearance(), this.webScrollY) })
          .hitTestBehavior(HitTestMode.Transparent)
      }
      if (this.initialUrl && this.section === 'main' && !this.home && !this.reduceMotion) {
        Blank().width('100%').height('100%').color(this.colors().background)
          .opacity(this.navigationVeilOpacity).hitTestBehavior(HitTestMode.None).accessibilityLevel('no')
      }
      if (this.section !== 'main') {
        ForEach([this.section], (section: string) => {
          Column() {
            this.sectionPanel(section)
            this.sectionError()
          }.width('100%').height('100%').padding({ top: this.topPadding })
            .transition(this.sectionTransition())
        }, (section: string): string => section)
      } else if (this.home) {
        Column() {
          this.homeView()
          this.sectionError()
        }.width('100%').height('100%')
      } else if (this.toolsPanel.length === 0 && (this.error || this.loading)) {
        Row({ space: 8 }) {
          if (this.error) Text(this.error).fontSize(13).fontColor(this.colors().text)
          if (this.loading) LoadingProgress().width(18).height(18).color(this.colors().accent)
            .accessibilityDescription('网页加载中')
        }.padding(10).borderRadius(APP_CARD_RADIUS).backgroundColor(this.colors().panel)
          .margin({ left: 12, right: 12, bottom: this.toolsBottom }).hitTestBehavior(HitTestMode.None)
          .transition(appNoticeTransition(this.reduceMotion))
      }
      if (this.section === 'main') this.sharedAddress()
      if (this.active && this.section === 'main' && this.toolsPanel === 'tabs') this.tabPicker()
      else if (this.active && this.section === 'main' && this.toolsPanel.length > 0) this.toolsPopup()
    }.width('100%').height('100%')
      .onSizeChange((_previous: SizeOptions, current: SizeOptions) => {
        const height = Number(current.height);
        if (height > 0 && height !== this.viewportHeight) this.viewportHeight = height;
      })
  }
}
