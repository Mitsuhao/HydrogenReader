import { common } from '@kit.AbilityKit';
import { fileIo, fileUri, picker } from '@kit.CoreFileKit';
import { util } from '@kit.ArkTS';
import { zlib } from '@kit.BasicServicesKit';
import { Book, BookChapter } from './Book';
import { ReaderThemeArchive } from './ReaderThemeArchive';
import { EpubPublication, EpubTocEntry, epubFileInRoot, epubMime, isEpubDocument } from './EpubPublication';
import { ChapterContent } from '../source/BookSourceContentService';

export const LOCAL_EPUB_ORIGIN: string = 'local://epub';

interface EpubManifestItem {
  id: string;
  href: string;
  mediaType: string;
  properties: string;
}

interface EpubPackage {
  opfPath: string;
  title: string;
  author: string;
  manifest: Map<string, EpubManifestItem>;
  spine: string[];
  layouts: Map<string, boolean>;
  fixed: boolean;
  direction: string;
  coverId: string;
  tocId: string;
}

interface EpubNavigationEntry {
  href: string;
  title: string;
}

/** 未加密 EPUB 的选择、沙盒解压、目录解析与 XHTML 正文读取。 */
export class LocalEpubService {
  private readonly context: common.UIAbilityContext;

  constructor(context: common.UIAbilityContext) {
    this.context = context;
  }

  static isEpubBook(book: Book): boolean {
    return book.origin === LOCAL_EPUB_ORIGIN;
  }

  /** 返回 null 表示取消；只有解压、元数据和目录都成功后才返回可入架书籍。 */
  async selectAndImportEpub(): Promise<Book | null> {
    const options = new picker.DocumentSelectOptions();
    options.maxSelectNumber = 1;
    options.fileSuffixFilters = ['.epub'];
    options.selectMode = picker.DocumentSelectMode.FILE;
    const documentPicker = new picker.DocumentViewPicker(this.context);
    const uris: string[] = await documentPicker.select(options);
    if (uris.length === 0) {
      return null;
    }

    const displayName: string = this.getDisplayName(uris[0]);
    const identifier: string = `${Date.now()}_${Math.floor(Math.random() * 1000000)}`;
    const bookDirectory: string = `${this.context.filesDir}/books/epub_${identifier}`;
    const extractedDirectory: string = `${bookDirectory}/extracted`;
    fileIo.mkdirSync(extractedDirectory, true);
    // zlib.decompressFile 要求输入扩展名为 .zip；EPUB 本身就是 ZIP 容器，字节不变。
    const packagePath: string = `${bookDirectory}/package.zip`;
    try {
      this.copyDocument(uris[0], packagePath);
      try {
        await zlib.decompressFile(packagePath, extractedDirectory);
      } catch (error) {
        const message = error instanceof Error ? error.message : String(error);
        throw new Error(`EPUB 解压失败，文件可能损坏或不是标准 EPUB：${message}`);
      }
      return await this.openExtractedEpub(displayName, packagePath, extractedDirectory);
    } catch (error) {
      try { fileIo.rmdirSync(bookDirectory); } catch (_) {}
      throw error instanceof Error ? error : new Error('EPUB 无法导入');
    }
  }

