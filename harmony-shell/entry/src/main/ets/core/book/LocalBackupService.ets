import { common } from '@kit.AbilityKit';
import { util } from '@kit.ArkTS';
import { fileIo, picker } from '@kit.CoreFileKit';
import zlib from '@ohos.zlib';
import { BrowserStore } from '../browser/BrowserStore';
import { LocalBackupBooks, LocalBookBackupEntry, MAX_LOCAL_BOOK_BACKUP_ENTRY_BYTES, parseLocalBookBackupEntry, RestoredLocalBooks } from './LocalBackupBooks';
import { BackupWrite, LocalBackupSettings, parseBackupBrowserBookmarks, parseGlobalBackupSettings, StagedSettings } from './LocalBackupSettings';
import { BackupAsset, BackupData, BackupPreview, BackupSection, backupAssetByteLength, backupSections, backupReaderAssetNames, MAX_BACKUP_ASSET_BYTES, mergeBackupBooks, mergeBackupBookmarks, parseAndroidBackup, parseLocalBackup, remapBackupReaderAssets, serializeLocalBackup } from './LocalBackup';
import { BookShelfStore } from './BookShelfStore';
import { Book } from './Book';
import { ReaderBookmark } from './ReaderBookmark';
import { MAX_BOOK_SOURCE_BYTES } from '../source/BookSource';
import { BookSourceStore } from '../source/BookSourceStore';
import { mergeBookSources } from '../source/BookSourceCollection';
import { RssStore } from '../source/RssStore';
import { mergeRssArticles, mergeRssSources } from '../source/RssSource';
import { ReplaceRuleService } from './ReplaceRuleService';
import { mergeReplaceRules } from './ReplaceRule';
import { ReaderConfig, ReaderConfigStore } from './ReaderConfigStore';
import { MAX_ARCHIVE_BYTES, ReaderThemeArchive } from './ReaderThemeArchive';
import { ReaderAssetStore } from './ReaderAssetStore';
import { ReaderBookmarkStore } from './ReaderBookmarkStore';
import { mergeSpeechSources, parseSpeechSources, SpeechSourceStore } from '../media/SpeechSourceStore';

const MAX_SECTION_BYTES = 8 * 1024 * 1024;
const NATIVE_BACKUP_FILE = 'qing-backup.json';
const GLOBAL_SETTINGS_FILE = 'settings.json';
const WALLPAPER_FILE = 'app-wallpaper.bin';
const BROWSER_BOOKMARKS_FILE = 'browser-bookmarks.json';
const SPEECH_FILE = 'speech-sources.json';
const MAX_LOCAL_BOOKS = 384;
const ANDROID_BACKUP_FILES: string[] = ['bookshelf.json', 'bookmark.json', 'bookSource.json', 'rssSources.json',
  'rssStar.json', 'replaceRule.json', 'httpTTS.json', 'readConfig.json', 'shareReadConfig.json', 'config.xml'];

export interface BackupMergeResult {
  shelfBooks: Book[] | null;
  skippedBookmarks: number;
}

/** Support the Android ZIP root and a repacked backup with one unambiguous enclosing folder. */
function androidBackupPrefix(names: string[]): string {
  if (names.some(name => ANDROID_BACKUP_FILES.includes(name))) return '';
  const prefixes = new Set<string>();
  for (const name of names) {
    const slash = name.lastIndexOf('/');
    if (slash > 0 && ANDROID_BACKUP_FILES.includes(name.slice(slash + 1))) prefixes.add(name.slice(0, slash + 1));
  }
  if (prefixes.size !== 1) throw new Error('备份 ZIP 缺少可识别的项目，或包含多套备份');
  return Array.from(prefixes)[0];
}

