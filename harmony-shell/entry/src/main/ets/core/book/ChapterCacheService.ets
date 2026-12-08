import { common } from '@kit.AbilityKit';
import { fileIo } from '@kit.CoreFileKit';
import { util } from '@kit.ArkTS';
import { Book, BookChapter } from './Book';
import { audioBookmarkKey } from '../media/AudioParts';
import { ChapterContent } from '../source/BookSourceContentService';
import { ChapterBlock } from '../source/ChapterMedia';
import { ChapterReviewMarker, normalizeChapterReviewMarkers } from '../source/LegacyReviewMarkers';

/** 网络章节专用缓存类型；设置页以后只清理此目录，不影响导入书籍或其他缓存。 */
export const NETWORK_CHAPTER_CACHE_DIRECTORY: string = 'cache/network_chapters';
const LEGACY_CHAPTER_CACHE_DIRECTORY: string = 'book_cache';
const LEGACY_CHAPTER_FILE = /^chapter_(\d+)\.json$/;
const MANUAL_CHAPTER_FILE = /^chapter_url_[a-f0-9]{64}\.json$/;
const AUTOMATIC_CHAPTER_FILE = /^chapter_auto_url_[a-f0-9]{64}\.json$/;
const CHAPTER_INDEX_SUFFIX = '.index';
const IMAGE_MANIFEST_FILE = /^chapter_images_([a-f0-9]{64})\.json$/;
const IMAGE_READ_MANIFEST_FILE = /^chapter_read_images_([a-f0-9]{64})\.json$/;
const IMAGE_ORIGINAL_FILE = /^chapter_image_[a-f0-9]{64}\.bin$/;
const IMAGE_KEY = /^[a-f0-9]{64}$/;
export const CHAPTER_IMAGE_MAX_BYTES: number = 12 * 1024 * 1024;
export const CHAPTER_IMAGE_MAX_PAGES: number = 1024;
const IMAGE_MANIFEST_MAX_BYTES: number = 1024 * 1024;

/** Only opaque keys are written for original image URLs (which may include auth options). */
export function chapterImageKey(chapter: BookChapter, page: number, address: string): string {
  return audioBookmarkKey(JSON.stringify([chapter.url, page, address]));
}

export type ChapterCacheKind = 'automatic' | 'manual';

function isChapterFile(name: string): boolean {
  return LEGACY_CHAPTER_FILE.test(name) || MANUAL_CHAPTER_FILE.test(name) || AUTOMATIC_CHAPTER_FILE.test(name);
}

interface CachedTocRecord {
  version: number;
  origin: string;
  bookUrl: string;
  chapters: BookChapter[];
}

interface CachedChapterRecord {
  version: number;
  origin: string;
  bookUrl: string;
  chapterUrl: string;
  chapterIndex: number;
  title: string;
  text: string;
  reviewMarkers?: ChapterReviewMarker[];
}

export interface CachedImagePage {
  kind: string;
  text?: string;
  key?: string;
  size?: number;
}

export interface CachedImageChapter {
  version: number;
  bookKey: string;
  chapterKey: string;
  title: string;
  pages: CachedImagePage[];
}

interface FoundChapter {
  record: CachedChapterRecord;
  path: string;
  kind: ChapterCacheKind;
}

interface TextChapterIndex {
  bookKey: string;
  chapterKey: string;
  stamp: string;
}

export interface ChapterCacheIndexes {
  cached: number[];
  manual: number[];
}

/** 设置页使用的实际磁盘统计；正文、目录和其他残留文件分别计量。 */
export interface CacheStats {
  directoryCount: number;
  chapterCount: number;
  automaticChapterCount: number;
  manualChapterCount: number;
  chapterBytes: number;
  tocCount: number;
  tocBytes: number;
  otherBytes: number;
}

export function emptyCacheStats(): CacheStats {
  return { directoryCount: 0, chapterCount: 0, automaticChapterCount: 0, manualChapterCount: 0,
    chapterBytes: 0, tocCount: 0, tocBytes: 0, otherBytes: 0 };
}

export function cacheStatsTotalBytes(stats: CacheStats): number {
  return stats.chapterBytes + stats.tocBytes + stats.otherBytes;
}

export function formatCacheSize(bytes: number): string {
  if (bytes < 1024) {
    return `${bytes} B`;
  }
  if (bytes < 1024 * 1024) {
    return `${(bytes / 1024).toFixed(1)} KB`;
  }
  return `${(bytes / (1024 * 1024)).toFixed(2)} MB`;
}

/** 网络书籍的目录与正文沙盒缓存；Preferences 只保存目录路径和数量。 */
export class ChapterCacheService {
  private readonly context: common.UIAbilityContext;
  private readableTocKey: string = '';
  private readableToc: boolean = false;
  private legacyChapterDirectory: string = '';
  private readonly legacyChapterPaths = new Map<string, string>();

  constructor(context: common.UIAbilityContext) {
    this.context = context;
  }

  /** 首次下载时创建独立目录，之后复用；旧版 book_cache 会自动迁移到分类目录。 */
  prepareCache(book: Book): string {
    this.ensureCacheRoot();
    if (book.cacheDir !== undefined && book.cacheDir.length > 0) {
      this.migrateLegacyCache(book);
      this.assertCacheDirectory(book.cacheDir);
      if (!fileIo.accessSync(book.cacheDir)) {
        fileIo.mkdirSync(book.cacheDir, true);
      }
      return book.cacheDir;
    }
    const directory: string = this.stableCacheDirectory(book);
    if (!fileIo.accessSync(directory)) {
      fileIo.mkdirSync(directory, true);
    }
    return directory;
  }