  async importDownloadedEpub(source: Book, bytes: Uint8Array): Promise<Book> {
    const buffer: ArrayBuffer = bytes.buffer.slice(bytes.byteOffset, bytes.byteOffset + bytes.byteLength) as ArrayBuffer;
    const archive = new ReaderThemeArchive(buffer, this.context.cacheDir, 4096, true);
    const entries = archive.fileNames();
    if (!entries.includes('mimetype') || !entries.includes('META-INF/container.xml') ||
      entries.includes('META-INF/encryption.xml')) {
      throw new Error('EPUB 缺少必要文件或包含加密内容');
    }
    const identifier = `${Date.now()}_${Math.floor(Math.random() * 1000000)}`;
    const directory = `${this.context.filesDir}/books/epub_${identifier}`;
    const extracted = `${directory}/extracted`;
    const packagePath = `${directory}/package.zip`;
    if (fileIo.accessSync(directory)) throw new Error('EPUB 目录已存在，请重试');
    fileIo.mkdirSync(extracted, true);
    try {
      for (const name of entries) {
        const data = await archive.read(name, 24 * 1024 * 1024, true);
        if (data === null) throw new Error('EPUB 条目缺失');
        const destination = `${extracted}/${name}`;
        const parent = this.directoryOf(destination);
        if (!fileIo.accessSync(parent)) fileIo.mkdirSync(parent, true);
        await this.writeDownloadedFile(destination, data);
      }
      await this.writeDownloadedFile(packagePath, buffer);
      return await this.openExtractedEpub(source.name, packagePath, extracted);
    } catch (error) {
      try { fileIo.rmdirSync(directory); } catch (_) {}
      throw error instanceof Error ? error : new Error('下载的 EPUB 无法导入');
    }
  }

  private async writeDownloadedFile(path: string, data: ArrayBuffer): Promise<void> {
    const file = await fileIo.open(path, fileIo.OpenMode.CREATE | fileIo.OpenMode.WRITE_ONLY | fileIo.OpenMode.TRUNC);
    try {
      if (await fileIo.write(file.fd, data) !== data.byteLength) throw new Error('EPUB 写入不完整');
    } finally {
      fileIo.closeSync(file);
    }
  }

  private async openExtractedEpub(displayName: string, packagePath: string, extractedDirectory: string): Promise<Book> {
    const mimePath: string = `${extractedDirectory}/mimetype`;
    if (!fileIo.accessSync(mimePath) || this.readUtf8File(mimePath).trim() !== 'application/epub+zip') {
      throw new Error('EPUB 缺少有效的 mimetype 文件');
    }
    const encryptionPath: string = `${extractedDirectory}/META-INF/encryption.xml`;
    if (fileIo.accessSync(encryptionPath)) {
      throw new Error('检测到加密内容，本阶段仅支持未加密、无 DRM 的 EPUB');
    }

    const containerPath: string = `${extractedDirectory}/META-INF/container.xml`;
    if (!fileIo.accessSync(containerPath)) {
      throw new Error('EPUB 缺少 META-INF/container.xml');
    }
    const containerXml: string = this.readUtf8File(containerPath);
    const rootFileTag: string = this.firstTag(containerXml, 'rootfile');
    const rootFile: string = this.getAttribute(rootFileTag, 'full-path');
    if (rootFile.length === 0) {
      throw new Error('container.xml 中没有 OPF rootfile');
    }
    const opfPath: string = this.resolveResource(extractedDirectory, rootFile).split('#')[0];
    this.assertBookPath(opfPath);
    if (!this.safeBookFile(extractedDirectory, opfPath)) {
      throw new Error('EPUB 的 OPF 文件不存在');
    }

    const book: Book = this.createLocalBook(displayName, packagePath, opfPath);
    const chapters: BookChapter[] = await this.getChapterList(book);
    book.totalChapterNum = chapters.length;
    return book;
  }

  /** 从已导入的 EPUB 读取封面声明，旧书架条目也可直接使用。 */
  coverImage(book: Book): string {
    if (!LocalEpubService.isEpubBook(book)) return '';
    const directory = this.directoryOf(book.bookUrl);
    const extraction = `${directory}/extracted/`;
    if (!/^epub_\d+_\d+$/.test(directory.substring(directory.lastIndexOf('/') + 1)) ||
      directory !== `${this.context.filesDir}/books/${directory.substring(directory.lastIndexOf('/') + 1)}` ||
      !book.tocUrl.startsWith(extraction)) return '';
    try {
      const publication = this.readPackage(book.tocUrl);
      const declared = Array.from(publication.manifest.values()).find((item) =>
        item.properties.split(/\s+/).includes('cover-image'));
      const legacy = publication.manifest.get(publication.coverId);
      for (const item of [declared, legacy]) {
        if (item === undefined || !/^image\/(?:jpeg|png|gif|webp|bmp)$/i.test(item.mediaType)) continue;
        const path = this.resolveResource(this.directoryOf(book.tocUrl), item.href).split('#')[0];
        if (this.safeBookFile(extraction.slice(0, -1), path)) return fileUri.getUriFromPath(path);
      }
    } catch (_) {
      // Missing or malformed cover metadata must not affect the book or its reading progress.
    }
    return '';
  }

