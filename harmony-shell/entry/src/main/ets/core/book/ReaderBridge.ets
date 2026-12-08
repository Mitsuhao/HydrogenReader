import { webview } from '@kit.ArkWeb';
import { common } from '@kit.AbilityKit';
import { Book, BookChapter } from './Book';
import { BookShelfStore, isSameBook } from './BookShelfStore';
import { findSavedChapterIndex } from './BookSourceSwitch';
import { ChapterCacheKind, ChapterCacheService } from './ChapterCacheService';
import { chapterPrefetchTargets } from './ChapterPrefetch';
import { LocalBookService } from './LocalBookService';
import { LocalEpubService } from './LocalEpubService';
import { ReaderConfig, ReaderConfigStore } from './ReaderConfigStore';
import { splitReaderParagraphs } from './ReaderText';
import { BookSource, SearchBook } from '../source/BookSource';
import { BookSourceSearchService } from '../source/BookSourceSearchService';
import { BookSourceInfoService } from '../source/BookSourceInfoService';
import { BookSourceTocService } from '../source/BookSourceTocService';
import { BookSourceContentService, ChapterContent } from '../source/BookSourceContentService';
import { RuleEvaluator } from '../source/RuleEvaluator';
import { ChapterWebRenderer } from '../source/ChapterWebRenderer';
import { ChapterBlock, declaredChapterMedia } from '../source/ChapterMedia';
import { BookSourceStore } from '../source/BookSourceStore';
import { audioBookmarkKey } from '../media/AudioParts';
import { AudioPresentation, NativeAudioService } from '../media/NativeAudioService';
import { VisualChapter, VisualStream } from '../media/VisualChapter';

import { prepareVisualChapter, resolveChapterStream } from '../media/ChapterMediaAccess';

interface ReaderRequest {
  id: string;
  method: string;
  keyword?: string;
  index?: number;
  format?: string;
  sourceIndex?: number;
  section?: string;
  config?: ReaderConfig;
  position?: number;
  chapterToken?: number;
  selectBlock?: boolean;
}

interface ReaderResultItem {
  index: number;
  title: string;
  author: string;
  mediaKind?: string;
}

interface ReaderCatalog {
  title: string;
  chapters: string[];
  cachedIndexes?: number[];
  manualCachedIndexes?: number[];
  canDownload?: boolean;
  inShelf?: boolean;
  resumeIndex?: number;
  mediaKind?: string;
}

interface ReaderChapter {
  title: string;
  paragraphs: string[];
  position?: number;
  mediaKind?: string;
  chapterToken?: number;
  blocks?: ReaderChapterBlock[];
  cacheKind?: ChapterCacheKind;
}

interface ReaderChapterBlock {
  kind: string;
  text?: string;
}

interface ReaderDownload {
  reused: boolean;
}

/** React 可以选择原生已取得的结果与章节，URL 和书源规则留在 ArkTS。 */
export class ReaderBridge {
  private readonly search: BookSourceSearchService;
  private readonly info: BookSourceInfoService;
  private readonly toc: BookSourceTocService;
  private readonly content: BookSourceContentService;
  private shelf: BookShelfStore | null = null;
  private cache: ChapterCacheService | null = null;
  private txt: LocalBookService | null = null;
  private epub: LocalEpubService | null = null;
  private sourceStore: BookSourceStore | null = null;
  private configStore: ReaderConfigStore | null = null;
  private shelfBooks: Book[] = [];
  private readingLocal: boolean = false;
  private source: BookSource | null = null;
  private searchSources: BookSource[] = [];
  private resultSource: BookSource | null = null;
  private currentSource: BookSource | null = null;
  private nativePageHandler: ((section: string) => Promise<void>) | null = null;
  private visualHandler: ((chapter: VisualChapter) => void) | null = null;
  private results: SearchBook[] = [];
  private book: Book | null = null;
  private chapters: BookChapter[] = [];
  private readableChapters: BookChapter[] = [];
  private activeChapterIndex: number = -1;
  private presentedContent: ChapterContent | null = null;
  private presentedIndex: number = -1;
  private chapterToken: number = 0;
  private active: boolean = false;
  private busy: boolean = false;
  private pageGeneration: number = 0;
  private prefetchGeneration: number = 0;
  private readonly controller: webview.WebviewController;
  private readonly evaluator: RuleEvaluator;