  /** 没有书架元数据的网络书籍也能通过书源与书籍地址找回缓存。 */
  restoreCacheDirectory(book: Book): void {
    if (book.cacheDir === undefined || book.cacheDir.length === 0) {
      const directory: string = this.stableCacheDirectory(book);
      if (fileIo.accessSync(directory)) book.cacheDir = directory;
    }
  }

  private stableCacheDirectory(book: Book): string {
    const key: string = audioBookmarkKey(JSON.stringify([book.origin, book.bookUrl]));
    return `${this.cacheRoot()}/book_${key}`;
  }

  saveToc(book: Book, chapters: BookChapter[]): void {
    const directory: string = this.requireCacheDirectory(book);
    const record: CachedTocRecord = {
      version: 1,
      origin: book.origin,
      bookUrl: book.bookUrl,
      chapters: chapters
    };
    this.writeJsonAtomic(`${directory}/toc.json`, JSON.stringify(record));
  }

  /** 没有目录缓存时返回空数组；损坏时明确报错，不静默伪装为空目录。 */
  loadToc(book: Book): BookChapter[] {
    this.restoreCacheDirectory(book);
    if (book.cacheDir === undefined || book.cacheDir.length === 0) {
      return [];
    }
    this.migrateLegacyCache(book);
    const path: string = `${book.cacheDir}/toc.json`;
    if (!fileIo.accessSync(path)) {
      return [];
    }
    try {
      const record: CachedTocRecord = JSON.parse(this.readUtf8File(path)) as CachedTocRecord;
      this.assertIdentity(record.version, record.origin, record.bookUrl, book);
      if (!Array.isArray(record.chapters)) {
        throw new Error('章节列表不是数组');
      }
      for (let index = 0; index < record.chapters.length; index++) {
        const chapter: BookChapter = record.chapters[index];
        if (typeof chapter.url !== 'string' || typeof chapter.title !== 'string' ||
          typeof chapter.index !== 'number') {
          throw new Error('章节记录字段不完整');
        }
      }
      // 旧版公开源按 Gutenberg 索引表误标的文件名下载了该章，需重新生成目录。
      if (book.origin === 'https://archive.org' && book.bookUrl === 'https://archive.org/metadata/mobydick00015gut' &&
        record.chapters.some((chapter: BookChapter) => chapter.title === 'LOOMINGS' &&
          !chapter.url.endsWith('/moby-001.txt'))) {
        throw new Error('此版本的分卷文件映射已修正，请重新下载章节');
      }
      return record.chapters;
    } catch (error) {
      const message: string = error instanceof Error ? error.message : String(error);
      throw new Error(`目录缓存损坏，请联网重新下载：${message}`);
    }
  }

  /** 目录快照损坏时可直接回源，后续成功结果会覆盖坏文件。 */
  tryLoadToc(book: Book): BookChapter[] {
    try {
      return this.loadToc(book);
    } catch (_) {
      return [];
    }
  }

  /** 详情页只查询可读性；同一快照无需在每次状态更新时重新解析。 */
  hasReadableToc(book: Book): boolean {
    try {
      this.restoreCacheDirectory(book);
      this.migrateLegacyCache(book);
      const directory = book.cacheDir;
      if (!directory) return false;
      this.assertCacheDirectory(directory);
      const path = `${directory}/toc.json`;
      const stamp = this.cacheFileStamp(path);
      if (!stamp) return false;
      const key = JSON.stringify([book.origin, book.bookUrl, path, stamp]);
      if (key !== this.readableTocKey) {
        this.readableToc = this.tryLoadToc(book).some((chapter: BookChapter): boolean => !chapter.isVolume);
        this.readableTocKey = key;
      }
      return this.readableToc;
    } catch (_) {
      return false;
    }
  }

  saveChapter(book: Book, chapter: BookChapter, content: ChapterContent,
    kind: ChapterCacheKind = 'manual'): void {
    if (chapter.isVolume || content.media !== undefined || content.text.trim().length === 0) return;
    const directory: string = this.requireCacheDirectory(book);
    const manualPath = `${directory}/${this.stableChapterFile(chapter.url, 'manual')}`;
    const autoPath = `${directory}/${this.stableChapterFile(chapter.url, 'automatic')}`;
    const record: CachedChapterRecord = {
      version: 1,
      origin: book.origin,
      bookUrl: book.bookUrl,
      chapterUrl: chapter.url,
      chapterIndex: chapter.index,
      title: content.title,
      text: content.text,
      reviewMarkers: content.reviewMarkers === undefined ? undefined :
        normalizeChapterReviewMarkers(content.reviewMarkers, content.text)
    };
    // 修复坏文件时保留原来主动下载的类别。
    const manual: boolean = kind === 'manual' || fileIo.accessSync(manualPath);
    const path = manual ? manualPath : autoPath;
    this.writeJsonAtomic(path, JSON.stringify(record));
    this.saveTextChapterIndex(path, this.imageBookKey(book), audioBookmarkKey(chapter.url));
    if (manual && fileIo.accessSync(autoPath)) {
      fileIo.unlinkSync(autoPath);
      this.removeTextChapterIndex(autoPath);
    }
  }

  private imageOriginalPath(directory: string, key: string): string {
    if (!IMAGE_KEY.test(key)) throw new Error('原图缓存标识无效');
    return `${directory}/chapter_image_${key}.bin`;
  }

  private imageSize(directory: string, key: string): number {
    try {
      const stat = fileIo.statSync(this.imageOriginalPath(directory, key));
      return stat.isFile() && stat.size > 0 && stat.size <= CHAPTER_IMAGE_MAX_BYTES ? stat.size : 0;
    } catch (_) {
      return 0;
    }
  }

