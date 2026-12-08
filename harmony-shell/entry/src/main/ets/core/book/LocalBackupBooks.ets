import { common } from '@kit.AbilityKit';
import { util } from '@kit.ArkTS';
import { fileIo } from '@kit.CoreFileKit';
import { Book, BookChapter, copyBook } from './Book';
import { LOCAL_TXT_ORIGIN, LocalBookService } from './LocalBookService';
import { LOCAL_EPUB_ORIGIN, LocalEpubService } from './LocalEpubService';
import { ReaderBookmark } from './ReaderBookmark';
import { WEB_BOOK_ORIGIN, WebBookChapter, mergeWebBookChapters, parseWebBookUrl } from './WebBook';
import { WebBookStore } from './WebBookStore';

export const MAX_LOCAL_BOOK_BACKUP_ENTRY_BYTES: number = 24 * 1024 * 1024;
export const MAX_LOCAL_BOOK_BACKUP_COUNT: number = 384;
const MAX_BOOK_BYTES: number = 16 * 1024 * 1024;
const MAX_WEB_BYTES: number = 4200000;
const MAX_ENCODED_TOTAL: number = 48 * 1024 * 1024;

export interface LocalBookBackupEntry {
  version: number;
  kind: string;
  key: string;
  book: Book;
  base64: string;
  bookmarks: ReaderBookmark[];
}

export interface RestoredLocalBooks {
  books: Book[];
  bookmarks: ReaderBookmark[];
  rollback: () => Promise<void>;
}

function originKind(origin: string): string {
  if (origin === LOCAL_TXT_ORIGIN) return 'txt';
  if (origin === LOCAL_EPUB_ORIGIN) return 'epub';
  if (origin === WEB_BOOK_ORIGIN) return 'web';
  return '';
}

function validKey(kind: string, key: string): boolean {
  if (typeof key !== 'string') return false;
  if (kind === 'txt') return /^\d{1,16}_\d{1,10}\.txt$/.test(key);
  if (kind === 'epub') return /^epub_\d{1,16}_\d{1,10}$/.test(key);
  return kind === 'web' && key.length <= 3500 && !!key && parseWebBookUrl(key) === key;
}

function safeNumber(value: number, integral: boolean = true): number {
  if (typeof value !== 'number' || !Number.isFinite(value) || value < 0) return 0;
  return integral ? Math.min(Number.MAX_SAFE_INTEGER, Math.floor(value)) : value;
}

function text(value: string | undefined, limit: number): string {
  return typeof value === 'string' ? value.slice(0, limit) : '';
}

function bookRecord(raw: Book, kind: string, key: string): Book {
  if (!raw || originKind(raw.origin) !== kind || !validKey(kind, key) ||
    typeof raw.name !== 'string' || !raw.name.trim()) throw new Error('本地书籍备份条目格式无效');
  return {
    origin: raw.origin, originName: kind === 'web' ? '网页转书' : '本地书籍', bookUrl: key, tocUrl: key,
    name: text(raw.name, 160), author: text(raw.author, 160),
    kind: text(raw.kind, 256), customTag: text(raw.customTag, 256), intro: text(raw.intro, 8192),
    customIntro: text(raw.customIntro, 8192), charset: text(raw.charset, 48),
    type: safeNumber(raw.type), group: safeNumber(raw.group), latestChapterTitle: text(raw.latestChapterTitle, 256),
    latestChapterTime: safeNumber(raw.latestChapterTime), lastCheckTime: 0, lastCheckCount: 0,
    totalChapterNum: safeNumber(raw.totalChapterNum), durChapterTitle: text(raw.durChapterTitle, 256),
    durChapterTocTitle: text(raw.durChapterTocTitle, 256), durChapterIndex: safeNumber(raw.durChapterIndex),
    durVolumeIndex: safeNumber(raw.durVolumeIndex), chapterInVolumeIndex: safeNumber(raw.chapterInVolumeIndex),
    durChapterPos: safeNumber(raw.durChapterPos, false), durChapterTime: safeNumber(raw.durChapterTime),
    durChapterTextOffset: Number.isFinite(raw.durChapterTextOffset) ? safeNumber(raw.durChapterTextOffset ?? 0) : undefined,
    durChapterPageMode: raw.durChapterPageMode === 0 || raw.durChapterPageMode === 1 ? raw.durChapterPageMode : undefined,
    canUpdate: false, order: Number.isSafeInteger(raw.order) ? raw.order : 0, originOrder: 0, syncTime: safeNumber(raw.syncTime),
    epubChapterResource: kind === 'epub' ? text(raw.epubChapterResource, 2048) : undefined,
    epubLocation: kind === 'epub' ? text(raw.epubLocation, 2048) : undefined,
    useReplaceRule: typeof raw.useReplaceRule === 'boolean' ? raw.useReplaceRule : undefined
  };
}

