import { Book, copyBook, normalizeMixedChapterPosition } from './Book';
import { ReaderBookmark } from './ReaderBookmark';
import { BookSource, MAX_BOOK_SOURCE_COUNT, isValidBookSource, validateBookSources } from '../source/BookSource';
import { RssArticle, RssSource, parseRssSources, rssPlainText } from '../source/RssSource';
import { SpeechSource } from '../media/SpeechSourceStore';
import { ReplaceRule, parseReplaceRules } from './ReplaceRule';
import { ReaderConfig, normalizeReaderConfig } from './ReaderConfigStore';
import { applyAndroidReaderTheme } from './ReaderThemeImportService';
import { LocalBookBackupEntry } from './LocalBackupBooks';
import { BrowserEntry } from '../browser/BrowserStore';
import { GlobalBackupSettings } from './LocalBackupSettings';

const BACKUP_FORMAT = 'legado-harmony-backup';

export interface BackupData {
  books: Book[];
  sources: BookSource[];
  subscriptions: RssSource[];
  favorites: RssArticle[];
  rules: ReplaceRule[];
  reader: ReaderConfig | null;
  bookmarks?: ReaderBookmark[];
}

export interface BackupAsset {
  name: string;
  base64: string;
}

export const MAX_BACKUP_ASSET_BYTES = 32 * 1024 * 1024;

interface BackupDocument {
  format: string;
  version: number;
  data: BackupData;
  omittedBooks: number;
  omittedBookmarks?: number;
  omittedSources?: number;
  assets?: BackupAsset[];
}

export interface BackupPreview {
  data: BackupData;
  android: boolean;
  omittedBooks: number;
  omittedBookmarks: number;
  omittedSources: number;
  omittedRules: number;
  assets: BackupAsset[];
  speech?: SpeechSource[];
  settings?: GlobalBackupSettings;
  appWallpaper?: ArrayBuffer;
  localBooks?: LocalBookBackupEntry[];
  browserBookmarks?: BrowserEntry[];
  archiveFiles?: string[];
  unsupportedFiles?: string[];
  omittedFavorites?: number;
}

export type BackupSection = 'books' | 'bookmarks' | 'sources' | 'subscriptions' | 'favorites' | 'rules' | 'speech' | 'reader' | 'localBooks' | 'settings' | 'browserBookmarks';

export interface BackupSectionRow {
  id: BackupSection;
  label: string;
  files: string[];
  count: number;
}

export function backupSections(preview: BackupPreview): BackupSectionRow[] {
  const data = preview.data;
  const rows: BackupSectionRow[] = [
    { id: 'books', label: '在线书架和阅读进度', files: ['bookshelf.json'], count: data.books.length },
    { id: 'localBooks', label: '本机书籍、网页书及书签', files: [], count: preview.localBooks?.length ?? 0 },
    { id: 'bookmarks', label: '书签', files: ['bookmark.json'], count: data.bookmarks?.length ?? 0 },
    { id: 'sources', label: '书源', files: ['bookSource.json'], count: data.sources.length },
    { id: 'subscriptions', label: '订阅源', files: ['rssSources.json'], count: data.subscriptions.length },
    { id: 'favorites', label: '订阅收藏', files: ['rssStar.json'], count: data.favorites.length },
    { id: 'rules', label: '替换规则', files: ['replaceRule.json'], count: data.rules.length },
    { id: 'speech', label: '朗读音源', files: ['httpTTS.json'], count: preview.speech?.length ?? 0 },
    { id: 'browserBookmarks', label: '浏览器书签', files: ['browser-bookmarks.json'], count: preview.browserBookmarks?.length ?? 0 },
    { id: 'settings', label: 'App 全局设置', files: ['settings.json', 'app-wallpaper.bin'], count: preview.settings ? 1 : 0 },
    { id: 'reader', label: '阅读设置', files: ['readConfig.json', 'shareReadConfig.json'], count: data.reader === null ? 0 : 1 }
  ];
  const archiveFiles = preview.archiveFiles ?? [];
  for (const row of rows) row.files = row.files.filter(name => archiveFiles.includes(name));
  return rows.filter(row => row.count > 0 || row.files.length > 0);
}