  private existingImageDirectory(book: Book): string {
    this.restoreCacheDirectory(book);
    if (!book.cacheDir) return '';
    this.migrateLegacyCache(book);
    this.assertCacheDirectory(book.cacheDir);
    return book.cacheDir;
  }

  hasImageOriginal(book: Book, key: string, expectedSize?: number): boolean {
    try {
      const directory = this.existingImageDirectory(book);
      if (!directory) return false;
      const size = this.imageSize(directory, key);
      return size > 0 && (expectedSize === undefined || size === expectedSize);
    } catch (_) {
      return false;
    }
  }

  readImageOriginal(book: Book, key: string, expectedSize?: number): number[] | null {
    let file: fileIo.File | null = null;
    try {
      const directory = this.existingImageDirectory(book);
      if (!directory) return null;
      file = fileIo.openSync(this.imageOriginalPath(directory, key), fileIo.OpenMode.READ_ONLY);
      const stat = fileIo.statSync(file.fd);
      const size = stat.size;
      if (!stat.isFile() || size < 1 || size > CHAPTER_IMAGE_MAX_BYTES ||
        (expectedSize !== undefined && size !== expectedSize)) return null;
      const bytes = new ArrayBuffer(size);
      if (fileIo.readSync(file.fd, bytes) !== size) return null;
      return Array.from(new Uint8Array(bytes));
    } catch (_) {
      return null;
    } finally {
      if (file !== null) fileIo.closeSync(file);
    }
  }

  saveImageOriginal(book: Book, key: string, data: number[]): void {
    if (data.length === 0 || data.length > CHAPTER_IMAGE_MAX_BYTES) throw new Error('图片为空或超过 12 MB');
    const directory = this.requireCacheDirectory(book);
    const path = this.imageOriginalPath(directory, key);
    const bytes = new ArrayBuffer(data.length);
    new Uint8Array(bytes).set(data);
    const temporary = `${path}.tmp`;
    try {
      const file = fileIo.openSync(temporary, fileIo.OpenMode.CREATE | fileIo.OpenMode.WRITE_ONLY | fileIo.OpenMode.TRUNC);
      try {
        if (fileIo.writeSync(file.fd, bytes) !== bytes.byteLength) throw new Error('原图缓存写入不完整');
      } finally {
        fileIo.closeSync(file);
      }
      fileIo.renameSync(temporary, path);
    } finally {
      if (fileIo.accessSync(temporary)) fileIo.unlinkSync(temporary);
    }
  }

  /** A chapter becomes offline-ready only after every original image has been committed. */
  saveImageChapterManifest(book: Book, chapter: BookChapter, title: string, blocks: ChapterBlock[]): void {
    const directory = this.requireCacheDirectory(book);
    const pages = blocks.filter((block: ChapterBlock): boolean => block.kind === 'image' || block.kind === 'text');
    if (chapter.isVolume || pages.length === 0 || pages.length > CHAPTER_IMAGE_MAX_PAGES) {
      throw new Error('图片章节数量超出缓存范围');
    }
    let hasImage = false;
    const stored: CachedImagePage[] = pages.map((block: ChapterBlock, page: number): CachedImagePage => {
      if (block.kind === 'text') return { kind: 'text', text: block.text ?? '' };
      const key = chapterImageKey(chapter, page, block.url ?? '');
      const size = block.url ? this.imageSize(directory, key) : 0;
      if (size === 0) throw new Error(`第 ${page + 1} 页原图未下载`);
      hasImage = true;
      return { kind: 'image', key: key, size: size };
    });
    if (!hasImage) throw new Error('章节不包含可缓存图片');
    const chapterKey = audioBookmarkKey(chapter.url);
    const record: CachedImageChapter = { version: 1, bookKey: this.imageBookKey(book), chapterKey: chapterKey,
      title: title, pages: stored };
    this.writeImageManifest(`${directory}/chapter_images_${chapterKey}.json`, record);
  }

  /** Record just the viewed page. Unseen pages keep their order and get no disk bytes. */
  saveReadImagePage(book: Book, chapter: BookChapter, title: string, layout: CachedImagePage[],
    page: number, data: number[]): void {
    const selected = layout[page];
    if (chapter.isVolume || layout.length > CHAPTER_IMAGE_MAX_PAGES || selected?.kind !== 'image' ||
      !selected.key || !IMAGE_KEY.test(selected.key) || data.length === 0 || data.length > CHAPTER_IMAGE_MAX_BYTES) return;
    const directory = this.requireCacheDirectory(book);
    const chapterKey = audioBookmarkKey(chapter.url);
    const bookKey = this.imageBookKey(book);
    const previous = this.readImageChapterAt(directory, chapterKey, bookKey, false, true);
    const knownSizes = new Map<string, number>();
    if (previous !== null) {
      for (const old of previous.pages) {
        if (old.key && old.size !== undefined) knownSizes.set(old.key, old.size);
      }
    }
    const selectedKey = selected.key;
    if (previous !== null && knownSizes.get(selectedKey) === data.length &&
      this.imageSize(directory, selectedKey) === data.length && previous.title === title && previous.pages.length === layout.length &&
      layout.every((item: CachedImagePage, index: number): boolean => item.kind === previous.pages[index].kind &&
        item.key === previous.pages[index].key && item.text === previous.pages[index].text)) return;
    if (this.imageSize(directory, selectedKey) !== data.length) this.saveImageOriginal(book, selectedKey, data);
    knownSizes.set(selectedKey, data.length);
    const pages = layout.map((item: CachedImagePage): CachedImagePage => {
      if (item.kind === 'text') return { kind: 'text', text: item.text ?? '' };
      const key = item.key ?? '';
      return { kind: 'image', key: key, size: knownSizes.get(key) };
    });
    const record: CachedImageChapter = { version: 1, bookKey: bookKey, chapterKey: chapterKey, title: title, pages: pages };
    this.writeImageManifest(`${directory}/chapter_read_images_${chapterKey}.json`, record);
  }