  /** 以 OPF spine 为阅读顺序，标题优先使用 EPUB 3 nav，其次使用 EPUB 2 NCX。 */
  async getChapterList(book: Book): Promise<BookChapter[]> {
    if (!LocalEpubService.isEpubBook(book)) {
      throw new Error('不是支持的本地 EPUB 书籍');
    }
    const root = this.extractionRoot(book);
    const epubPackage: EpubPackage = this.readPackage(book.tocUrl);
    const titles: Map<string, string> = this.readNavigationTitles(epubPackage, root);
    const fileTitles: Map<string, string> = new Map<string, string>();
    titles.forEach((title: string, address: string) => {
      const path = address.split('#')[0];
      if (!fileTitles.has(path)) fileTitles.set(path, title);
    });
    const chapters: BookChapter[] = [];
    for (let index = 0; index < epubPackage.spine.length; index++) {
      const idref: string = epubPackage.spine[index];
      const item: EpubManifestItem | undefined = epubPackage.manifest.get(idref);
      if (item === undefined || !isEpubDocument(epubMime(item.href, item.mediaType))) {
        continue;
      }
      const resourceUrl: string = this.tryResolveResource(this.directoryOf(epubPackage.opfPath), item.href);
      const resourcePath: string = resourceUrl.split('#')[0];
      if (!this.safeBookFile(root, resourcePath)) {
        continue;
      }
      const exactTitle: string | undefined = titles.get(resourceUrl);
      const fileTitle: string | undefined = fileTitles.get(resourcePath);
      const title: string = exactTitle !== undefined ? exactTitle :
        fileTitle !== undefined ? fileTitle : this.fallbackChapterTitle(item.href, chapters.length);
      chapters.push(this.createChapter(book, title, chapters.length, resourceUrl));
    }

    // 少数 EPUB 没有有效 spine 时仍尝试导航文件，避免完全无法阅读。
    if (chapters.length === 0 && titles.size > 0) {
      titles.forEach((title: string, resourceUrl: string) => {
        const resourcePath: string = resourceUrl.split('#')[0];
        if (isEpubDocument(epubMime(resourcePath)) && this.safeBookFile(root, resourcePath) &&
          !chapters.some((chapter: BookChapter): boolean => chapter.url.split('#')[0] === resourcePath)) {
          chapters.push(this.createChapter(book, title, chapters.length, resourceUrl));
        }
      });
    }
    if (chapters.length === 0) {
      throw new Error('EPUB 没有可读取的 XHTML 或 SVG 章节');
    }
    return chapters;
  }

  openPublication(book: Book, chapters: BookChapter[]): EpubPublication {
    const root = this.extractionRoot(book);
    const pkg = this.readPackage(book.tocUrl);
    const base = this.directoryOf(pkg.opfPath);
    const types = new Map<string, string>();
    const layouts = new Map<string, boolean>();
    pkg.manifest.forEach((item: EpubManifestItem) => {
      const path = this.tryResolveResource(base, item.href).split('#')[0];
      if (!path.startsWith(root + '/')) return;
      const key = path.substring(root.length + 1);
      const mime = epubMime(key, item.mediaType);
      if (mime) types.set(key, mime);
      const fixed = pkg.layouts.get(item.id);
      if (fixed !== undefined) layouts.set(key, fixed);
    });
    const indices = new Map<string, number>();
    chapters.forEach((chapter: BookChapter) => {
      const path = chapter.url.split('#')[0];
      if (!indices.has(path)) indices.set(path, chapter.index);
      if (!path.startsWith(root + '/')) return;
      const key = path.substring(root.length + 1);
      if (!types.has(key)) types.set(key, epubMime(key));
    });
    const toc: EpubTocEntry[] = [];
    this.readNavigationTitles(pkg, root).forEach((title: string, url: string) => {
      const index = indices.get(url.split('#')[0]);
      if (index !== undefined) toc.push({ title: title, spineIndex: index, url: url });
    });
    return new EpubPublication(root, types, layouts, pkg.direction, pkg.fixed, toc);
  }

