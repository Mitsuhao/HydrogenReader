import { common } from '@kit.AbilityKit';
import { fileIo, picker } from '@kit.CoreFileKit';
import { util } from '@kit.ArkTS';
import { Book, BookChapter } from './Book';
import { ChapterContent } from '../source/BookSourceContentService';

export const LOCAL_TXT_ORIGIN: string = 'local://txt';

interface DecodedText {
  text: string;
  encoding: string;
}

/** 本地 TXT 的系统选择、沙盒复制、目录解析与正文读取。 */
export class LocalBookService {
  private readonly context: common.UIAbilityContext;
  private readonly textCache: Map<string, string> = new Map<string, string>();
  private cachedCatalog: BookChapter[] | null = null;

  constructor(context: common.UIAbilityContext) {
    this.context = context;
  }

  static isLocalBook(book: Book): boolean {
    return book.origin === LOCAL_TXT_ORIGIN;
  }

  /** 返回 null 表示用户取消选择；成功时原文副本已经写入应用沙盒。 */
  async selectAndImportTxt(): Promise<Book | null> {
    const options = new picker.DocumentSelectOptions();
    options.maxSelectNumber = 1;
    options.fileSuffixFilters = ['.txt'];
    options.selectMode = picker.DocumentSelectMode.FILE;
    const documentPicker = new picker.DocumentViewPicker(this.context);
    const uris: string[] = await documentPicker.select(options);
    if (uris.length === 0) {
      return null;
    }
    const uri = uris[0];
    const file = await fileIo.open(uri, fileIo.OpenMode.READ_ONLY);
    let bytes: Uint8Array;
    try {
      const size = (await fileIo.stat(file.fd)).size;
      if (size === 0) throw new Error('TXT 文件为空');
      const buffer = new ArrayBuffer(size);
      if (await fileIo.read(file.fd, buffer) !== size) throw new Error('TXT 文件读取不完整');
      bytes = new Uint8Array(buffer);
    } finally {
      fileIo.closeSync(file);
    }
    return this.writeLocalTxt(this.getDisplayName(uri), bytes, this.decodeText(bytes).text);
  }

  /** Validate a downloaded TXT before writing its local copy. */
  async importDownloadedTxt(original: Book, bytes: Uint8Array): Promise<Book> {
    const text = this.decodeText(bytes).text;
    if (/[\u0000-\u0008\u000b\u000c\u000e-\u001f]/.test(text) ||
      /^\s*(?:<!doctype\s+html|<html\b|<\?xml)/i.test(text)) {
      throw new Error('下载内容不是可读的 TXT');
    }
    return this.writeLocalTxt(original.name, bytes, text, original);
  }

  /** Apply the same encoding validation as the local document picker. */
  async importBackupTxt(original: Book, bytes: Uint8Array): Promise<Book> {
    return this.writeLocalTxt(original.name, bytes, this.decodeText(bytes).text, original);
  }

  private async writeLocalTxt(displayName: string, bytes: Uint8Array, text: string, original?: Book): Promise<Book> {
    const directory = `${this.context.filesDir}/books`;
    if (!fileIo.accessSync(directory)) fileIo.mkdirSync(directory, true);
    const targetPath = `${directory}/${Date.now()}_${Math.floor(Math.random() * 1000000)}.txt`;
    const temporary = `${targetPath}.tmp`;
    try {
      const file = fileIo.openSync(temporary, fileIo.OpenMode.CREATE | fileIo.OpenMode.WRITE_ONLY | fileIo.OpenMode.TRUNC);
      try {
        const buffer = bytes.byteLength === bytes.buffer.byteLength ? bytes.buffer as ArrayBuffer :
          bytes.buffer.slice(bytes.byteOffset, bytes.byteOffset + bytes.byteLength) as ArrayBuffer;
        if (fileIo.writeSync(file.fd, buffer) !== bytes.byteLength) {
          throw new Error('TXT 沙盒写入不完整');
        }
        fileIo.fsyncSync(file.fd);
      } finally {
        fileIo.closeSync(file);
      }
      fileIo.renameSync(temporary, targetPath);
    } catch (error) {
      if (fileIo.accessSync(temporary)) fileIo.unlinkSync(temporary);
      throw error instanceof Error ? error : new Error('保存 TXT 失败');
    }
    const book = this.createLocalBook(displayName, targetPath);
    if (original !== undefined) {
      book.author = original.author || book.author;
      book.intro = original.intro;
    }
    this.cacheBookText(targetPath, text);
    if (original !== undefined) book.totalChapterNum = (await this.getChapterList(book)).length;
    return book;
  }

  async getChapterList(book: Book): Promise<BookChapter[]> {
    const text: string = this.readBookText(book);
    if (this.cachedCatalog === null) this.cachedCatalog = this.parseChapters(book, text);
    return this.cachedCatalog.map((chapter: BookChapter): BookChapter =>
      this.createChapter(book, chapter.title, chapter.index, chapter.start ?? 0, chapter.end ?? 0));
  }

  private parseChapters(book: Book, text: string): BookChapter[] {
    const chapters: BookChapter[] = [];
    const pattern = /^(第[0-9零一二三四五六七八九十百千万两]+[章节卷回集][^\n]{0,60}|Chapter\s+\d+[^\n]{0,60})$/gm;
    const matches: RegExpExecArray[] = [];
    let match: RegExpExecArray | null = pattern.exec(text);
    while (match !== null) {
      matches.push(match);
      match = pattern.exec(text);
    }

    if (matches.length === 0) {
      chapters.push(this.createChapter(book, '全文', 0, 0, text.length));
      return chapters;
    }

    const prefaceEnd: number = matches[0].index;
    if (text.substring(0, prefaceEnd).trim().length > 0) {
      chapters.push(this.createChapter(book, '正文开始', 0, 0, prefaceEnd));
    }
    for (let index = 0; index < matches.length; index++) {
      const current: RegExpExecArray = matches[index];
      const contentStart: number = current.index + current[0].length;
      const contentEnd: number = index + 1 < matches.length ? matches[index + 1].index : text.length;
      chapters.push(this.createChapter(book, current[0].trim(), chapters.length, contentStart, contentEnd));
    }
    return chapters;
  }