/** Stores commit independently. Roll back every attempted write, including the failed flush. */
export async function applyBackupWrites(writes: BackupWrite[]): Promise<void> {
  let attempted = 0;
  try {
    for (const write of writes) {
      attempted++;
      await write.save();
    }
  } catch (_) {
    let restored = true;
    for (let index = attempted - 1; index >= 0; index--) {
      try {
        await writes[index].restore();
      } catch (_) {
        restored = false;
      }
    }
    throw new Error(restored ? '合并失败，已恢复合并前的数据' : '合并失败，部分数据恢复失败，请检查本机数据');
  }
}

export class LocalBackupService {
  private readonly context: common.UIAbilityContext;
  private readonly shelf: BookShelfStore;
  private readonly sources: BookSourceStore;
  private readonly rss: RssStore;
  private readonly rules: ReplaceRuleService;
  private readonly reader: ReaderConfigStore;
  private readonly assets: ReaderAssetStore;
  private readonly bookmarks: ReaderBookmarkStore;
  private readonly speech: SpeechSourceStore;
  private readonly settings: LocalBackupSettings;
  private readonly localBooks: LocalBackupBooks;

  constructor(context: common.UIAbilityContext, browserData?: BrowserStore) {
    this.context = context;
    this.shelf = new BookShelfStore(context);
    this.sources = new BookSourceStore(context);
    this.rss = new RssStore(context);
    this.rules = new ReplaceRuleService(context);
    this.reader = new ReaderConfigStore(context);
    this.assets = new ReaderAssetStore(context);
    this.bookmarks = new ReaderBookmarkStore(context);
    this.speech = new SpeechSourceStore(context);
    this.settings = new LocalBackupSettings(context, browserData);
    this.localBooks = new LocalBackupBooks(context);
  }

  async selectPreview(config: ReaderConfig): Promise<BackupPreview | null> {
    const options = new picker.DocumentSelectOptions();
    options.maxSelectNumber = 1;
    options.fileSuffixFilters = ['.json', '.zip'];
    const uris = await new picker.DocumentViewPicker(this.context).select(options);
    if (uris.length === 0) return null;
    const file = await fileIo.open(uris[0], fileIo.OpenMode.READ_ONLY);
    let buffer: ArrayBuffer;
    try {
      const size = (await fileIo.stat(file.fd)).size;
      if (size < 1 || size > MAX_ARCHIVE_BYTES) throw new Error('备份为空或超过 64 MiB');
      buffer = new ArrayBuffer(size);
      if (await fileIo.read(file.fd, buffer) !== size) throw new Error('备份文件读取不完整');
    } finally {
      await fileIo.close(file);
    }
    try {
      const decoder = util.TextDecoder.create('utf-8', { fatal: true });
      if (buffer.byteLength >= 4 && new DataView(buffer).getUint32(0, true) === 0x04034B50) {
        return await this.previewBackupZip(buffer, config);
      }
      return parseLocalBackup(decoder.decodeToString(new Uint8Array(buffer)));
    } catch (error) {
      if (error instanceof Error && error.message.startsWith('备份 ZIP')) throw error;
      throw new Error('无法识别备份，或备份包含损坏、不支持及过大的项目');
    }
  }