  constructor(controller: webview.WebviewController, evaluator: RuleEvaluator) {
    this.controller = controller;
    this.evaluator = evaluator;
    this.search = new BookSourceSearchService(evaluator);
    this.info = new BookSourceInfoService(evaluator);
    this.toc = new BookSourceTocService(evaluator);
    this.content = new BookSourceContentService(evaluator);
  }

  setChapterWeb(renderer: ChapterWebRenderer): void {
    this.content.setChapterWeb(renderer);
    this.search.setPageWeb(renderer);
    this.info.setPageWeb(renderer);
    this.toc.setPageWeb(renderer);
  }

  setSource(source: BookSource): void {
    this.source = source;
  }

  /** 与 ArkUI 共用应用沙盒和书架 Preferences。 */
  configureLocal(context: common.UIAbilityContext): void {
    this.shelf = new BookShelfStore(context);
    this.cache = new ChapterCacheService(context);
    this.txt = new LocalBookService(context);
    this.epub = new LocalEpubService(context);
    this.sourceStore = new BookSourceStore(context);
    this.configStore = new ReaderConfigStore(context);
  }

  setNativePageHandler(handler: (section: string) => Promise<void>): void {
    this.nativePageHandler = handler;
  }

  setVisualHandler(handler: (chapter: VisualChapter) => void): void {
    this.visualHandler = handler;
  }

  setPageActive(active: boolean): void {
    this.active = active;
    if (!active) {
      this.pageGeneration++;
      this.prefetchGeneration++;
    }
  }

  /** JSProxy 同步接收请求。异步结果在原请求页面通过独立回调投递。 */
  dispatch(json: string): boolean {
    if (!this.active || typeof json !== 'string' || json.length > 2048) return false;
    try {
      const request: ReaderRequest = JSON.parse(json) as ReaderRequest;
      if (!request || typeof request.id !== 'string' || !/^[a-zA-Z0-9_-]{1,80}$/.test(request.id)) return false;
      const generation: number = this.pageGeneration;
      this.respond(request, generation);
      return true;
    } catch (_) {
      return false;
    }
  }

  private async respond(request: ReaderRequest, generation: number): Promise<void> {
    let reply: string;
    try {
      const value = await this.execute(request);
      reply = JSON.stringify({ ok: true, value: value });
    } catch (error) {
      const message: string = error instanceof Error ? error.message : '原生阅读请求失败';
      reply = JSON.stringify({ ok: false, error: message });
    }
    if (!this.active || generation !== this.pageGeneration) return;
    try {
      // 回调参数通过 JSON 字符串传递，远端书名和正文不进入可执行代码。
      await this.controller.runJavaScript('window.LegadoReaderReceive?.(' +
        JSON.stringify(request.id) + ',' + JSON.stringify(reply) + ')');
    } catch (_) {
      // 页面切换或卸载后由前端超时回收等待项。
    }
  }