function portableBookmark(item: ReaderBookmark, book: Book, sourceKey: string): ReaderBookmark {
  if (!item || item.origin !== book.origin || item.bookUrl !== sourceKey ||
    typeof item.id !== 'string' || !item.id || item.id.length > 512 ||
    typeof item.chapterTitle !== 'string' || !Number.isSafeInteger(item.chapterIndex) ||
    item.chapterIndex < 0) throw new Error('本地书籍备份书签无效');
  return {
    id: item.id, origin: book.origin, bookUrl: book.bookUrl, chapterUrl: '',
    chapterTitle: text(item.chapterTitle, 256), chapterIndex: item.chapterIndex,
    offset: safeNumber(item.offset), excerpt: text(item.excerpt, 1024),
    note: text(item.note, 8192), createdAt: safeNumber(item.createdAt)
  };
}

function decodedSize(value: string, limit: number): number {
  if (typeof value !== 'string' || value.length < 4 || value.length % 4 !== 0 || value.length > Math.ceil(limit / 3) * 4) {
    throw new Error('本地书籍备份数据大小无效');
  }
  const padding = value.endsWith('==') ? 2 : value.endsWith('=') ? 1 : 0;
  const bytes = value.length / 4 * 3 - padding;
  if (bytes > limit || /[^A-Za-z0-9+/]/.test(value.slice(0, value.length - padding))) {
    throw new Error('本地书籍备份编码无效');
  }
  return bytes;
}

export function parseLocalBookBackupEntry(json: string): LocalBookBackupEntry {
  if (json.length > MAX_LOCAL_BOOK_BACKUP_ENTRY_BYTES) throw new Error('本地书籍备份条目太大');
  const raw = JSON.parse(json) as LocalBookBackupEntry;
  if (!raw || raw.version !== 1 || !validKey(raw.kind, raw.key) || !raw.book ||
    raw.book.bookUrl !== raw.key || raw.book.tocUrl !== raw.key || !Array.isArray(raw.bookmarks) ||
    raw.bookmarks.length > 10000) throw new Error('本地书籍备份条目格式无效');
  decodedSize(raw.base64, raw.kind === 'web' ? MAX_WEB_BYTES : MAX_BOOK_BYTES);
  const record = bookRecord(raw.book, raw.kind, raw.key);
  return { version: 1, kind: raw.kind, key: raw.key, book: record, base64: raw.base64,
    bookmarks: raw.bookmarks.map(item => portableBookmark(item, record, raw.key)) };
}

export class LocalBackupBooks {
  private readonly root: string;
  private readonly txt: LocalBookService;
  private readonly epub: LocalEpubService;
  private readonly web: WebBookStore;
  private readonly codec: util.Base64Helper = new util.Base64Helper();

  constructor(context: common.UIAbilityContext) {
    this.root = `${context.filesDir}/books`;
    this.txt = new LocalBookService(context);
    this.epub = new LocalEpubService(context);
    this.web = new WebBookStore(context);
  }