  /** Return ordered read metadata only if at least one original is still usable. */
  loadReadImageChapterManifest(book: Book, chapter: BookChapter, requireAvailable: boolean = true): CachedImageChapter | null {
    if (chapter.isVolume) return null;
    try {
      const directory = this.existingImageDirectory(book);
      if (!directory) return null;
      const record = this.readImageChapterAt(directory, audioBookmarkKey(chapter.url), this.imageBookKey(book), false, true);
      if (!requireAvailable || record === null) return record;
      return record.pages.some((page: CachedImagePage): boolean => page.kind === 'image' && !!page.key &&
        page.size !== undefined && this.imageSize(directory, page.key) === page.size) ? record : null;
    } catch (_) {
      return null;
    }
  }

  private writeImageManifest(path: string, record: CachedImageChapter): void {
    const json = JSON.stringify(record);
    if (util.TextEncoder.create('utf-8').encodeInto(json).byteLength > IMAGE_MANIFEST_MAX_BYTES) {
      throw new Error('图片章节清单超过 1 MB');
    }
    try {
      this.writeJsonAtomic(path, json);
    } finally {
      if (fileIo.accessSync(`${path}.tmp`)) fileIo.unlinkSync(`${path}.tmp`);
    }
  }

  loadImageChapterManifest(book: Book, chapter: BookChapter, requireComplete: boolean = true): CachedImageChapter | null {
    if (chapter.isVolume) return null;
    try {
      const directory = this.existingImageDirectory(book);
      return directory ? this.readImageChapterAt(directory, audioBookmarkKey(chapter.url), this.imageBookKey(book),
        requireComplete) : null;
    } catch (_) {
      return null;
    }
  }

  private imageBookKey(book: Book): string {
    return audioBookmarkKey(JSON.stringify([book.origin, book.bookUrl]));
  }

  private readImageChapterAt(directory: string, chapterKey: string, bookKey: string = '',
    requireComplete: boolean = true, readManifest: boolean = false): CachedImageChapter | null {
    try {
      const prefix = readManifest ? 'chapter_read_images' : 'chapter_images';
      const path = `${directory}/${prefix}_${chapterKey}.json`;
      const stat = fileIo.statSync(path);
      if (!stat.isFile() || stat.size < 1 || stat.size > IMAGE_MANIFEST_MAX_BYTES) return null;
      const record = JSON.parse(this.readUtf8File(path)) as CachedImageChapter;
      if (record.version !== 1 || record.chapterKey !== chapterKey || !IMAGE_KEY.test(record.bookKey) ||
        (bookKey && record.bookKey !== bookKey) || typeof record.title !== 'string' ||
        !Array.isArray(record.pages) || record.pages.length < 1 || record.pages.length > CHAPTER_IMAGE_MAX_PAGES) return null;
      let hasImage = false;
      for (const page of record.pages) {
        if (page.kind === 'text' && typeof page.text === 'string') continue;
        if (page.kind !== 'image' || typeof page.key !== 'string' || !IMAGE_KEY.test(page.key)) return null;
        if (readManifest && page.size === undefined) continue;
        if (typeof page.size !== 'number' || !Number.isInteger(page.size) || page.size < 1 ||
          page.size > CHAPTER_IMAGE_MAX_BYTES || (requireComplete && this.imageSize(directory, page.key) !== page.size)) {
          return null;
        }
        hasImage = true;
      }
      return hasImage ? record : null;
    } catch (_) {
      return null;
    }
  }

  /** 优先按完整章节 URL 查找，同时兼容旧按目录序号保存的正文。 */
  loadChapter(book: Book, chapter: BookChapter): ChapterContent | null {
    const cached = this.findChapter(book, chapter);
    if (cached === null) return null;
    const record = cached.record;
    const content: ChapterContent = { title: record.title, text: record.text };
    if (record.reviewMarkers !== undefined) {
      const markers = normalizeChapterReviewMarkers(record.reviewMarkers, record.text);
      if (markers !== undefined) content.reviewMarkers = markers;
    }
    return content;
  }

  /** 正文缓存损坏时可回源，避免错误阻断在线阅读。 */
  tryLoadChapter(book: Book, chapter: BookChapter): ChapterContent | null {
    try {
      return this.loadChapter(book, chapter);
    } catch (_) {
      return null;
    }
  }

  getChapterCacheKind(book: Book, chapter: BookChapter): ChapterCacheKind | null {
    if (this.loadImageChapterManifest(book, chapter) !== null) return 'manual';
    return this.getTextChapterCacheKind(book, chapter);
  }

  getTextChapterCacheKind(book: Book, chapter: BookChapter): ChapterCacheKind | null {
    try {
      const directory = this.existingImageDirectory(book);
      if (!directory || !fileIo.accessSync(directory)) return null;
      return this.indexedTextChapterKind(book, chapter, directory, this.imageBookKey(book));
    } catch (_) {
      return null;
    }
  }

  /** 主动下载命中自动缓存时直接提升类别，旧下载文件已经是手动类别。 */
  markChapterManual(book: Book, chapter: BookChapter): boolean {
    if (this.loadImageChapterManifest(book, chapter) !== null) return true;
    let cached: FoundChapter | null;
    try {
      cached = this.findChapter(book, chapter);
    } catch (_) {
      return false;
    }
    if (cached === null) return false;
    if (cached.kind === 'automatic') {
      const target = `${book.cacheDir}/${this.stableChapterFile(chapter.url, 'manual')}`;
      fileIo.renameSync(cached.path, target);
      this.saveTextChapterIndex(target, this.imageBookKey(book), audioBookmarkKey(chapter.url));
      this.removeTextChapterIndex(cached.path);
    }
    return true;
  }