  private async previewBackupZip(buffer: ArrayBuffer, config: ReaderConfig): Promise<BackupPreview> {
    const scratch = `${this.context.cacheDir}/backup_import_${Date.now()}_${Math.floor(Math.random() * 1000000)}`;
    try {
      await fileIo.mkdir(scratch);
    } catch (_) {
      throw new Error('备份 ZIP 无法创建临时解压目录，请检查本机存储');
    }
    try {
      const archive = new ReaderThemeArchive(buffer, scratch, 512, true, MAX_ARCHIVE_BYTES);
      const names = archive.fileNames();
      if (names.includes(NATIVE_BACKUP_FILE)) return await this.previewNativeZip(archive, names);
      const prefix = androidBackupPrefix(names);
      const read = (name: string, limit: number = MAX_SECTION_BYTES): Promise<string> =>
        this.readSection(archive, prefix + name, limit);
      const books = await read('bookshelf.json');
      const bookmarks = await read('bookmark.json');
      const sources = await read('bookSource.json', MAX_BOOK_SOURCE_BYTES);
      const subscriptions = await read('rssSources.json');
      const favorites = await read('rssStar.json');
      const rules = await read('replaceRule.json');
      const themes = await read('readConfig.json');
      const speech = await read('httpTTS.json', 1024 * 1024);
      const preview = parseAndroidBackup({ books: books, bookmarks: bookmarks, sources: sources,
        subscriptions: subscriptions, favorites: favorites, rules: rules, themes: themes,
        sharedLayout: themes ? await read('shareReadConfig.json') : '', preferences: themes ? await read('config.xml') : '' }, config);
      if (speech && speech.replace(/^\uFEFF/, '').replace(/\s/g, '') !== '[]') preview.speech = parseSpeechSources(speech);
      preview.archiveFiles = ANDROID_BACKUP_FILES.filter(name => names.includes(prefix + name));
      preview.unsupportedFiles = names.filter(name => !ANDROID_BACKUP_FILES.some(known => name === prefix + known));
      if (backupSections(preview).length === 0) throw new Error('备份 ZIP 没有可恢复的项目');
      return preview;
    } finally {
      // Only the app-owned scratch directory is removed, before the preview is shown.
      try {
        await fileIo.rmdir(scratch);
      } catch (_) {
        throw new Error('备份 ZIP 临时文件清理失败，请重试');
      }
    }
  }

  private async previewNativeZip(archive: ReaderThemeArchive, names: string[]): Promise<BackupPreview> {
    const preview = parseLocalBackup(await this.readSection(archive, NATIVE_BACKUP_FILE, MAX_ARCHIVE_BYTES));
    preview.settings = parseGlobalBackupSettings(await this.readSection(archive, GLOBAL_SETTINGS_FILE, 65536));
    const wallpaper = await archive.read(WALLPAPER_FILE, 12 * 1024 * 1024);
    if ((preview.settings.wallpaper === null) !== (wallpaper === null)) throw new Error('备份缺少壁纸资源');
    if (wallpaper !== null) preview.appWallpaper = wallpaper;
    const rawSpeech = await this.readSection(archive, SPEECH_FILE, 1024 * 1024);
    if (rawSpeech) preview.speech = rawSpeech === '[]' ? [] : parseSpeechSources(rawSpeech);
    const bookmarks = await this.readSection(archive, BROWSER_BOOKMARKS_FILE, 2 * 1024 * 1024);
    if (bookmarks) preview.browserBookmarks = parseBackupBrowserBookmarks(bookmarks);
    const books = names.filter(name => /^local-book-(0|[1-9]\d{0,2})\.json$/.test(name));
    if (books.length > MAX_LOCAL_BOOKS) throw new Error('备份本机书籍数量超过限制');
    const entries: LocalBookBackupEntry[] = [];
    for (let index = 0; index < books.length; index++) {
      const name = `local-book-${index}.json`;
      entries.push(parseLocalBookBackupEntry(await this.readSection(archive, name, MAX_LOCAL_BOOK_BACKUP_ENTRY_BYTES)));
    }
    preview.localBooks = entries;
    preview.archiveFiles = names.filter(name => name !== NATIVE_BACKUP_FILE && !books.includes(name));
    return preview;
  }