  private async execute(request: ReaderRequest):
    Promise<ReaderResultItem[] | ReaderCatalog | ReaderChapter | ReaderDownload | ReaderConfig | null> {
    if (this.busy) throw new Error('阅读请求处理中，请稍后重试');
    this.busy = true;
    try {
      if (request.method === 'listSources') {
        const sources: BookSource[] = await this.getSearchSources();
        this.searchSources = sources;
        return sources.map((source: BookSource, index: number): ReaderResultItem =>
          ({ index: index, title: source.bookSourceName, author: '' }));
      }
      if (request.method === 'loadLayout' || request.method === 'saveLayout') {
        if (this.configStore === null) throw new Error('阅读设置尚未就绪');
        if (request.method === 'saveLayout') {
          if (request.config === undefined) throw new Error('缺少阅读排版设置');
          await this.configStore.saveConfig(request.config);
        }
        return await this.configStore.loadConfig();
      }
      if (request.method === 'openNative') {
        const section: string = request.section ?? '';
        if (this.nativePageHandler === null || !['sources', 'explore', 'settings'].includes(section)) {
          throw new Error('原生页面入口无效');
        }
        await this.nativePageHandler(section);
        return null;
      }
      if (request.method === 'listShelf' || request.method === 'importLocal') {
        return await this.loadShelf(request);
      }
      if (request.method === 'addShelf') {
        const book: Book | null = this.book;
        if (book === null || this.shelf === null) throw new Error('请先打开书籍目录');
        const books: Book[] = await this.shelf.loadBooks();
        if (!books.some((entry: Book) => isSameBook(entry, book))) {
          books.unshift(book);
          await this.shelf.saveBooks(books);
        }
        return null;
      }
      if (request.method === 'openVisual') {
        await this.openVisual(request);
        return null;
      }
      if (request.method === 'playAudio' || request.method === 'readAloud') {
        await this.playChapterAudio(request);
        return null;
      }
      if (request.method === 'savePosition') {
        await this.savePosition(request);
        return null;
      }
      if (request.method === 'refreshChapterCache') {
        const book = this.book;
        if (book === null) throw new Error('目录已失效，请重新打开');
        const catalog: ReaderCatalog = { title: book.name, chapters: [] };
        this.syncCatalogCache(book, this.readableChapters, catalog);
        return catalog;
      }
      if (request.method === 'openShelf' || request.method === 'chapter' || request.method === 'downloadChapter') {
        const index: number = request.index ?? -1;
        if (!Number.isInteger(index) || index < 0) throw new Error('选择项无效');
        if (request.method === 'openShelf') return await this.openShelfBook(index);
        const book: Book | null = this.book;
        if (book === null || index >= this.readableChapters.length) throw new Error('章节已失效，请重新打开目录');
        const chapter: BookChapter = this.readableChapters[index];
        if (request.method === 'downloadChapter') return await this.downloadChapter(book, chapter);
        return await this.readChapter(book, chapter, index);
      }
      if (request.method === 'search') {
        const source: BookSource | null = request.sourceIndex === undefined ? this.source :
          this.searchSources[request.sourceIndex] ?? null;
        if (source === null || !this.evaluator.isReady()) throw new Error('书源规则尚未就绪，请重试');
        const keyword: string = typeof request.keyword === 'string' ? request.keyword.trim() : '';
        if (keyword.length === 0 || keyword.length > 120) throw new Error('请输入 1 到 120 字的关键词');
        this.prefetchGeneration++;
        this.results = await this.search.search(source, keyword);
        this.resultSource = source;
        this.book = null;
        this.readingLocal = false;
        this.chapters = [];
        this.readableChapters = [];
        this.activeChapterIndex = -1;
        this.presentedContent = null;
        return this.results.map((book: SearchBook, index: number): ReaderResultItem =>
          ({ index: index, title: book.name, author: book.author }));
      }
      const index: number = request.index ?? -1;
      if (!Number.isInteger(index) || index < 0) throw new Error('选择项无效');
      if (request.method === 'open') {
        const source: BookSource | null = this.resultSource;
        if (source === null || !this.evaluator.isReady()) throw new Error('书源规则尚未就绪，请重试');
        if (index >= this.results.length) throw new Error('书籍已失效，请重新搜索');
        const book: Book = await this.info.getBookInfo(source, this.results[index]);
        const chapters: BookChapter[] = await this.toc.getChapterList(source, book, undefined, true);
        // 在线搜索重新打开时继续使用该书已有的下载目录。
        const saved: Book | undefined = (await this.shelf?.loadBooks())?.find((entry: Book) => isSameBook(entry, book));
        book.cacheDir = saved?.cacheDir;
        return this.openCatalog(book, chapters, source, saved);
      }
      throw new Error('不支持的阅读操作');
    } finally {
      this.busy = false;
    }
  }