  private sourcePath(book: Book): string {
    const prefix = this.root + '/';
    if (book.origin === LOCAL_TXT_ORIGIN && book.bookUrl.startsWith(prefix) &&
      validKey('txt', book.bookUrl.slice(prefix.length))) return book.bookUrl;
    if (book.origin === LOCAL_EPUB_ORIGIN && book.bookUrl.startsWith(prefix) && book.bookUrl.endsWith('/package.zip') &&
      validKey('epub', book.bookUrl.slice(prefix.length, -'/package.zip'.length))) return book.bookUrl;
    if (book.origin === WEB_BOOK_ORIGIN && book.tocUrl.startsWith(prefix) &&
      /^web\/\d{1,16}_\d{1,10}\.json$/.test(book.tocUrl.slice(prefix.length))) return book.tocUrl;
    throw new Error('本地书籍的沙盒路径无效');
  }

  private async readBody(book: Book): Promise<ArrayBuffer> {
    const path = this.sourcePath(book);
    const root = await fileIo.lstat(this.root);
    const parent = await fileIo.lstat(path.slice(0, path.lastIndexOf('/')));
    if (!root.isDirectory() || root.isSymbolicLink() || !parent.isDirectory() || parent.isSymbolicLink()) {
      throw new Error('本地书籍的沙盒目录无效');
    }
    const file = await fileIo.open(path, fileIo.OpenMode.READ_ONLY | fileIo.OpenMode.NOFOLLOW);
    try {
      const info = await fileIo.stat(file.fd);
      const limit = book.origin === WEB_BOOK_ORIGIN ? MAX_WEB_BYTES : MAX_BOOK_BYTES;
      if (!info.isFile() || info.size < 1 || info.size > limit) throw new Error('单本本地书籍备份超过大小限制或正文缺失');
      const data = new ArrayBuffer(info.size);
      if (await fileIo.read(file.fd, data) !== info.size) throw new Error('本地书籍正文读取不完整');
      return data;
    } finally {
      await fileIo.close(file);
    }
  }

  private entryKey(book: Book, kind: string): string {
    const actual = this.sourcePath(book);
    if (kind === 'web') return book.bookUrl;
    const relative = actual.slice(this.root.length + 1);
    return kind === 'epub' ? relative.slice(0, -'/package.zip'.length) : relative;
  }

  async collect(books: Book[], bookmarks: ReaderBookmark[]): Promise<LocalBookBackupEntry[]> {
    const local = books.filter(book => !!originKind(book.origin));
    if (local.length > MAX_LOCAL_BOOK_BACKUP_COUNT) throw new Error('本地书籍备份最多包含 384 本');
    const entries: LocalBookBackupEntry[] = [];
    let total = 0;
    for (const book of local) {
      const kind = originKind(book.origin);
      const key = this.entryKey(book, kind);
      const record = bookRecord(book, kind, key);
      const markers = bookmarks.filter(item => item.origin === book.origin && item.bookUrl === book.bookUrl)
        .map(item => portableBookmark(item, record, book.bookUrl));
      const data = await this.readBody(book);
      total += Math.ceil(data.byteLength / 3) * 4;
      if (total > MAX_ENCODED_TOTAL) throw new Error('本地书籍备份合计超过归档上限');
      const encoded = await this.codec.encodeToString(new Uint8Array(data));
      entries.push({ version: 1, kind: kind, key: key, book: record, base64: encoded, bookmarks: markers });
    }
    return entries;
  }

  private async create(entry: LocalBookBackupEntry, data: Uint8Array): Promise<Book> {
    if (entry.kind === 'txt') return this.txt.importBackupTxt(entry.book, data);
    if (entry.kind === 'epub') return this.epub.importDownloadedEpub(entry.book, data);
    const raw = util.TextDecoder.create('utf-8', { fatal: true }).decodeToString(data);
    const chapters = JSON.parse(raw) as WebBookChapter[];
    if (!Array.isArray(chapters) || chapters.length === 0 || mergeWebBookChapters([], chapters).length !== chapters.length) {
      throw new Error('网页转书正文无效');
    }
    return this.web.create(entry.book.bookUrl, entry.book.name, entry.book.author, chapters);
  }