  async selectExport(): Promise<boolean> {
    let data: BackupData;
    try { data = await this.snapshot(); } catch (_) { throw new Error('备份无法读取书架或规则'); }
    const settings = await this.settings.snapshot().catch(() => { throw new Error('备份无法读取应用设置或壁纸'); });
    const local = await this.localBooks.collect(data.books, data.bookmarks ?? []).catch((error: Error) => {
      const reason = error.message.startsWith('本地书籍') || error.message.startsWith('单本本地') ? error.message : '无法读取本机书籍正文';
      throw new Error(`备份失败：${reason}`);
    });
    const localOrigins: string[] = ['local://txt', 'local://epub', 'local://web-capture'];
    data.books = data.books.filter(book => !localOrigins.includes(book.origin));
    data.bookmarks = (data.bookmarks ?? []).filter(bookmark => !localOrigins.includes(bookmark.origin));
    const included: BackupAsset[] = [];
    const base64 = new util.Base64Helper();
    let total = 0;
    for (const name of backupReaderAssetNames(data.reader)) {
      let buffer: ArrayBuffer;
      try {
        buffer = await this.assets.readAsset(name, name.startsWith('font_'));
      } catch (_) {
        throw new Error('备份无法读取所选字体或背景，请重新选择该阅读资源');
      }
      total += buffer.byteLength;
      if (total > MAX_BACKUP_ASSET_BYTES) throw new Error('备份中的字体与背景合计超过 32 MiB');
      included.push({ name: name, base64: await base64.encodeToString(new Uint8Array(buffer)) });
    }
    const scratch = `${this.context.cacheDir}/qing_backup_${Date.now()}_${Math.floor(Math.random() * 1000000000)}`;
    try {
      await fileIo.mkdir(scratch);
    } catch (_) {
      throw new Error('备份无法创建临时目录');
    }
    let step = '准备压缩内容';
    try {
      const paths: string[] = [];
      let expandedBytes = 0;
      const add = async (name: string, bytes: ArrayBuffer): Promise<void> => {
        expandedBytes += bytes.byteLength;
        if (expandedBytes > MAX_ARCHIVE_BYTES) throw new Error('备份内容超过 64 MiB');
        const path = `${scratch}/${name}`;
        const file = await fileIo.open(path, fileIo.OpenMode.CREATE | fileIo.OpenMode.WRITE_ONLY);
        try {
          if (await fileIo.write(file.fd, bytes) !== bytes.byteLength) throw new Error('备份文件写入不完整');
        } finally {
          await fileIo.close(file);
        }
        paths.push(path);
      };
      const text = async (name: string, value: string): Promise<void> => {
        const bytes = util.TextEncoder.create().encodeInto(value);
        await add(name, bytes.buffer.slice(bytes.byteOffset, bytes.byteOffset + bytes.byteLength) as ArrayBuffer);
      };
      await text(NATIVE_BACKUP_FILE, serializeLocalBackup(data, included.length ? included : undefined));
      await text(GLOBAL_SETTINGS_FILE, JSON.stringify(settings.settings));
      await text(SPEECH_FILE, JSON.stringify(await this.speech.load()));
      await text(BROWSER_BOOKMARKS_FILE, JSON.stringify(settings.browserBookmarks));
      if (settings.wallpaper !== null) await add(WALLPAPER_FILE, settings.wallpaper);
      for (let index = 0; index < local.length; index++) {
        await text(`local-book-${index}.json`, JSON.stringify(local[index]));
      }
      const zip = `${scratch}/backup.zip`;
      step = '生成 ZIP';
      await zlib.compressFiles(paths, zip, {});
      const size = (await fileIo.stat(zip)).size;
      if (size === 0 || size > MAX_ARCHIVE_BYTES) throw new Error('备份压缩包为空或超过 64 MiB');
      step = '选择保存位置';
      const options = new picker.DocumentSaveOptions();
      options.newFileNames = [`QingReadingBackup-${Date.now()}.zip`];
      const uris = await new picker.DocumentViewPicker(this.context).save(options);
      if (uris.length === 0) return false;
      step = '写入所选文件';
      const output = await fileIo.open(uris[0], fileIo.OpenMode.WRITE_ONLY | fileIo.OpenMode.TRUNC);
      try {
        await fileIo.copyFile(zip, output.fd);
        if ((await fileIo.stat(output.fd)).size !== size) throw new Error('备份文件写入不完整');
      } finally {
        await fileIo.close(output);
      }
      return true;
    } catch (error) {
      if (error instanceof Error && error.message.startsWith('备份')) throw error;
      throw new Error(`备份失败：${step}`);
    } finally {
      try { await fileIo.rmdir(scratch); } catch (_) {}
    }
  }