  /** 只向网页返回显示名和序号；导入规则、地址和登录数据都留在原生。 */
  private async getSearchSources(): Promise<BookSource[]> {
    const imported: BookSource[] = await this.sourceStore?.loadSources() ?? [];
    const available: BookSource[] = imported.filter((source: BookSource) =>
      source.enabled && !!source.searchUrl && !!source.ruleSearch && source.bookSourceUrl !== this.source?.bookSourceUrl);
    if (this.source !== null) available.unshift(this.source);
    return available;
  }

  /** 网页只提交格式和列表序号，文件 URI 与沙盒路径始终由原生服务持有。 */
  private async loadShelf(request: ReaderRequest): Promise<ReaderResultItem[] | null> {
    const shelf: BookShelfStore | null = this.shelf;
    const txt: LocalBookService | null = this.txt;
    const epub: LocalEpubService | null = this.epub;
    if (shelf === null || txt === null || epub === null) throw new Error('本地书架尚未就绪，请重试');
    let books: Book[] = await shelf.loadBooks();
    if (request.method === 'importLocal') {
      if (request.format !== 'txt' && request.format !== 'epub') throw new Error('仅支持导入 TXT 和 EPUB');
      const imported: Book | null = request.format === 'txt' ? await txt.selectAndImportTxt() :
        await epub.selectAndImportEpub();
      if (imported === null) return null;
      // 文件选择期间可能有新的书架记录，保存时从原生存储重新读取。
      books = await shelf.loadBooks();
      books.unshift(imported);
      await shelf.saveBooks(books);
    }
    this.shelfBooks = books;
    return this.shelfBooks.map((book: Book, index: number): ReaderResultItem => {
      // 本地书籍的 type 编码与书源类型重合，必须先按来源识别。
      const local: boolean = LocalBookService.isLocalBook(book) || LocalEpubService.isEpubBook(book);
      const mediaKind: string | undefined = local ? undefined : declaredChapterMedia(book.type) || undefined;
      return { index: index, title: book.name, author: book.author, mediaKind: mediaKind };
    });
  }

  private async openShelfBook(index: number): Promise<ReaderCatalog> {
    if (index >= this.shelfBooks.length) throw new Error('书籍已失效，请刷新书架');
    const book: Book = this.shelfBooks[index];
    if (this.epub !== null && LocalEpubService.isEpubBook(book)) {
      return this.openCatalog(book, await this.epub.getChapterList(book), null, book);
    }
    if (this.txt !== null && LocalBookService.isLocalBook(book)) {
      return this.openCatalog(book, await this.txt.getChapterList(book), null, book);
    }
    const source: BookSource | null = await this.findBookSource(book);
    let chapters: BookChapter[] = [];
    try {
      chapters = this.cache?.loadToc(book) ?? [];
    } catch (error) {
      // 保留离线错误诊断。联网时允许重新解析目录，正文仍校验章节标识。
      if (source === null || !this.evaluator.isReady()) {
        throw new Error(error instanceof Error ? error.message : String(error));
      }
    }
    if (chapters.length === 0) {
      if (source === null || !this.evaluator.isReady()) throw new Error('未找到离线目录，请启用该书源并联网重试');
      chapters = await this.toc.getChapterList(source, book);
      if (book.cacheDir) {
        try {
          this.cache?.saveToc(book, chapters);
        } catch (_) {
          // 缓存写入失败不影响打开在线目录。
        }
      }
    }
    return this.openCatalog(book, chapters, source, book);
  }