  private findChapter(book: Book, chapter: BookChapter): FoundChapter | null {
    this.restoreCacheDirectory(book);
    if (!book.cacheDir) return null;
    this.migrateLegacyCache(book);
    const directory: string = book.cacheDir;
    this.assertCacheDirectory(directory);
    if (!fileIo.accessSync(directory)) return null;
    const stableNames: string[] = [this.stableChapterFile(chapter.url, 'manual'),
      this.stableChapterFile(chapter.url, 'automatic')];
    let recordError: Error | null = null;
    for (const name of stableNames) {
      const path = `${directory}/${name}`;
      if (!fileIo.accessSync(path)) continue;
      try {
        const record = this.readChapterRecord(book, path, chapter.url, -1);
        return { record: record, path: path, kind: AUTOMATIC_CHAPTER_FILE.test(name) ? 'automatic' : 'manual' };
      } catch (error) {
        recordError = error instanceof Error ? error : new Error(String(error));
      }
    }
    const directPath = `${directory}/chapter_${chapter.index}.json`;
    if (fileIo.accessSync(directPath)) {
      try {
        const record = this.readChapterRecord(book, directPath, '', chapter.index);
        if (record.chapterUrl === chapter.url) return { record: record, path: directPath, kind: 'manual' };
      } catch (error) {
        recordError = error instanceof Error ? error : new Error(String(error));
      }
    }
    this.indexLegacyChapters(book, directory);
    const legacyName = this.legacyChapterPaths.get(audioBookmarkKey(chapter.url));
    if (legacyName !== undefined) {
      const path = `${directory}/${legacyName}`;
      if (fileIo.accessSync(path)) {
        try {
          const index = Number(LEGACY_CHAPTER_FILE.exec(legacyName)?.[1]);
          const record = this.readChapterRecord(book, path, chapter.url, index);
          return { record: record, path: path, kind: 'manual' };
        } catch (error) {
          recordError = error instanceof Error ? error : new Error(String(error));
        }
      }
    }
    if (recordError !== null) throw new Error(`第 ${chapter.index + 1} 章缓存损坏：${recordError.message}`);
    return null;
  }

  /** 返回当前目录中确实可离线阅读的章节序号。 */
  getCachedChapterIndexes(book: Book, chapters: BookChapter[]): number[] {
    return this.getChapterCacheIndexes(book, chapters).cached;
  }

  getManualCachedChapterIndexes(book: Book, chapters: BookChapter[]): number[] {
    return this.getChapterCacheIndexes(book, chapters).manual;
  }

  getChapterCacheIndexes(book: Book, chapters: BookChapter[]): ChapterCacheIndexes {
    const result: ChapterCacheIndexes = { cached: [], manual: [] };
    const directory = this.existingImageDirectory(book);
    if (!directory || !fileIo.accessSync(directory)) return result;
    const names: Set<string> = new Set<string>(fileIo.listFileSync(directory));
    this.indexLegacyChapters(book, directory, names);
    if (this.legacyChapterPaths.size === 0 && !Array.from(names).some((name: string): boolean =>
      MANUAL_CHAPTER_FILE.test(name) || AUTOMATIC_CHAPTER_FILE.test(name) || IMAGE_MANIFEST_FILE.test(name))) return result;
    const bookKey = this.imageBookKey(book);
    for (const chapter of chapters) {
      if (chapter.isVolume) continue;
      const chapterKey = audioBookmarkKey(chapter.url);
      const kind = names.has(`chapter_images_${chapterKey}.json`) &&
        this.readImageChapterAt(directory, chapterKey, bookKey) !== null ? 'manual' :
        this.indexedTextChapterKind(book, chapter, directory, bookKey, names, chapterKey);
      if (kind !== null) result.cached.push(chapter.index);
      if (kind === 'manual') result.manual.push(chapter.index);
    }
    return result;
  }

  private indexedTextChapterKind(book: Book, chapter: BookChapter, directory: string, bookKey: string,
    names?: Set<string>, chapterKey: string = audioBookmarkKey(chapter.url)): ChapterCacheKind | null {
    const manualName = `chapter_url_${chapterKey}.json`;
    const autoName = `chapter_auto_url_${chapterKey}.json`;
    if ((names === undefined || names.has(manualName)) &&
      this.indexedTextChapterKey(book, `${directory}/${manualName}`, bookKey, -1, chapter.url) === chapterKey) return 'manual';
    if ((names === undefined || names.has(autoName)) &&
      this.indexedTextChapterKey(book, `${directory}/${autoName}`, bookKey, -1, chapter.url) === chapterKey) return 'automatic';
    this.indexLegacyChapters(book, directory, names);
    const legacy = this.legacyChapterPaths.get(chapterKey);
    if (legacy !== undefined && (names === undefined || names.has(legacy)) &&
      this.indexedTextChapterKey(book, `${directory}/${legacy}`, bookKey,
        Number(LEGACY_CHAPTER_FILE.exec(legacy)?.[1]), chapter.url) === chapterKey) return 'manual';
    return null;
  }

  private cacheFileStamp(path: string): string {
    const stat = fileIo.statSync(path);
    return stat.isFile() && stat.size > 0 ?
      `${stat.ino}:${stat.size}:${stat.mtimeNs ?? stat.mtime}:${stat.ctimeNs ?? stat.ctime}` : '';
  }