  async merge(preview: BackupPreview, sections: BackupSection[]): Promise<BackupMergeResult> {
    const previous = await this.snapshot();
    const incoming = preview.data;
    const reader = sections.includes('reader') ? incoming.reader : null;
    const samePageMode = !preview.android && incoming.reader !== null &&
      incoming.reader.pageMode === (reader ?? previous.reader)?.pageMode;
    const writes: BackupWrite[] = [];
    let local: RestoredLocalBooks | null = null;
    let staged: StagedSettings | null = null;
    let keepLocalFiles = false;
    let shelfBooks: Book[] | null = null;
    try {
      if (sections.includes('localBooks') && (preview.localBooks?.length ?? 0) > 0) {
        local = await this.localBooks.restore(preview.localBooks ?? [], previous.books, samePageMode);
      }
      if (sections.includes('books') || local !== null) {
        let next = sections.includes('books') ? mergeBackupBooks(previous.books, incoming.books, samePageMode) : previous.books.slice();
        if (local !== null) {
          const affected = new Set(local.books.map(book => JSON.stringify([book.origin, book.bookUrl])));
          next = next.filter(book => !affected.has(JSON.stringify([book.origin, book.bookUrl]))).concat(local.books);
        }
        const shelf = next;
        shelfBooks = shelf;
        writes.push({ save: async () => {
          keepLocalFiles = true;
          await this.shelf.saveBooks(shelf);
        }, restore: async () => {
          await this.shelf.saveBooks(previous.books);
          keepLocalFiles = false;
        } });
      }
      if (sections.includes('sources') && incoming.sources.length > 0) {
        const next = mergeBookSources(previous.sources, incoming.sources, preview.android);
        writes.push({ save: () => this.sources.saveSources(next), restore: () => this.sources.saveSources(previous.sources) });
      }
      if (sections.includes('subscriptions') && incoming.subscriptions.length > 0) {
        const next = mergeRssSources(previous.subscriptions, incoming.subscriptions);
        writes.push({ save: () => this.rss.saveSources(next), restore: () => this.rss.saveSources(previous.subscriptions) });
      }
      if (sections.includes('favorites') && incoming.favorites.length > 0) {
        const next = mergeRssArticles(previous.favorites, incoming.favorites);
        writes.push({ save: () => this.rss.saveFavorites(next), restore: () => this.rss.saveFavorites(previous.favorites) });
      }
      if (sections.includes('rules') && incoming.rules.length > 0) {
        const next = mergeReplaceRules(previous.rules, incoming.rules);
        writes.push({ save: () => this.rules.save(next), restore: () => this.rules.save(previous.rules) });
      }
      let skippedBookmarks = 0;
      if (sections.includes('speech') && (preview.speech?.length ?? 0) > 0) {
        const before = await this.speech.load();
        const next = mergeSpeechSources(before, preview.speech ?? []);
        writes.push({ save: () => this.speech.saveSources(next), restore: () => this.speech.saveSources(before) });
      }
      const incomingBookmarks = sections.includes('bookmarks') ? (incoming.bookmarks ?? []) : [];
      if (incomingBookmarks.length > 0 || (local?.bookmarks.length ?? 0) > 0) {
        const before = previous.bookmarks ?? [];
        const eligible = preview.android ? this.linkAndroidBookmarks(previous.books,
          sections.includes('books') ? incoming.books : [], incomingBookmarks) : incomingBookmarks;
        skippedBookmarks = incomingBookmarks.length - eligible.length;
        const next = mergeBackupBookmarks(before, eligible.concat(local?.bookmarks ?? []));
        if (next.length > before.length) {
          writes.push({ save: () => this.bookmarks.save(next), restore: () => this.bookmarks.save(before) });
        }
      }
      if (sections.includes('settings') || sections.includes('browserBookmarks')) {
        staged = await this.settings.stage(sections.includes('settings') ? preview.settings ?? null : null,
          sections.includes('settings') ? preview.appWallpaper ?? null : null,
          sections.includes('browserBookmarks') ? preview.browserBookmarks ?? [] : null);
        writes.push(...staged.writes);
      }
      if (reader === null || previous.reader === null) {
        await applyBackupWrites(writes);
      } else {
        await this.mergeReaderAssets(writes, reader, previous.reader, preview.assets);
      }
      if (staged !== null) await staged.commit();
      return { shelfBooks: shelfBooks, skippedBookmarks: skippedBookmarks };
    } finally {
      if (local !== null && !keepLocalFiles) await local.rollback();
      if (staged !== null) await staged.discard();
    }
  }