  async getChapterContent(book: Book, chapter: BookChapter): Promise<ChapterContent> {
    if (chapter.start === undefined || chapter.end === undefined) {
      throw new Error('本地章节缺少文本位置，请重新打开目录');
    }
    const text: string = this.readBookText(book);
    const content: string = text.substring(chapter.start, chapter.end).trim();
    if (content.length === 0) {
      throw new Error('本章没有可显示的正文');
    }
    return { title: chapter.title, text: content };
  }

  private readBookText(book: Book): string {
    if (!LocalBookService.isLocalBook(book)) {
      throw new Error('不是支持的本地 TXT 书籍');
    }
    const cached: string | undefined = this.textCache.get(book.bookUrl);
    if (cached !== undefined) {
      return cached;
    }
    const text: string = this.readTextFile(book.bookUrl);
    this.cacheBookText(book.bookUrl, text);
    return text;
  }

  private cacheBookText(path: string, text: string): void {
    this.textCache.clear();
    this.textCache.set(path, text);
    this.cachedCatalog = null;
  }

  private createChapter(book: Book, title: string, index: number, start: number, end: number): BookChapter {
    return {
      url: `${book.bookUrl}#chapter=${index}`,
      title: title,
      isVolume: false,
      baseUrl: book.bookUrl,
      bookUrl: book.bookUrl,
      index: index,
      isVip: false,
      isPay: false,
      start: start,
      end: end
    };
  }

  private createLocalBook(displayName: string, targetPath: string): Book {
    const now: number = Date.now();
    const name: string = displayName.replace(/\.txt$/i, '');
    return {
      bookUrl: targetPath,
      tocUrl: targetPath,
      origin: LOCAL_TXT_ORIGIN,
      originName: '本地书籍',
      name: name.length > 0 ? name : '未命名 TXT',
      author: '本地导入',
      type: 1,
      group: 0,
      latestChapterTime: now,
      lastCheckTime: 0,
      lastCheckCount: 0,
      totalChapterNum: 0,
      durChapterIndex: 0,
      durVolumeIndex: 0,
      chapterInVolumeIndex: 0,
      durChapterPos: 0,
      durChapterTime: 0,
      canUpdate: false,
      order: 0,
      originOrder: 0,
      syncTime: 0
    };
  }

  private getDisplayName(uri: string): string {
    const withoutQuery: string = uri.split('?')[0];
    const separator: number = withoutQuery.lastIndexOf('/');
    const rawName: string = separator >= 0 ? withoutQuery.substring(separator + 1) : withoutQuery;
    try {
      return decodeURIComponent(rawName);
    } catch (error) {
      return rawName;
    }
  }

  private readTextFile(path: string): string {
    let file: fileIo.File | null = null;
    try {
      file = fileIo.openSync(path, fileIo.OpenMode.READ_ONLY);
      const stat: fileIo.Stat = fileIo.statSync(file.fd);
      const buffer: ArrayBuffer = new ArrayBuffer(stat.size);
      fileIo.readSync(file.fd, buffer);
      return this.decodeText(new Uint8Array(buffer)).text;
    } catch (error) {
      const message: string = error instanceof Error ? error.message : String(error);
      throw new Error(`读取 TXT 失败：${message}`);
    } finally {
      if (file !== null) {
        fileIo.closeSync(file);
      }
    }
  }

  /** UTF-8 严格解码失败后回退 GB18030；GB18030 向下兼容常见 GBK 文件。 */
  private decodeText(bytes: Uint8Array): DecodedText {
    // UTF-16 不能直接按 GB18030 猜测，否则可能产生大量不可见字符而看似导入成功。
    if (bytes.length >= 2 && ((bytes[0] === 0xFF && bytes[1] === 0xFE) ||
      (bytes[0] === 0xFE && bytes[1] === 0xFF))) {
      throw new Error('暂不支持 UTF-16 TXT，请转换为 UTF-8 或 GBK 后重试');
    }
    try {
      return { text: this.decodeStrict(bytes, 'utf-8'), encoding: 'UTF-8' };
    } catch (utf8Error) {
      // 严格 UTF-8 失败才尝试中文编码，避免把正常 UTF-8 误识别为 GBK。
    }
    try {
      return { text: this.decodeStrict(bytes, 'gb18030'), encoding: 'GBK/GB18030' };
    } catch (gb18030Error) {
      throw new Error('无法识别 TXT 编码，目前仅支持 UTF-8、GBK 和 GB18030');
    }
  }

  /** fatal 阻止解码器静默替换错误字节；替换字符检查作为第二层保护。 */
  private decodeStrict(bytes: Uint8Array, encoding: string): string {
    const text: string = util.TextDecoder.create(encoding, { fatal: true }).decodeToString(bytes);
    if (text.indexOf('\uFFFD') >= 0) {
      throw new Error(`按 ${encoding} 解码时出现无效字符`);
    }
    const normalized: string = text.replace(/^\uFEFF/, '').replace(/\r\n/g, '\n').replace(/\r/g, '\n');
    if (normalized.trim().length === 0) {
      throw new Error('TXT 没有可读取的文字');
    }
    return normalized;
  }
}