export interface AndroidBackupFiles {
  books: string;
  sources: string;
  subscriptions: string;
  rules: string;
  themes: string;
  sharedLayout: string;
  preferences: string;
  bookmarks?: string;
  favorites?: string;
}

interface AndroidRssStar {
  origin: string;
  link: string;
  title: string;
  pubDate?: string;
  description?: string;
  content?: string;
  image?: string;
}

interface AndroidBackupBookmark {
  time: number;
  bookName: string;
  bookAuthor: string;
  chapterIndex: number;
  chapterPos: number;
  chapterName: string;
  bookText: string;
  content: string;
}

interface AndroidBackupBook extends Book {
  readConfig?: AndroidBookReaderConfig;
}

interface AndroidBookReaderConfig {
  useReplaceRule?: boolean;
}

function remoteAddress(value: string, allowInline: boolean): boolean {
  return typeof value === 'string' && (/^https?:\/\/[^\s/?#]+/i.test(value) ||
    (allowInline && /^data:[a-z0-9/+.\-]*;base64,[A-Za-z0-9+/]+={0,2}(?:,\s*\{.*\})?$/is.test(value)));
}

/** The origin is an exact source identifier, independent of the request address. */
function portableOrigin(value: string): boolean {
  return typeof value === 'string' && !!value.trim() && !/[\x00-\x1F]/.test(value) &&
    !/^(?:local(?:[:/]|$)|loc_book$|file:|content:|webdav:)/i.test(value);
}

/** Backup book records must remain usable without the original device's sandbox. */
function portableBook(book: Book, android: boolean): Book | null {
  if (!book || !portableOrigin(book.origin) || !remoteAddress(book.bookUrl, true) ||
    typeof book.name !== 'string' || !book.name.trim() ||
    (android && ((book.type & (128 | 256 | 512)) !== 0))) return null;
  const copy: Book = copyBook(book);
  copy.tocUrl = remoteAddress(book.tocUrl, true) ? book.tocUrl : book.bookUrl;
  copy.originName = typeof book.originName === 'string' ? book.originName : '';
  copy.author = typeof book.author === 'string' ? book.author : '';
  copy.durChapterTitle = typeof book.durChapterTitle === 'string' ? book.durChapterTitle : undefined;
  copy.durChapterTocTitle = android ? undefined : optionalText(book.durChapterTocTitle);
  copy.durChapterIndex = nonNegative(book.durChapterIndex);
  copy.durChapterPos = android ? 0 : nonNegative(book.durChapterPos, false);
  copy.durChapterTextOffset = !android && Number.isFinite(book.durChapterTextOffset) ?
    nonNegative(book.durChapterTextOffset ?? 0) : undefined;
  copy.durChapterPageMode = !android && (book.durChapterPageMode === 0 || book.durChapterPageMode === 1) ?
    book.durChapterPageMode : undefined;
  copy.durChapterMixedPosition = android ? undefined : normalizeMixedChapterPosition(book.durChapterMixedPosition);
  copy.durChapterTime = nonNegative(book.durChapterTime);
  copy.durVolumeIndex = nonNegative(book.durVolumeIndex);
  copy.chapterInVolumeIndex = nonNegative(book.chapterInVolumeIndex);
  copy.totalChapterNum = nonNegative(book.totalChapterNum);
  copy.latestChapterTime = nonNegative(book.latestChapterTime);
  copy.lastCheckCount = nonNegative(book.lastCheckCount);
  copy.lastCheckTime = nonNegative(book.lastCheckTime);
  copy.syncTime = nonNegative(book.syncTime);
  copy.type = nonNegative(book.type);
  copy.group = nonNegative(book.group);
  copy.order = Number.isSafeInteger(book.order) ? book.order : 0;
  copy.originOrder = Number.isSafeInteger(book.originOrder) ? book.originOrder : 0;
  copy.canUpdate = book.canUpdate !== false;
  copy.useReplaceRule = android ? (book as AndroidBackupBook).readConfig?.useReplaceRule : book.useReplaceRule;
  copy.kind = optionalText(book.kind);
  copy.customTag = optionalText(book.customTag);
  copy.intro = optionalText(book.intro);
  copy.customIntro = optionalText(book.customIntro);
  copy.charset = optionalText(book.charset);
  copy.latestChapterTitle = optionalText(book.latestChapterTitle);
  copy.wordCount = optionalText(book.wordCount);
  copy.variable = optionalText(book.variable);
  if (typeof copy.useReplaceRule !== 'boolean') copy.useReplaceRule = undefined;
  if (android) {
    copy.type = (copy.type & 4) !== 0 ? 4 : (copy.type & 64) !== 0 ? 2 : (copy.type & 32) !== 0 ? 1 : 0;
    copy.group = 0;
    copy.webChapterIndex = undefined;
    copy.webChapterPosition = undefined;
  } else {
    copy.webChapterIndex = Number.isSafeInteger(book.webChapterIndex) ? nonNegative(book.webChapterIndex ?? 0) : undefined;
    copy.webChapterPosition = typeof book.webChapterPosition === 'number' && Number.isFinite(book.webChapterPosition) ?
      Math.min(1, Math.max(0, book.webChapterPosition)) : undefined;
  }
  copy.coverUrl = remoteAddress(book.coverUrl ?? '', false) ? book.coverUrl : undefined;
  copy.customCoverUrl = remoteAddress(book.customCoverUrl ?? '', false) ? book.customCoverUrl : undefined;
  copy.infoHtml = undefined;
  copy.tocHtml = undefined;
  copy.downloadUrls = undefined;
  copy.cacheDir = undefined;
  copy.cachedChapterCount = undefined;
  return copy;
}

function optionalText(value: string | undefined): string | undefined {
  return typeof value === 'string' ? value : undefined;
}

function nonNegative(value: number, integer: boolean = true): number {
  if (typeof value !== 'number' || !Number.isFinite(value) || value < 0) return 0;
  return integer ? Math.min(Number.MAX_SAFE_INTEGER, Math.floor(value)) : value;
}

function portableReader(config: ReaderConfig): ReaderConfig {
  const copy = normalizeReaderConfig(config);
  copy.fontAsset = '';
  copy.backgroundAsset = '';
  if (copy.importedTheme !== null) {
    copy.importedTheme.day.image = '';
    copy.importedTheme.night.image = '';
  }
  return copy;
}

export function backupReaderAssetNames(reader: ReaderConfig | null): string[] {
  if (reader === null) return [];
  const names = [reader.fontAsset, reader.backgroundAsset,
    reader.importedTheme?.day.image ?? '', reader.importedTheme?.night.image ?? ''];
  return Array.from(new Set(names.filter((name: string) => name.length > 0)));
}

export function remapBackupReaderAssets(reader: ReaderConfig, names: Map<string, string>): ReaderConfig {
  const copy = normalizeReaderConfig(reader);
  copy.fontAsset = names.get(copy.fontAsset) ?? '';
  copy.backgroundAsset = names.get(copy.backgroundAsset) ?? '';
  if (copy.importedTheme !== null) {
    copy.importedTheme.day.image = names.get(copy.importedTheme.day.image) ?? '';
    copy.importedTheme.night.image = names.get(copy.importedTheme.night.image) ?? '';
  }
  return copy;
}

export function backupAssetByteLength(value: string): number {
  const padding = value.endsWith('==') ? 2 : value.endsWith('=') ? 1 : 0;
  return value.length / 4 * 3 - padding;
}

function validateBackupAssets(assets: BackupAsset[], reader: ReaderConfig | null): BackupAsset[] {
  const remaining = new Set(backupReaderAssetNames(reader));
  if (!Array.isArray(assets) || assets.length !== remaining.size) throw new Error('备份阅读资源缺失或重复');
  let total = 0;
  for (const asset of assets) {
    if (!asset || !remaining.delete(asset.name) || typeof asset.base64 !== 'string' ||
      asset.base64.length % 4 !== 0) throw new Error('备份阅读资源格式无效');
    const size = backupAssetByteLength(asset.base64);
    total += size;
    const limit = asset.name.startsWith('font_') ? 24 : 12;
    if (size < 12 || size > limit * 1024 * 1024 || total > MAX_BACKUP_ASSET_BYTES ||
      !/^[A-Za-z0-9+/]+={0,2}$/.test(asset.base64)) throw new Error('备份阅读资源格式无效或过大');
  }
  return assets;
}

function portableBookmark(item: ReaderBookmark): ReaderBookmark | null {
  if (!item || typeof item.id !== 'string' || !item.id || item.id.length > 256 ||
    !portableOrigin(item.origin) || !remoteAddress(item.bookUrl, true) ||
    !(item.chapterUrl === '' || remoteAddress(item.chapterUrl, true)) ||
    typeof item.chapterTitle !== 'string' || !item.chapterTitle.trim() ||
    !Number.isSafeInteger(item.chapterIndex) || item.chapterIndex < 0 ||
    !Number.isSafeInteger(item.offset) || item.offset < 0 ||
    !Number.isSafeInteger(item.createdAt) || item.createdAt < 0 ||
    typeof item.excerpt !== 'string' || typeof item.note !== 'string') return null;
  return { id: item.id, origin: item.origin, bookUrl: item.bookUrl, chapterUrl: item.chapterUrl,
    chapterTitle: item.chapterTitle, chapterIndex: item.chapterIndex, offset: item.offset,
    excerpt: item.excerpt, note: item.note, createdAt: item.createdAt };
}

export function mergeBackupBookmarks(current: ReaderBookmark[], incoming: ReaderBookmark[]): ReaderBookmark[] {
  const items = current.slice();
  // IDs are also used as UI keys. Keep an existing record on any ID collision.
  const ids = new Set(current.map((item: ReaderBookmark) => item.id));
  for (const bookmark of incoming) {
    if (ids.has(bookmark.id)) continue;
    ids.add(bookmark.id);
    items.push(bookmark);
  }
  return items;
}

function normalizeBackup(data: BackupData, android: boolean, assets?: BackupAsset[]): BackupPreview {
  if (!data || !Array.isArray(data.books) || !Array.isArray(data.sources) ||
    !Array.isArray(data.subscriptions) || !Array.isArray(data.favorites) || !Array.isArray(data.rules) ||
    data.reader === undefined || data.books.length > 10000 || data.sources.length > MAX_BOOK_SOURCE_COUNT ||
    data.favorites.length > 10000) throw new Error('备份项目格式无效或数量过多');
  const books: Book[] = [];
  for (const book of data.books) {
    const copy = portableBook(book, android);
    if (copy !== null) books.push(copy);
  }
  for (const article of data.favorites) {
    if (!article || typeof article.id !== 'string' || !article.id || typeof article.title !== 'string' ||
      typeof article.text !== 'string' || typeof article.origin !== 'string' || typeof article.link !== 'string' ||
      typeof article.date !== 'string' || typeof article.image !== 'string') throw new Error('订阅收藏格式无效');
  }
  const bookmarks: ReaderBookmark[] = [];
  const incomingBookmarks: ReaderBookmark[] = data.bookmarks === undefined ? [] : data.bookmarks;
  if (!Array.isArray(incomingBookmarks) || incomingBookmarks.length > 10000) throw new Error('书签备份格式无效或数量过多');
  const bookmarkIds = new Set<string>();
  for (const item of incomingBookmarks) {
    const bookmark = portableBookmark(item);
    if (bookmark !== null && !bookmarkIds.has(bookmark.id)) {
      bookmarkIds.add(bookmark.id);
      bookmarks.push(bookmark);
    }
  }
  const reader = data.reader === null ? null : assets === undefined ? portableReader(data.reader) :
    normalizeReaderConfig(data.reader);
  const sources = validateBookSources(android ? data.sources.filter((source: BookSource) => isValidBookSource(source)) : data.sources);
  const rules = parseReplaceRules(JSON.stringify(data.rules), android);
  return {
    data: {
      books: books,
      sources: sources,
      subscriptions: parseRssSources(JSON.stringify(data.subscriptions)),
      favorites: data.favorites,
      rules: rules,
      reader: reader,
      bookmarks: bookmarks
    },
    android: android,
    omittedBooks: data.books.length - books.length,
    omittedBookmarks: incomingBookmarks.length - bookmarks.length,
    omittedSources: data.sources.length - sources.length,
    omittedRules: data.rules.length - rules.length,
    assets: assets === undefined ? [] : validateBackupAssets(assets, reader)
  };
}

export function serializeLocalBackup(data: BackupData, assets?: BackupAsset[]): string {
  const preview = normalizeBackup(data, false, assets);
  const document: BackupDocument = { format: BACKUP_FORMAT, version: assets === undefined ? 1 : 2,
    data: preview.data, omittedBooks: preview.omittedBooks, omittedBookmarks: preview.omittedBookmarks, assets: assets === undefined ? undefined : preview.assets };
  return JSON.stringify(document);
}

export function parseLocalBackup(json: string): BackupPreview {
  const document = JSON.parse(json.replace(/^\uFEFF/, '')) as BackupDocument;
  if (!document || document.format !== BACKUP_FORMAT || (document.version !== 1 && document.version !== 2)) {
    throw new Error('不是受支持的鸿蒙本地备份');
  }
  if (document.version === 2 && !Array.isArray(document.assets)) throw new Error('不是受支持的鸿蒙本地备份');
  const preview = normalizeBackup(document.data, false, document.version === 2 ? document.assets : undefined);
  preview.omittedBooks += nonNegative(document.omittedBooks);
  preview.omittedBookmarks += nonNegative(document.omittedBookmarks ?? 0);
  return preview;
}

function androidArray<T>(text: string): T[] {
  if (!text) return [];
  const data = JSON.parse(text.replace(/^\uFEFF/, '')) as T[];
  if (!Array.isArray(data)) throw new Error('安卓备份项目应为数组');
  return data;
}

export function parseAndroidBackup(files: AndroidBackupFiles, config: ReaderConfig): BackupPreview {
  const themes = androidArray<Record<string, Object>>(files.themes);
  const selected = Number(/<int\s+name="readStyleSelect"\s+value="(\d+)"\s*\/>/.exec(files.preferences)?.[1] ?? '0');
  const theme = themes[selected] ?? themes[0];
  let reader: ReaderConfig | null = null;
  if (theme !== undefined) {
    if (files.sharedLayout && /<boolean\s+name="shareLayout"\s+value="true"\s*\/>/.test(files.preferences)) {
      const shared = JSON.parse(files.sharedLayout) as Record<string, Object>;
      const keys = ['textFont', 'textBold', 'textSize', 'letterSpacing', 'lineSpacingExtra', 'paragraphSpacing',
        'paddingTop', 'paddingBottom', 'paddingLeft', 'paddingRight', 'showHeaderLine', 'showFooterLine',
        'tipHeaderLeft', 'tipHeaderMiddle', 'tipHeaderRight', 'tipFooterLeft', 'tipFooterMiddle', 'tipFooterRight'];
      for (const key of keys) {
        if (shared && shared[key] !== undefined) theme[key] = shared[key];
      }
    }
    reader = applyAndroidReaderTheme(JSON.stringify(theme), config);
  }
  const rawBooks = androidArray<Book>(files.books);
  const stars = androidArray<AndroidRssStar>(files.favorites ?? '');
  if (stars.length > 10000) throw new Error('订阅收藏备份数量过多');
  const favorites: RssArticle[] = [];
  const favoriteIds = new Set<string>();
  for (const star of stars) {
    if (!star || typeof star.origin !== 'string' || !star.origin.trim() ||
      typeof star.title !== 'string' || !star.title.trim() || !remoteAddress(star.link, false)) continue;
    const id = JSON.stringify([star.origin, star.link]);
    if (favoriteIds.has(id)) continue;
    favoriteIds.add(id);
    favorites.push({ id: id, origin: star.origin, link: star.link, title: rssPlainText(star.title),
      date: optionalText(star.pubDate) ?? '', text: rssPlainText(optionalText(star.content) || optionalText(star.description) || ''),
      image: remoteAddress(star.image ?? '', false) ? (star.image ?? '') : '' });
  }
  const preview = normalizeBackup({ books: rawBooks, sources: androidArray<BookSource>(files.sources),
    subscriptions: androidArray<RssSource>(files.subscriptions), favorites: favorites, rules: androidArray<ReplaceRule>(files.rules),
    reader: reader }, true);
  preview.omittedFavorites = stars.length - favorites.length;
  const incoming = androidArray<AndroidBackupBookmark>(files.bookmarks ?? '');
  if (incoming.length > 10000) throw new Error('书签备份数量过多');
  const identities = new Map<string, Book | null>();
  for (const book of rawBooks) {
    if (!book || typeof book.name !== 'string') continue;
    const key = JSON.stringify([book.name, book.author ?? '']);
    // Include omitted local books in ambiguity checks, and never link to an outside bookshelf.
    identities.set(key, identities.has(key) ? null : portableBook(book, true));
  }
  const bookmarks: ReaderBookmark[] = [];
  const seen = new Set<string>();
  for (const entry of incoming) {
    if (!entry || typeof entry.bookName !== 'string' || typeof entry.bookAuthor !== 'string' ||
      !Number.isSafeInteger(entry.time) || entry.time < 0) continue;
    const book = identities.get(JSON.stringify([entry.bookName, entry.bookAuthor]));
    if (!book) continue;
    const bookmark = portableBookmark({ id: `android-${entry.time}`, origin: book.origin, bookUrl: book.bookUrl,
      chapterUrl: '', chapterTitle: entry.chapterName, chapterIndex: entry.chapterIndex, offset: entry.chapterPos,
      excerpt: typeof entry.bookText === 'string' ? entry.bookText.trim() : '',
      note: typeof entry.content === 'string' ? entry.content : '', createdAt: entry.time });
    if (bookmark !== null && !seen.has(bookmark.id)) {
      seen.add(bookmark.id);
      bookmarks.push(bookmark);
    }
  }
  preview.data.bookmarks = bookmarks;
  preview.omittedBookmarks = incoming.length - bookmarks.length;
  return preview;
}

export function mergeBackupBooks(current: Book[], incoming: Book[], preservePosition: boolean): Book[] {
  const books = new Map<string, Book>();
  for (const book of current) books.set(JSON.stringify([book.origin, book.bookUrl]), book);
  for (const book of incoming) {
    const key = JSON.stringify([book.origin, book.bookUrl]);
    const previous = books.get(key);
    if (previous && (previous.durChapterTime ?? 0) >= book.durChapterTime) continue;
    const next = copyBook(previous ?? book);
    next.durChapterTitle = book.durChapterTitle;
    next.durChapterTocTitle = book.durChapterTocTitle;
    next.durChapterIndex = book.durChapterIndex;
    next.durVolumeIndex = book.durVolumeIndex;
    next.chapterInVolumeIndex = book.chapterInVolumeIndex;
    next.durChapterTime = book.durChapterTime;
    next.durChapterPos = preservePosition ? book.durChapterPos : 0;
    next.durChapterTextOffset = preservePosition ? book.durChapterTextOffset : undefined;
    next.durChapterPageMode = preservePosition ? book.durChapterPageMode : undefined;
    next.durChapterMixedPosition = preservePosition ? normalizeMixedChapterPosition(book.durChapterMixedPosition) : undefined;
    next.webChapterIndex = book.webChapterIndex;
    next.webChapterPosition = book.webChapterPosition;
    books.set(key, next);
  }
  return Array.from(books.values());
}