  private async findBookSource(book: Book): Promise<BookSource | null> {
    if (this.source?.bookSourceUrl === book.origin) return this.source;
    try {
      const sources: BookSource[] = await this.getSearchSources();
      return sources.find((source: BookSource) => source.bookSourceUrl === book.origin) ?? null;
    } catch (_) {
      // 书源存储异常时，已下载书籍仍可通过沙盒目录打开。
      return null;
    }
  }

  /** 只对当前启用的在线书源发请求，离线命中无需启动规则 WebView。 */
  private fetchChapter(book: Book, chapter: BookChapter): Promise<ChapterContent> {
    const source: BookSource | null = this.currentSource;
    if (source === null || source.bookSourceUrl !== book.origin || !this.evaluator.isReady()) {
      throw new Error('本章需要可用的在线书源，请联网后重试');
    }
    return this.content.getChapterContent(source, book, chapter, this.chapters, undefined, true);
  }

  private async readChapter(book: Book, chapter: BookChapter, index: number): Promise<ReaderChapter> {
    const generation = ++this.prefetchGeneration;
    let content: ChapterContent;
    let cacheKind: ChapterCacheKind | null = null;
    if (this.readingLocal && this.epub !== null && this.txt !== null) {
      content = LocalEpubService.isEpubBook(book) ?
        await this.epub.getChapterContent(book, chapter) : await this.txt.getChapterContent(book, chapter);
    } else {
      const cache = this.cache;
      const cacheable = !declaredChapterMedia(book.type);
      const cached = cacheable ? cache?.tryLoadChapter(book, chapter) ?? null : null;
      content = cached ?? await this.fetchChapter(book, chapter);
      if (cacheable && cache !== null && content.media === undefined) {
        try {
          if (cached === null) {
            cache.prepareCache(book);
            cache.saveToc(book, this.chapters);
            cache.saveChapter(book, chapter, content, 'automatic');
          } else if (cache.tryLoadToc(book).length === 0) {
            cache.saveToc(book, this.chapters);
          }
          cacheKind = cache.getChapterCacheKind(book, chapter);
          book.cachedChapterCount = cache.countChapters(book);
        } catch (_) {
          // 与本地磁盘状态无关，在线正文照常显示。
        }
      }
    }
    if (content.media !== undefined) {
      if (content.media.blocks.some((block: ChapterBlock) =>
        ['audio', 'image', 'video', 'media'].includes(block.kind))) {
        await this.saveChapterProgress(book, chapter, content.title);
      }
      this.presentedContent = content;
      this.presentedIndex = index;
      this.chapterToken++;
      this.activeChapterIndex = -1;
      // 仅回传展示所需字段。原始媒体地址和规则请求选项不进入前端。
      return { title: content.title, paragraphs: [], chapterToken: this.chapterToken, mediaKind: content.media.kind,
        blocks: content.media.blocks.map((block: ChapterBlock): ReaderChapterBlock =>
          ({ kind: block.kind, text: block.text })) };
    }
    const position: number | undefined = await this.saveChapterProgress(book, chapter, content.title);
    this.activeChapterIndex = index;
    this.presentedContent = content;
    this.presentedIndex = index;
    this.chapterToken++;
    if (cacheKind !== null) this.prefetchNearby(book, chapter.index, generation);
    return { title: content.title, paragraphs: splitReaderParagraphs(content.text), position: position,
      chapterToken: this.chapterToken, cacheKind: cacheKind ?? undefined };
  }