  private async existing(entry: LocalBookBackupEntry, books: Book[]): Promise<Book | null> {
    for (const book of books) {
      if (book.origin !== entry.book.origin) continue;
      if (entry.kind === 'web' ? book.bookUrl !== entry.key :
        (book.name !== entry.book.name || book.author !== entry.book.author)) continue;
      try {
        const current = await this.codec.encodeToString(new Uint8Array(await this.readBody(book)));
        if (current === entry.base64 || (entry.kind === 'web' && book.durChapterTime >= entry.book.durChapterTime)) return book;
      } catch (_) {
        // A missing body can be recovered from the backup.
      }
    }
    return null;
  }

  private chapters(book: Book): Promise<BookChapter[]> {
    if (book.origin === LOCAL_TXT_ORIGIN) return this.txt.getChapterList(book);
    if (book.origin === LOCAL_EPUB_ORIGIN) return this.epub.getChapterList(book);
    return this.web.getChapterList(book);
  }

  private async cleanup(created: Book[]): Promise<void> {
    let failed = false;
    for (const book of created) {
      try {
        const path = this.sourcePath(book);
        if (book.origin === LOCAL_EPUB_ORIGIN) await fileIo.rmdir(path.slice(0, path.lastIndexOf('/')));
        else await fileIo.unlink(path);
      } catch (_) {
        failed = true;
      }
    }
    if (failed) throw new Error('部分暂存的本地书籍无法移除');
  }

  async restore(entries: LocalBookBackupEntry[], currentBooks: Book[], keepPosition: boolean): Promise<RestoredLocalBooks> {
    if (entries.length > MAX_LOCAL_BOOK_BACKUP_COUNT) throw new Error('本地书籍备份最多包含 384 本');
    const books: Book[] = [];
    const bookmarks: ReaderBookmark[] = [];
    const created: Book[] = [];
    const keys = new Set<string>();
    let total = 0;
    try {
      for (const entry of entries) {
        const unique = JSON.stringify([entry.kind, entry.key]);
        total += entry.base64.length;
        if (keys.has(unique) || total > MAX_ENCODED_TOTAL) throw new Error('本地书籍备份存在重复或超过大小限制');
        keys.add(unique);
        const expected = decodedSize(entry.base64, entry.kind === 'web' ? MAX_WEB_BYTES : MAX_BOOK_BYTES);
        const data = await this.codec.decode(entry.base64);
        if (data.byteLength !== expected) throw new Error('本地书籍备份正文长度不符');
        const existing = await this.existing(entry, currentBooks.concat(books));
        const target = existing ?? await this.create(entry, data);
        if (existing === null) created.push(target);
        const catalog = await this.chapters(target);
        if (catalog.length === 0) throw new Error('备份书籍缺少有效目录');
        let restored = target;
        if (existing === null || target.durChapterTime < entry.book.durChapterTime) {
          restored = copyBook(entry.book);
          restored.bookUrl = target.bookUrl;
          restored.tocUrl = target.tocUrl;
          restored.totalChapterNum = catalog.length;
          restored.durChapterIndex = catalog[Math.min(restored.durChapterIndex, catalog.length - 1)].index;
          if (entry.kind === 'txt' && !keepPosition) {
            restored.durChapterPos = 0;
            restored.durChapterTextOffset = undefined;
            restored.durChapterPageMode = undefined;
          }
        }
        books.push(restored);
        for (const marker of entry.bookmarks) {
          const byIndex = catalog.find(chapter => chapter.index === marker.chapterIndex && !chapter.isVolume);
          const sameTitle = catalog.filter(chapter => chapter.title === marker.chapterTitle && !chapter.isVolume);
          const chapter = byIndex?.title === marker.chapterTitle ? byIndex : sameTitle.length === 1 ? sameTitle[0] : null;
          if (chapter === null) continue;
          bookmarks.push({ id: marker.id, origin: restored.origin, bookUrl: restored.bookUrl, chapterUrl: chapter.url,
            chapterTitle: chapter.title, chapterIndex: chapter.index, offset: marker.offset,
            excerpt: marker.excerpt, note: marker.note, createdAt: marker.createdAt });
        }
      }
    } catch (error) {
      await this.cleanup(created);
      throw error instanceof Error ? error : new Error('本地书籍恢复失败');
    }
    return { books: books, bookmarks: bookmarks, rollback: () => this.cleanup(created) };
  }
}