  private indexedTextChapterKey(book: Book, path: string, bookKey: string, legacyIndex: number, url: string = ''): string {
    try {
      const stamp = this.cacheFileStamp(path);
      if (!stamp) return '';
      const indexPath = path + CHAPTER_INDEX_SUFFIX;
      if (fileIo.accessSync(indexPath)) {
        try {
          const entry = JSON.parse(this.readUtf8File(indexPath)) as TextChapterIndex;
          if (entry.bookKey === bookKey && entry.stamp === stamp && IMAGE_KEY.test(entry.chapterKey)) {
            return entry.chapterKey;
          }
        } catch (_) {
          // Older caches and invalid indexes are rebuilt from the verified body.
        }
      }
      const record = this.readChapterRecord(book, path, url, legacyIndex);
      const key = audioBookmarkKey(record.chapterUrl);
      this.saveTextChapterIndex(path, bookKey, key, stamp);
      return key;
    } catch (_) {
      return '';
    }
  }

  private saveTextChapterIndex(path: string, bookKey: string, chapterKey: string, stamp?: string): void {
    try {
      const current = this.cacheFileStamp(path);
      if (current && (stamp === undefined || current === stamp)) {
        const entry: TextChapterIndex = { bookKey: bookKey, chapterKey: chapterKey, stamp: current };
        this.writeJsonAtomic(path + CHAPTER_INDEX_SUFFIX, JSON.stringify(entry));
      }
    } catch (_) {
      // Indexing must never invalidate an already committed chapter.
    }
  }

  private removeTextChapterIndex(path: string): void {
    try {
      const indexPath = path + CHAPTER_INDEX_SUFFIX;
      if (fileIo.accessSync(indexPath)) fileIo.unlinkSync(indexPath);
    } catch (_) { /* An orphaned index cannot match a missing chapter. */ }
  }

  private readChapterRecord(book: Book, path: string, url: string, legacyIndex: number): CachedChapterRecord {
    const record = JSON.parse(this.readUtf8File(path)) as CachedChapterRecord;
    this.assertIdentity(record.version, record.origin, record.bookUrl, book);
    if (typeof record.chapterUrl !== 'string' || (url && url !== record.chapterUrl) ||
      (legacyIndex >= 0 && record.chapterIndex !== legacyIndex) || typeof record.title !== 'string' ||
      typeof record.text !== 'string' || !record.text.length) {
      throw new Error('章节地址、序号或正文字段不匹配');
    }
    return record;
  }

  private indexLegacyChapters(book: Book, directory: string, names?: Set<string>): void {
    if (this.legacyChapterDirectory === directory) return;
    this.legacyChapterPaths.clear();
    const bookKey = this.imageBookKey(book);
    for (const name of names ?? new Set<string>(fileIo.listFileSync(directory))) {
      const match = LEGACY_CHAPTER_FILE.exec(name);
      if (match === null) continue;
      const key = this.indexedTextChapterKey(book, `${directory}/${name}`, bookKey, Number(match[1]));
      if (key) this.legacyChapterPaths.set(key, name);
    }
    this.legacyChapterDirectory = directory;
  }

  /** 以实际正式章节文件为准，忽略临时文件，异常中断后也能恢复正确数量。 */
  countChapters(book: Book): number {
    this.restoreCacheDirectory(book);
    if (book.cacheDir === undefined || book.cacheDir.length === 0) {
      return 0;
    }
    this.migrateLegacyCache(book);
    if (!fileIo.accessSync(book.cacheDir)) {
      return 0;
    }
    this.assertCacheDirectory(book.cacheDir);
    const names: string[] = fileIo.listFileSync(book.cacheDir);
    let count: number = 0;
    for (const name of names) {
      if (isChapterFile(name)) {
        count++;
        continue;
      }
      const imageChapter = IMAGE_MANIFEST_FILE.exec(name);
      if (imageChapter !== null && this.readImageChapterAt(book.cacheDir, imageChapter[1], this.imageBookKey(book)) !== null) {
        count++;
      }
    }
    return count;
  }

  /** 单书统计会顺带迁移旧路径；目录不存在时按空缓存处理，不自动创建单书目录。 */
  getBookCacheStats(book: Book): CacheStats {
    this.restoreCacheDirectory(book);
    if (book.cacheDir === undefined || book.cacheDir.length === 0) {
      return emptyCacheStats();
    }
    this.migrateLegacyCache(book);
    return this.readCacheDirectoryStats(book.cacheDir);
  }

  /** 删除前只需知道是否有需要保留的主动下载。阅读历史清理共用此判断。 */
  hasManualChapterCache(book: Book): boolean {
    this.restoreCacheDirectory(book);
    this.migrateLegacyCache(book);
    const directory = book.cacheDir;
    if (!directory) return false;
    this.assertCacheDirectory(directory);
    if (!fileIo.accessSync(directory)) return false;
    const names = fileIo.listFileSync(directory);
    if (names.some((name: string): boolean => isChapterFile(name) && !AUTOMATIC_CHAPTER_FILE.test(name))) return true;
    for (const name of names) {
      const imageChapter = IMAGE_MANIFEST_FILE.exec(name);
      if (imageChapter !== null && this.readImageChapterAt(directory, imageChapter[1]) !== null) return true;
    }
    return false;
  }

  /** 扫描网络缓存根目录，包含已移出书架后仍遗留的单书目录。 */
  getNetworkCacheStats(): CacheStats {
    this.ensureCacheRoot();
    const total: CacheStats = emptyCacheStats();
    const root: string = this.cacheRoot();
    const names: string[] = fileIo.listFileSync(root);
    for (const name of names) {
      const path: string = `${root}/${name}`;
      const stat: fileIo.Stat = fileIo.statSync(path);
      if (stat.isDirectory()) {
        this.mergeCacheStats(total, this.readCacheDirectoryStats(path));
      } else {
        // 根目录下的异常残留只计入大小，不计入任何书籍章节数。
        total.otherBytes += stat.size;
      }
    }
    return total;
  }