  private async prefetchNearby(book: Book, chapterIndex: number, generation: number): Promise<void> {
    const source = this.currentSource;
    const cache = this.cache;
    if (source === null || source.bookSourceUrl !== book.origin || cache === null || !this.evaluator.isReady()) return;
    const chapters = this.chapters;
    try {
      const config = await this.configStore?.loadConfig();
      if (config?.prefetchChapters === false) return;
      const count = config?.prefetchChapterCount ?? 2;
      for (const target of chapterPrefetchTargets(chapters, chapterIndex, count)) {
        if (!this.active || generation !== this.prefetchGeneration || this.book !== book) return;
        if (cache.getChapterCacheKind(book, target) !== null) continue;
        try {
          const content = await this.content.getChapterContent(source, book, target, chapters, undefined, true, true);
          if (!this.active || generation !== this.prefetchGeneration || this.book !== book) return;
          if (cache.getChapterCacheKind(book, target) === null) cache.saveChapter(book, target, content, 'automatic');
        } catch (_) {
          // 单章失败不能影响当前正文或其他邻章。
        }
      }
      book.cachedChapterCount = cache.countChapters(book);
    } catch (_) {
      // 设置或磁盘异常时跳过本轮预缓存。
    }
  }

  /** 只播放已解析的章节。React 不提交 URL、请求头或待朗读文字。 */
  private async playChapterAudio(request: ReaderRequest): Promise<void> {
    const book: Book | null = this.book;
    const content: ChapterContent | null = this.presentedContent;
    const chapter: BookChapter | undefined = this.readableChapters[this.presentedIndex];
    if (book === null || content === null || chapter === undefined || this.chapterToken !== request.chapterToken) {
      throw new Error('音频章节已失效，请重新打开');
    }
    const key: string = audioBookmarkKey(JSON.stringify([book.origin, book.bookUrl, chapter.index, request.method, request.index]));
    const item: AudioPresentation = { title: content.title, author: book.author || book.name, key: key };
    if (request.method === 'readAloud') {
      const text: string = content.media === undefined ? content.text :
        content.media.blocks.filter((block: ChapterBlock) => block.kind === 'text')
          .map((block: ChapterBlock) => block.text ?? '').join('\n');
      if (text.trim().length === 0) throw new Error('本章没有可朗读的正文');
      NativeAudioService.shared.startSpeech(item, text);
      return;
    }
    const audioIndex: number = request.index ?? -1;
    const block: ChapterBlock | undefined = content.media?.blocks[audioIndex];
    const source: BookSource | null = this.currentSource;
    if (!Number.isInteger(audioIndex) || audioIndex < 0 || block?.kind !== 'audio' || !block.url || source === null) {
      throw new Error('本章音频不可用，请重新打开章节');
    }
    const generation: number = this.pageGeneration;
    const stream: VisualStream = await resolveChapterStream(this.evaluator, source, block.url);
    if (!this.active || generation !== this.pageGeneration) return;
    NativeAudioService.shared.startStream(item, stream.url, stream.headers);
  }

  /** 章节令牌限制浏览器只能请求当前章节已经解析的媒体。 */
  private async openVisual(request: ReaderRequest): Promise<void> {
    const book: Book | null = this.book;
    const source: BookSource | null = this.currentSource;
    const content: ChapterContent | null = this.presentedContent;
    const chapter: BookChapter | undefined = this.readableChapters[this.presentedIndex];
    if (this.visualHandler === null || book === null || source === null || content?.media === undefined ||
      chapter === undefined || this.chapterToken !== request.chapterToken) {
      throw new Error('媒体章节已失效，请重新打开');
    }
    const blocks: ChapterBlock[] = content.media.blocks;
    const index: number = request.index ?? -1;
    const block: ChapterBlock | undefined = blocks[index];
    if (!Number.isInteger(index) || block?.url === undefined || !['image', 'video', 'media'].includes(block.kind)) {
      throw new Error('本章未提供此媒体资源');
    }
    const generation: number = this.pageGeneration;
    const visual: VisualChapter = await prepareVisualChapter(this.evaluator, source, book, chapter, content.title,
      blocks, index, request.selectBlock === true, this.presentedIndex > 0, this.presentedIndex < this.readableChapters.length - 1);
    if (!this.active || generation !== this.pageGeneration) return;
    this.visualHandler(visual);
  }