  private extractionRoot(book: Book): string {
    const directory = this.directoryOf(book.bookUrl);
    const name = directory.substring(directory.lastIndexOf('/') + 1);
    const root = `${directory}/extracted`;
    if (!LocalEpubService.isEpubBook(book) || !/^epub_\d+_\d+$/.test(name) ||
      directory !== `${this.context.filesDir}/books/${name}` || book.bookUrl !== `${directory}/package.zip` ||
      !this.safeBookFile(root, book.tocUrl) || fileIo.lstatSync(directory).isSymbolicLink() ||
      fileIo.lstatSync(`${this.context.filesDir}/books`).isSymbolicLink()) {
      throw new Error('EPUB 书包目录不可用，请重新导入');
    }
    return root;
  }

  private safeBookFile(root: string, path: string): boolean {
    return path.startsWith(root + '/') && !!epubFileInRoot(root, path.substring(root.length + 1));
  }

  async getChapterContent(book: Book, chapter: BookChapter): Promise<ChapterContent> {
    if (!LocalEpubService.isEpubBook(book)) {
      throw new Error('不是支持的本地 EPUB 书籍');
    }
    const resourcePath: string = chapter.url.split('#')[0];
    if (!this.safeBookFile(this.extractionRoot(book), resourcePath)) {
      throw new Error('EPUB 章节文件不存在，请重新导入书籍');
    }
    const html: string = this.readUtf8File(resourcePath);
    const text: string = this.xhtmlToText(html);
    if (text.length === 0) {
      throw new Error('本章没有可显示的文字；图片型或固定版式章节暂未支持');
    }
    return { title: chapter.title, text: text };
  }

  private readPackage(opfPath: string): EpubPackage {
    this.assertBookPath(opfPath);
    const opf: string = this.readUtf8File(opfPath);
    const manifest: Map<string, EpubManifestItem> = new Map<string, EpubManifestItem>();
    const itemTags: string[] = this.allTags(opf, 'item');
    for (let index = 0; index < itemTags.length; index++) {
      const tag: string = itemTags[index];
      const id: string = this.getAttribute(tag, 'id');
      const href: string = this.getAttribute(tag, 'href');
      if (id.length > 0 && href.length > 0) {
        manifest.set(id, {
          id: id,
          href: this.decodeEntities(href),
          mediaType: this.getAttribute(tag, 'media-type'),
          properties: this.getAttribute(tag, 'properties')
        });
      }
    }

    const spine: string[] = [];
    const layouts = new Map<string, boolean>();
    const itemRefTags: string[] = this.allTags(opf, 'itemref');
    for (let index = 0; index < itemRefTags.length; index++) {
      const idref: string = this.getAttribute(itemRefTags[index], 'idref');
      if (idref.length > 0) {
        spine.push(idref);
        const properties = this.getAttribute(itemRefTags[index], 'properties').split(/\s+/);
        if (properties.includes('rendition:layout-pre-paginated')) layouts.set(idref, true);
        else if (properties.includes('rendition:layout-reflowable')) layouts.set(idref, false);
      }
    }
    const spineTag: string = this.firstTag(opf, 'spine');
    let fixed = false;
    // Only unrefined metadata applies to the whole package; itemref properties override it.
    const rendition = /<(?:[\w.-]+:)?meta\b([^>]*)>([^<]*)<\/(?:[\w.-]+:)?meta\s*>/gi;
    let setting = rendition.exec(opf);
    while (setting !== null) {
      const attrs = setting[1];
      if (!attrs.trim().endsWith('/') && this.getAttribute(attrs, 'property') === 'rendition:layout' && !this.getAttribute(attrs, 'refines')) {
        fixed = setting[2].trim() === 'pre-paginated';
        break;
      }
      setting = rendition.exec(opf);
    }
    const title: string = this.firstElementText(opf, 'title');
    const author: string = this.firstElementText(opf, 'creator');
    if (manifest.size === 0) {
      throw new Error('OPF manifest 为空或格式不受支持');
    }
    const coverTag = this.allTags(opf, 'meta').find((tag) => this.getAttribute(tag, 'name').toLowerCase() === 'cover');
    return {
      opfPath: opfPath,
      coverId: this.getAttribute(coverTag ?? '', 'content'),
      title: title,
      author: author.length > 0 ? author : '未知作者',
      manifest: manifest,
      spine: spine,
      layouts: layouts,
      fixed: fixed,
      direction: this.getAttribute(spineTag, 'page-progression-direction'),
      tocId: this.getAttribute(spineTag, 'toc')
    };
  }