  /** 只删除正式章节和对应临时文件，toc.json 保持可用。 */
  clearBookChapters(book: Book): void {
    this.restoreCacheDirectory(book);
    if (book.cacheDir === undefined || book.cacheDir.length === 0) {
      return;
    }
    this.migrateLegacyCache(book);
    this.clearDirectoryFiles(book.cacheDir, 'chapters');
    book.cachedChapterCount = this.countChapters(book);
  }

  /** 只删除目录快照，保留全部已下载正文。 */
  clearBookToc(book: Book): void {
    this.restoreCacheDirectory(book);
    if (book.cacheDir === undefined || book.cacheDir.length === 0) {
      return;
    }
    this.migrateLegacyCache(book);
    this.clearDirectoryFiles(book.cacheDir, 'toc');
  }

  /** 删除单书目录中的直接文件后移除空目录，不递归处理未知子目录。 */
  clearBookCache(book: Book): void {
    this.restoreCacheDirectory(book);
    if (book.cacheDir === undefined || book.cacheDir.length === 0) {
      return;
    }
    this.migrateLegacyCache(book);
    const directory: string = book.cacheDir;
    this.clearDirectoryFiles(directory, 'all');
    if (fileIo.accessSync(directory)) {
      fileIo.rmdirSync(directory);
    }
    book.cacheDir = undefined;
    book.cachedChapterCount = 0;
  }

  clearAllChapters(): void {
    this.clearAllByType('chapters');
  }

  clearAllTocs(): void {
    this.clearAllByType('toc');
  }

  /** 清空整个网络章节分类，但不会触碰 books、covers 或 Preferences。 */
  clearAllNetworkCaches(): void {
    this.ensureCacheRoot();
    const root: string = this.cacheRoot();
    const names: string[] = fileIo.listFileSync(root);
    for (const name of names) {
      const path: string = `${root}/${name}`;
      if (fileIo.statSync(path).isDirectory()) {
        this.clearDirectoryFiles(path, 'all');
        fileIo.rmdirSync(path);
      } else {
        fileIo.unlinkSync(path);
      }
    }
  }

  private clearAllByType(mode: string): void {
    this.ensureCacheRoot();
    const root: string = this.cacheRoot();
    const names: string[] = fileIo.listFileSync(root);
    for (const name of names) {
      const path: string = `${root}/${name}`;
      if (fileIo.statSync(path).isDirectory()) {
        this.clearDirectoryFiles(path, mode);
      }
    }
  }

  private readCacheDirectoryStats(directory: string): CacheStats {
    this.assertCacheDirectory(directory);
    const stats: CacheStats = emptyCacheStats();
    if (!fileIo.accessSync(directory)) {
      return stats;
    }
    stats.directoryCount = 1;
    const names: string[] = fileIo.listFileSync(directory);
    for (const name of names) {
      const stat: fileIo.Stat = fileIo.statSync(`${directory}/${name}`);
      if (stat.isDirectory()) {
        throw new Error(`缓存目录包含未知子目录：${name}`);
      }
      if (isChapterFile(name)) {
        stats.chapterCount++;
        if (AUTOMATIC_CHAPTER_FILE.test(name)) stats.automaticChapterCount++;
        else stats.manualChapterCount++;
        stats.chapterBytes += stat.size;
      } else if (IMAGE_ORIGINAL_FILE.test(name) || IMAGE_READ_MANIFEST_FILE.test(name) ||
        (name.endsWith(CHAPTER_INDEX_SUFFIX) && isChapterFile(name.slice(0, -CHAPTER_INDEX_SUFFIX.length)))) {
        // Partial downloads occupy disk but never count as completed chapters.
        stats.chapterBytes += stat.size;
      } else if (IMAGE_MANIFEST_FILE.test(name)) {
        const chapterKey = IMAGE_MANIFEST_FILE.exec(name)?.[1] ?? '';
        if (this.readImageChapterAt(directory, chapterKey) !== null) {
          stats.chapterCount++;
          stats.manualChapterCount++;
        }
        stats.chapterBytes += stat.size;
      } else if (name === 'toc.json') {
        stats.tocCount++;
        stats.tocBytes += stat.size;
      } else {
        stats.otherBytes += stat.size;
      }
    }
    return stats;
  }

  private mergeCacheStats(target: CacheStats, incoming: CacheStats): void {
    target.directoryCount += incoming.directoryCount;
    target.chapterCount += incoming.chapterCount;
    target.automaticChapterCount += incoming.automaticChapterCount;
    target.manualChapterCount += incoming.manualChapterCount;
    target.chapterBytes += incoming.chapterBytes;
    target.tocCount += incoming.tocCount;
    target.tocBytes += incoming.tocBytes;
    target.otherBytes += incoming.otherBytes;
  }