  /** 正文读取成功后才更新在架书籍的章节，保留同章的 ArkUI 位置。 */
  private async saveChapterProgress(book: Book, chapter: BookChapter, title: string): Promise<number | undefined> {
    const shelf = this.shelf;
    if (shelf === null) return undefined;
    const saved = await shelf.loadBook(book);
    if (saved === null) return undefined;
    const matchedIndex = this.readingLocal ? -1 : findSavedChapterIndex(saved, this.readableChapters);
    const sameChapter: boolean = saved.durChapterTime > 0 && (matchedIndex >= 0 ?
      this.readableChapters[matchedIndex].index === chapter.index : saved.durChapterIndex === chapter.index);
    const position = sameChapter && saved.webChapterIndex === saved.durChapterIndex ? saved.webChapterPosition : undefined;
    const directoryTitle = this.readingLocal ? undefined : chapter.title;
    const cacheChanged = !this.readingLocal && book.cacheDir !== undefined &&
      (saved.cacheDir !== book.cacheDir || saved.cachedChapterCount !== book.cachedChapterCount);
    if (cacheChanged) {
      saved.cacheDir = book.cacheDir;
      saved.cachedChapterCount = book.cachedChapterCount;
    }
    const progressChanged = !sameChapter || saved.durChapterIndex !== chapter.index || saved.durChapterTocTitle !== directoryTitle;
    if (progressChanged) {
      saved.durChapterIndex = chapter.index;
      saved.durChapterTitle = title;
      saved.durChapterTocTitle = directoryTitle;
      if (!sameChapter) {
        saved.durChapterPos = 0;
        saved.durChapterTextOffset = undefined;
        saved.durChapterPageMode = undefined;
        saved.durChapterMixedPosition = undefined;
      }
      saved.durChapterTime = Date.now();
      saved.webChapterIndex = position === undefined ? undefined : chapter.index;
      saved.webChapterPosition = position;
    }
    if (cacheChanged || progressChanged) await shelf.saveReadingProgress(saved, cacheChanged);
    book.durChapterIndex = saved.durChapterIndex;
    book.durChapterTitle = saved.durChapterTitle;
    book.durChapterTocTitle = saved.durChapterTocTitle;
    book.durChapterTime = saved.durChapterTime;
    return position;
  }

  /** 忽略旧章节的滚动回调，按千分位保存当前位置以减少 Preferences 写入。 */
  private async savePosition(request: ReaderRequest): Promise<void> {
    const book: Book | null = this.book;
    const shelf: BookShelfStore | null = this.shelf;
    const position: number | undefined = request.position;
    if (book === null || shelf === null || this.activeChapterIndex < 0 ||
      this.activeChapterIndex !== request.index || position === undefined ||
      !Number.isFinite(position) || position < 0 || position > 1) return;
    const chapter: BookChapter = this.readableChapters[this.activeChapterIndex];
    const saved = await shelf.loadBook(book);
    if (saved === null || saved.durChapterIndex !== chapter.index) return;
    const rounded: number = Math.round(position * 1000) / 1000;
    if (saved.webChapterIndex === chapter.index && saved.webChapterPosition === rounded) return;
    saved.webChapterIndex = chapter.index;
    saved.webChapterPosition = rounded;
    await shelf.saveReadingProgress(saved);
  }