  private readNavigationTitles(epubPackage: EpubPackage, root: string): Map<string, string> {
    const titles: Map<string, string> = new Map<string, string>();
    let navItem: EpubManifestItem | null = null;
    let ncxItem: EpubManifestItem | null = null;
    epubPackage.manifest.forEach((item: EpubManifestItem) => {
      const properties: string[] = item.properties.split(/\s+/);
      if (properties.indexOf('nav') >= 0) {
        navItem = item;
      }
      if (item.mediaType === 'application/x-dtbncx+xml' || item.id === epubPackage.tocId) {
        ncxItem = item;
      }
    });

    if (navItem !== null) {
      const item: EpubManifestItem = navItem;
      const navPath: string = this.tryResolveResource(this.directoryOf(epubPackage.opfPath), item.href).split('#')[0];
      if (this.safeBookFile(root, navPath)) {
        const entries: EpubNavigationEntry[] = this.parseNav(this.readUtf8File(navPath));
        this.addNavigationTitles(titles, entries, this.directoryOf(navPath), root);
      }
    }
    if (titles.size === 0 && ncxItem !== null) {
      const item: EpubManifestItem = ncxItem;
      const ncxPath: string = this.tryResolveResource(this.directoryOf(epubPackage.opfPath), item.href).split('#')[0];
      if (this.safeBookFile(root, ncxPath)) {
        const entries: EpubNavigationEntry[] = this.parseNcx(this.readUtf8File(ncxPath));
        this.addNavigationTitles(titles, entries, this.directoryOf(ncxPath), root);
      }
    }
    return titles;
  }

  private addNavigationTitles(titles: Map<string, string>, entries: EpubNavigationEntry[], baseDirectory: string, root: string): void {
    for (let index = 0; index < entries.length; index++) {
      const entry: EpubNavigationEntry = entries[index];
      if (entry.href.length === 0 || entry.title.length === 0) {
        continue;
      }
      const resourceUrl = this.tryResolveResource(baseDirectory, entry.href);
      if (!this.safeBookFile(root, resourceUrl.split('#')[0])) continue;
      if (!titles.has(resourceUrl)) titles.set(resourceUrl, entry.title);
    }
  }