  private clearDirectoryFiles(directory: string, mode: string): void {
    this.assertCacheDirectory(directory);
    if (!fileIo.accessSync(directory)) {
      return;
    }
    if (mode !== 'toc' && this.legacyChapterDirectory === directory) {
      this.legacyChapterDirectory = '';
      this.legacyChapterPaths.clear();
    }
    const names: string[] = fileIo.listFileSync(directory);
    for (const name of names) {
      const path: string = `${directory}/${name}`;
      if (fileIo.statSync(path).isDirectory()) {
        throw new Error(`为避免误删，不递归清理未知子目录：${name}`);
      }
      const finalName = name.endsWith('.tmp') ? name.slice(0, -4) : name;
      const chapterFile = isChapterFile(finalName) || IMAGE_MANIFEST_FILE.test(finalName) ||
        IMAGE_READ_MANIFEST_FILE.test(finalName) || IMAGE_ORIGINAL_FILE.test(finalName) ||
        (finalName.endsWith(CHAPTER_INDEX_SUFFIX) && isChapterFile(finalName.slice(0, -CHAPTER_INDEX_SUFFIX.length)));
      const tocFile: boolean = /^toc\.json(?:\.tmp)?$/.test(name);
      if (mode === 'all' || (mode === 'chapters' && chapterFile) || (mode === 'toc' && tocFile)) {
        fileIo.unlinkSync(path);
      }
    }
  }

  private stableChapterFile(url: string, kind: ChapterCacheKind): string {
    const prefix = kind === 'automatic' ? 'chapter_auto_url' : 'chapter_url';
    return `${prefix}_${audioBookmarkKey(url)}.json`;
  }

  private requireCacheDirectory(book: Book): string {
    return this.prepareCache(book);
  }

  private cacheRoot(): string {
    return `${this.context.filesDir}/${NETWORK_CHAPTER_CACHE_DIRECTORY}`;
  }

  private legacyCacheRoot(): string {
    return `${this.context.filesDir}/${LEGACY_CHAPTER_CACHE_DIRECTORY}`;
  }

  /** 优先整体迁移旧目录，保证未打开的书籍也进入网络章节分类。 */
  private ensureCacheRoot(): void {
    const root: string = this.cacheRoot();
    if (fileIo.accessSync(root)) {
      return;
    }
    const parent: string = `${this.context.filesDir}/cache`;
    if (!fileIo.accessSync(parent)) {
      fileIo.mkdirSync(parent, true);
    }
    const legacyRoot: string = this.legacyCacheRoot();
    if (fileIo.accessSync(legacyRoot)) {
      fileIo.renameSync(legacyRoot, root);
    } else {
      fileIo.mkdirSync(root, true);
    }
  }

  /** 整体迁移后修正单书记录中的旧路径；并存时仅移动当前书，不覆盖新目录。 */
  private migrateLegacyCache(book: Book): void {
    if (book.cacheDir === undefined || book.cacheDir.length === 0) {
      return;
    }
    this.assertCacheDirectory(book.cacheDir);
    const legacyPrefix: string = `${this.legacyCacheRoot()}/`;
    if (!book.cacheDir.startsWith(legacyPrefix)) {
      return;
    }
    this.ensureCacheRoot();
    const directoryName: string = book.cacheDir.substring(legacyPrefix.length);
    if (directoryName.length === 0 || directoryName.includes('/')) {
      throw new Error('旧书籍缓存目录结构无效');
    }
    const target: string = `${this.cacheRoot()}/${directoryName}`;
    if (fileIo.accessSync(book.cacheDir)) {
      if (fileIo.accessSync(target)) {
        throw new Error(`新旧章节缓存同时存在，未自动覆盖：${directoryName}`);
      }
      fileIo.renameSync(book.cacheDir, target);
    }
    book.cacheDir = target;
  }

  private assertCacheDirectory(directory: string): void {
    const rootPrefix: string = `${this.cacheRoot()}/`;
    const legacyPrefix: string = `${this.legacyCacheRoot()}/`;
    const insideKnownRoot: boolean = directory.startsWith(rootPrefix) || directory.startsWith(legacyPrefix);
    if (!insideKnownRoot || directory.includes('/../') || directory.includes('/./')) {
      throw new Error('书籍缓存路径不在网络章节沙盒缓存目录内');
    }
  }

  private assertIdentity(version: number, origin: string, bookUrl: string, book: Book): void {
    if (version !== 1 || origin !== book.origin || bookUrl !== book.bookUrl) {
      throw new Error('缓存版本或书籍身份不匹配');
    }
  }

  /** 同目录临时文件写完后再 rename，避免半文件被当成有效缓存。 */
  private writeJsonAtomic(path: string, json: string): void {
    const temporaryPath: string = `${path}.tmp`;
    let file: fileIo.File | null = null;
    try {
      file = fileIo.openSync(temporaryPath,
        fileIo.OpenMode.READ_WRITE | fileIo.OpenMode.CREATE | fileIo.OpenMode.TRUNC);
      const bytes: Uint8Array = util.TextEncoder.create('utf-8').encodeInto(json);
      const written: number = fileIo.writeSync(file.fd, bytes.buffer as ArrayBuffer);
      if (written !== bytes.byteLength) {
        throw new Error(`缓存写入不完整：${written}/${bytes.byteLength} 字节`);
      }
      fileIo.closeSync(file);
      file = null;
      fileIo.renameSync(temporaryPath, path);
    } catch (error) {
      const message: string = error instanceof Error ? error.message : String(error);
      throw new Error(`写入沙盒缓存失败：${message}`);
    } finally {
      if (file !== null) {
        fileIo.closeSync(file);
      }
    }
  }

  private readUtf8File(path: string): string {
    let file: fileIo.File | null = null;
    try {
      file = fileIo.openSync(path, fileIo.OpenMode.READ_ONLY);
      const stat: fileIo.Stat = fileIo.statSync(file.fd);
      const buffer: ArrayBuffer = new ArrayBuffer(stat.size);
      fileIo.readSync(file.fd, buffer);
      return util.TextDecoder.create('utf-8', { fatal: true }).decodeToString(new Uint8Array(buffer));
    } finally {
      if (file !== null) {
        fileIo.closeSync(file);
      }
    }
  }
}