  private async downloadChapter(book: Book, chapter: BookChapter): Promise<ReaderDownload> {
    const cache: ChapterCacheService | null = this.cache;
    const shelf: BookShelfStore | null = this.shelf;
    if (cache === null || shelf === null || this.readingLocal) throw new Error('该书不能下载章节');
    if (declaredChapterMedia(book.type)) throw new Error('媒体下载尚未接入');
    const books: Book[] = await shelf.loadBooks();
    const saved: Book | undefined = books.find((entry: Book) => isSameBook(entry, book));
    if (saved?.cacheDir) book.cacheDir = saved.cacheDir;
    const previous = cache.tryLoadChapter(book, chapter);
    const content: ChapterContent = previous ?? await this.fetchChapter(book, chapter);
    if (content.media !== undefined) throw new Error('含媒体的章节需要媒体下载');
    book.cacheDir = cache.prepareCache(book);
    cache.saveToc(book, this.chapters);
    const record: Book = saved ?? book;
    const needsLink: boolean = saved === undefined || record.cacheDir !== book.cacheDir;
    record.cacheDir = book.cacheDir;
    if (saved === undefined) books.unshift(record);
    // 先持久化书架到缓存目录的引用，保证写入章节后即使进程终止也能重新找到。
    if (needsLink) await shelf.saveBooks(books);
    if (previous === null || !cache.markChapterManual(book, chapter)) cache.saveChapter(book, chapter, content);
    const count: number = cache.countChapters(book);
    if (record.cachedChapterCount !== count) {
      record.cachedChapterCount = count;
      await shelf.saveBooks(books);
    }
    book.cachedChapterCount = count;
    return { reused: previous !== null };
  }

  private openCatalog(book: Book, chapters: BookChapter[], source: BookSource | null, saved?: Book): ReaderCatalog {
    const local: boolean = LocalBookService.isLocalBook(book) || LocalEpubService.isEpubBook(book);
    const readable: BookChapter[] = chapters.filter((chapter: BookChapter) => !chapter.isVolume);
    if (readable.length === 0) throw new Error('该书没有可读章节');
    const catalog: ReaderCatalog = { title: book.name,
      chapters: readable.map((chapter: BookChapter): string => chapter.title) };
    if (!local) {
      // 目录和书架共享书源声明，章节内容仍按实际规则结果识别。
      const mediaKind: string = declaredChapterMedia(book.type);
      catalog.mediaKind = mediaKind || undefined;
      const isMedia: boolean = mediaKind.length > 0;
      this.syncCatalogCache(book, readable, catalog);
      catalog.canDownload = source !== null && !isMedia;
    }
    catalog.inShelf = saved !== undefined;
    if (saved !== undefined && saved.durChapterTime > 0) {
      const matchedIndex = local ? -1 : findSavedChapterIndex(saved, readable);
      const resume: number = matchedIndex >= 0 ? matchedIndex :
        readable.findIndex((chapter: BookChapter) => chapter.index === saved.durChapterIndex);
      if (resume >= 0) catalog.resumeIndex = resume;
    }
    this.prefetchGeneration++;
    this.book = book;
    this.chapters = chapters;
    this.readableChapters = readable;
    this.activeChapterIndex = -1;
    this.presentedContent = null;
    this.readingLocal = local;
    this.currentSource = source;
    return catalog;
  }

  private syncCatalogCache(book: Book, readable: BookChapter[], catalog: ReaderCatalog): void {
    catalog.cachedIndexes = [];
    catalog.manualCachedIndexes = [];
    const cache = this.cache;
    if (cache === null || LocalBookService.isLocalBook(book) || LocalEpubService.isEpubBook(book) ||
      declaredChapterMedia(book.type)) return;
    try {
      const cached = new Set<number>(cache.getCachedChapterIndexes(book, readable));
      const manual = new Set<number>(cache.getManualCachedChapterIndexes(book, readable));
      const cachedPositions: number[] = [];
      const manualPositions: number[] = [];
      for (let index = 0; index < readable.length; index++) {
        if (cached.has(readable[index].index)) cachedPositions.push(index);
        if (manual.has(readable[index].index)) manualPositions.push(index);
      }
      catalog.cachedIndexes = cachedPositions;
      catalog.manualCachedIndexes = manualPositions;
    } catch (_) {
      // 目录始终可查看，缓存异常按无离线数据显示。
    }
  }
}