  /** 提取 EPUB 3 toc nav；没有明确 toc 标记时使用第一个 nav。 */
  private parseNav(html: string): EpubNavigationEntry[] {
    const navBlocks: string[] = [];
    const pattern = /<(?:[A-Za-z_][\w.-]*:)?nav\b[^>]*>[\s\S]*?<\/(?:[A-Za-z_][\w.-]*:)?nav\s*>/gi;
    let match: RegExpExecArray | null = pattern.exec(html);
    let firstNav: string = '';
    while (match !== null) {
      if (firstNav.length === 0) {
        firstNav = match[0];
      }
      const openTag: string = match[0].substring(0, match[0].indexOf('>') + 1);
      const navType: string = this.getAttribute(openTag, 'epub:type');
      if (navType.split(/\s+/).indexOf('toc') >= 0) {
        navBlocks.push(match[0]);
      }
      match = pattern.exec(html);
    }
    const source: string = navBlocks.length > 0 ? navBlocks[0] : firstNav;
    if (source.length === 0) {
      return [];
    }
    const entries: EpubNavigationEntry[] = [];
    const anchorPattern = /<(?:[A-Za-z_][\w.-]*:)?a\b[^>]*>[\s\S]*?<\/(?:[A-Za-z_][\w.-]*:)?a\s*>/gi;
    let anchor: RegExpExecArray | null = anchorPattern.exec(source);
    while (anchor !== null) {
      const block: string = anchor[0];
      const openEnd: number = block.indexOf('>');
      const openTag: string = block.substring(0, openEnd + 1);
      const closeStart: number = block.lastIndexOf('</');
      const inner: string = block.substring(openEnd + 1, closeStart);
      entries.push({
        href: this.decodeEntities(this.getAttribute(openTag, 'href')),
        title: this.xhtmlToText(inner).replace(/\s+/g, ' ').trim()
      });
      anchor = anchorPattern.exec(source);
    }
    return entries;
  }

  /** NCX 的嵌套 navPoint 会按文档出现顺序展开。 */
  private parseNcx(ncx: string): EpubNavigationEntry[] {
    const entries: EpubNavigationEntry[] = [];
    const pattern = /<(?:[A-Za-z_][\w.-]*:)?navPoint\b[^>]*>[\s\S]*?<(?:[A-Za-z_][\w.-]*:)?content\b[^>]*>/gi;
    let match: RegExpExecArray | null = pattern.exec(ncx);
    while (match !== null) {
      const block: string = match[0];
      const contentTag: string = this.firstTag(block, 'content');
      entries.push({
        href: this.decodeEntities(this.getAttribute(contentTag, 'src')),
        title: this.firstElementText(block, 'text').replace(/\s+/g, ' ').trim()
      });
      match = pattern.exec(ncx);
    }
    return entries;
  }