  private linkAndroidBookmarks(existing: Book[], incoming: Book[], bookmarks: ReaderBookmark[]): ReaderBookmark[] {
    const bookKeys = new Set(existing.concat(incoming).map(book => JSON.stringify([book.origin, book.bookUrl])));
    return bookmarks.filter(bookmark => bookKeys.has(JSON.stringify([bookmark.origin, bookmark.bookUrl])));
  }

  private async mergeReaderAssets(writes: BackupWrite[], incoming: ReaderConfig, previous: ReaderConfig,
    entries: BackupAsset[]): Promise<void> {
    const names = new Map<string, string>();
    const base64 = new util.Base64Helper();
    let configMayReferenceNewFiles = false;
    try {
      for (const entry of entries) {
        try {
          const font = entry.name.startsWith('font_');
          const bytes = await base64.decode(entry.base64);
          if (bytes.byteLength !== backupAssetByteLength(entry.base64)) throw new Error('资源长度不符');
          const data = bytes.buffer.slice(bytes.byteOffset, bytes.byteOffset + bytes.byteLength) as ArrayBuffer;
          const name = await this.assets.saveThemeAsset(entry.name, data, font);
          names.set(entry.name, name);
          if (font) await this.assets.validateFont(name);
          else await this.assets.loadBackground(name);
        } catch (_) {
          throw new Error('备份中的字体或背景无法恢复，请检查备份文件和可用存储');
        }
      }
      const next = remapBackupReaderAssets(incoming, names);
      writes.push({ save: async () => {
        configMayReferenceNewFiles = true;
        await this.reader.saveConfig(next);
      }, restore: async () => {
        await this.reader.saveConfig(previous);
        configMayReferenceNewFiles = false;
      } });
      await applyBackupWrites(writes);
      if (entries.length > 0) {
        const currentNames = backupReaderAssetNames(next);
        for (const old of backupReaderAssetNames(previous)) {
          if (!currentNames.includes(old)) await this.assets.removeAsset(old, old.startsWith('font_'));
        }
      }
    } finally {
      if (!configMayReferenceNewFiles) {
        for (const name of names.values()) await this.assets.removeAsset(name, name.startsWith('font_'));
      }
    }
  }

  private async snapshot(): Promise<BackupData> {
    return {
      books: await this.shelf.loadBooks(), sources: await this.sources.loadSources(),
      subscriptions: await this.rss.loadSources(), favorites: await this.rss.loadFavorites(),
      rules: await this.rules.load(), reader: await this.reader.loadConfig(), bookmarks: await this.bookmarks.load()
    };
  }

  private async readSection(archive: ReaderThemeArchive, name: string, maxBytes: number = MAX_SECTION_BYTES): Promise<string> {
    const buffer = await archive.read(name, maxBytes);
    return buffer === null ? '' : util.TextDecoder.create('utf-8', { fatal: true }).decodeToString(new Uint8Array(buffer));
  }
}