  private createLocalBook(displayName: string, packagePath: string, opfPath: string): Book {
    const epubPackage: EpubPackage = this.readPackage(opfPath);
    const fallbackName: string = displayName.replace(/\.epub$/i, '');
    const now: number = Date.now();
    return {
      bookUrl: packagePath,
      tocUrl: opfPath,
      origin: LOCAL_EPUB_ORIGIN,
      originName: '本地 EPUB',
      name: epubPackage.title.length > 0 ? epubPackage.title :
        fallbackName.length > 0 ? fallbackName : '未命名 EPUB',
      author: epubPackage.author,
      charset: 'UTF-8',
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

  private createChapter(book: Book, title: string, index: number, resourceUrl: string): BookChapter {
    return {
      url: resourceUrl,
      title: title,
      isVolume: false,
      baseUrl: book.tocUrl,
      bookUrl: book.bookUrl,
      index: index,
      isVip: false,
      isPay: false
    };
  }

  private fallbackChapterTitle(href: string, index: number): string {
    const path: string = href.split('#')[0];
    const separator: number = path.lastIndexOf('/');
    const fileName: string = separator >= 0 ? path.substring(separator + 1) : path;
    const title: string = fileName.replace(/\.(xhtml|html|htm)$/i, '').replace(/[_-]+/g, ' ').trim();
    return title.length > 0 ? title : `第 ${index + 1} 节`;
  }

  /** 将常见 XHTML 标签转换为 ArkUI Text 可显示的纯文本，并保留段落。 */
  private xhtmlToText(html: string): string {
    let text: string = html.replace(/<!--[\s\S]*?-->/g, '')
      .replace(/<(?:script|style|head|svg)\b[^>]*>[\s\S]*?<\/(?:script|style|head|svg)\s*>/gi, '')
      .replace(/<(?:br|hr)\b[^>]*\/?>/gi, '\n')
      .replace(/<\/(?:p|div|section|article|h[1-6]|li|tr|blockquote|pre)\s*>/gi, '\n')
      .replace(/<(?:p|div|section|article|h[1-6]|li|tr|blockquote|pre)\b[^>]*>/gi, '\n')
      .replace(/<[^>]+>/g, '');
    text = this.decodeEntities(text)
      .split('\n')
      .map((line: string) => line.replace(/[\t \u00A0]+/g, ' ').trim())
      .join('\n')
      .replace(/\n{3,}/g, '\n\n')
      .trim();
    return text;
  }

  private decodeEntities(text: string): string {
    const named: Map<string, string> = new Map<string, string>([
      ['amp', '&'], ['lt', '<'], ['gt', '>'], ['quot', '"'], ['apos', "'"],
      ['nbsp', ' '], ['ensp', ' '], ['emsp', ' '], ['ndash', '–'], ['mdash', '—']
    ]);
    return text.replace(/&(#x[0-9a-f]+|#X[0-9a-f]+|#[0-9]+|[a-zA-Z]+);/g,
      (whole: string, entity: string): string => {
        if (entity.startsWith('#x') || entity.startsWith('#X')) {
          const codePoint: number = parseInt(entity.substring(2), 16);
          return Number.isFinite(codePoint) && codePoint >= 0 && codePoint <= 0x10FFFF ?
            String.fromCodePoint(codePoint) : whole;
        }
        if (entity.startsWith('#')) {
          const codePoint: number = parseInt(entity.substring(1), 10);
          return Number.isFinite(codePoint) && codePoint >= 0 && codePoint <= 0x10FFFF ?
            String.fromCodePoint(codePoint) : whole;
        }
        const decoded: string | undefined = named.get(entity);
        return decoded !== undefined ? decoded : whole;
      });
  }

  private firstElementText(xmlText: string, localName: string): string {
    const expression = new RegExp(`<(?:[A-Za-z_][\\w.-]*:)?${localName}\\b[^>]*>([\\s\\S]*?)<\\/(?:[A-Za-z_][\\w.-]*:)?${localName}\\s*>`, 'i');
    const match: RegExpExecArray | null = expression.exec(xmlText);
    return match !== null ? this.decodeEntities(match[1].replace(/<[^>]+>/g, '')).trim() : '';
  }

  private firstTag(xmlText: string, localName: string): string {
    const expression = new RegExp(`<(?:[A-Za-z_][\\w.-]*:)?${localName}\\b[^>]*>`, 'i');
    const match: RegExpExecArray | null = expression.exec(xmlText);
    return match !== null ? match[0] : '';
  }

  private allTags(xmlText: string, localName: string): string[] {
    const tags: string[] = [];
    const expression = new RegExp(`<(?:[A-Za-z_][\\w.-]*:)?${localName}\\b[^>]*>`, 'gi');
    let match: RegExpExecArray | null = expression.exec(xmlText);
    while (match !== null) {
      tags.push(match[0]);
      match = expression.exec(xmlText);
    }
    return tags;
  }

  private getAttribute(tag: string, name: string): string {
    if (tag.length === 0) {
      return '';
    }
    const expression = new RegExp(`(?:^|\\s)${name}\\s*=\\s*["']([^"']*)["']`, 'i');
    const match: RegExpExecArray | null = expression.exec(tag);
    return match !== null ? match[1].trim() : '';
  }

  private tryResolveResource(baseDirectory: string, href: string): string {
    try { return this.resolveResource(baseDirectory, href); } catch (_) { return ''; }
  }

  /** 解析 EPUB 相对路径并保留 #fragment，禁止绝对路径和越出沙盒书籍目录。 */
  private resolveResource(baseDirectory: string, href: string): string {
    const hashIndex = href.indexOf('#');
    const rawPath = (hashIndex < 0 ? href : href.substring(0, hashIndex)).split('?')[0];
    const pathPart = rawPath.split('/').map((part: string): string => {
      const decoded = this.safeDecode(part);
      if (/[\\/\x00-\x1f#?]/.test(decoded)) throw new Error('无效 EPUB 资源路径');
      return decoded;
    }).join('/');
    if (pathPart.startsWith('/') || /^[a-z][a-z0-9+.-]*:/i.test(pathPart)) {
      throw new Error('EPUB 包含不支持的绝对资源路径');
    }
    const fragment = hashIndex < 0 ? '' : '#' + this.safeDecode(href.substring(hashIndex + 1));
    const parts: string[] = `${baseDirectory}/${pathPart}`.split('/');
    const normalized: string[] = [];
    for (let index = 0; index < parts.length; index++) {
      const part: string = parts[index];
      if (part.length === 0 && index > 0 || part === '.') {
        continue;
      }
      if (part === '..') {
        if (normalized.length > 1) {
          normalized.pop();
        }
        continue;
      }
      normalized.push(part);
    }
    const result: string = `${normalized.join('/')}${fragment}`;
    this.assertBookPath(result.split('#')[0]);
    return result;
  }

  private directoryOf(path: string): string {
    const separator: number = path.lastIndexOf('/');
    return separator > 0 ? path.substring(0, separator) : path;
  }

  private assertBookPath(path: string): void {
    const booksRoot: string = `${this.context.filesDir}/books/`;
    if (!path.startsWith(booksRoot) || path.includes('/../') || path.includes('/./')) {
      throw new Error('EPUB 资源路径越出应用书籍沙盒');
    }
  }

  private safeDecode(value: string): string {
    try {
      return decodeURIComponent(value);
    } catch (error) {
      return value;
    }
  }

  private getDisplayName(uri: string): string {
    const withoutQuery: string = uri.split('?')[0];
    const separator: number = withoutQuery.lastIndexOf('/');
    const rawName: string = separator >= 0 ? withoutQuery.substring(separator + 1) : withoutQuery;
    return this.safeDecode(rawName);
  }

  private copyDocument(uri: string, targetPath: string): void {
    let sourceFile: fileIo.File | null = null;
    let targetFile: fileIo.File | null = null;
    try {
      sourceFile = fileIo.openSync(uri, fileIo.OpenMode.READ_ONLY);
      const stat: fileIo.Stat = fileIo.statSync(sourceFile.fd);
      if (stat.size === 0) {
        throw new Error('EPUB 文件为空');
      }
      const buffer: ArrayBuffer = new ArrayBuffer(stat.size);
      fileIo.readSync(sourceFile.fd, buffer);
      targetFile = fileIo.openSync(targetPath,
        fileIo.OpenMode.READ_WRITE | fileIo.OpenMode.CREATE | fileIo.OpenMode.TRUNC);
      const written: number = fileIo.writeSync(targetFile.fd, buffer);
      if (written !== stat.size) {
        throw new Error(`沙盒写入不完整：${written}/${stat.size} 字节`);
      }
    } catch (error) {
      const message: string = error instanceof Error ? error.message : String(error);
      throw new Error(`导入 EPUB 到沙盒失败：${message}`);
    } finally {
      if (sourceFile !== null) {
        fileIo.closeSync(sourceFile);
      }
      if (targetFile !== null) {
        fileIo.closeSync(targetFile);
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
      const text: string = util.TextDecoder.create('utf-8', { fatal: true })
        .decodeToString(new Uint8Array(buffer)).replace(/^\uFEFF/, '');
      if (text.indexOf('\uFFFD') >= 0) {
        throw new Error('包含无效 UTF-8 字符');
      }
      return text;
    } catch (error) {
      const message: string = error instanceof Error ? error.message : String(error);
      throw new Error(`读取 EPUB UTF-8 资源失败：${message}`);
    } finally {
      if (file !== null) {
        fileIo.closeSync(file);
      }
    }
  }
}
