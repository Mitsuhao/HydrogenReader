import { fileIo } from '@kit.CoreFileKit';

// The only HTTP origin visible to the reader. No request is released to the network.
export const EPUB_ORIGIN: string = 'https://legado-epub.invalid';
export const EPUB_READER: string = `${EPUB_ORIGIN}/reader/`;
const BOOK_PREFIX: string = `${EPUB_ORIGIN}/book/`;

export interface EpubTocEntry {
  title: string;
  spineIndex: number;
  url: string;
}

export interface EpubPage {
  url: string;
  fixed: boolean;
  direction: string;
}

export interface EpubResource {
  data: ArrayBuffer;
  mime: string;
}

export function epubResourceKey(address: string): string {
  if (!address.startsWith(BOOK_PREFIX)) return '';
  const encoded = address.substring(BOOK_PREFIX.length).split('#')[0].split('?')[0];
  try {
    const parts = encoded.split('/').map((part: string): string => decodeURIComponent(part));
    if (parts.some((part: string): boolean => !part || part === '.' || part === '..' || /[/\\\x00-\x1f\x7f#?]/.test(part))) return '';
    return parts.join('/');
  } catch (_) {
    return '';
  }
}

export function epubResourceUrl(key: string, fragment: string = ''): string {
  return BOOK_PREFIX + key.split('/').map((part: string): string => encodeURIComponent(part)).join('/') +
    (fragment ? '#' + encodeURIComponent(fragment) : '');
}

export function isEpubDocument(mime: string): boolean {
  return mime === 'application/xhtml+xml' || mime === 'text/html' || mime === 'image/svg+xml';
}

export function epubMime(path: string, declared: string = ''): string {
  const ext = path.substring(path.lastIndexOf('.') + 1).toLowerCase();
  switch (ext) {
    case 'xhtml': return 'application/xhtml+xml';
    case 'html': case 'htm': return declared === 'application/xhtml+xml' ? declared : 'text/html';
    case 'svg': return 'image/svg+xml';
    case 'css': return 'text/css';
    case 'jpg': case 'jpeg': return 'image/jpeg';
    case 'png': return 'image/png';
    case 'gif': return 'image/gif';
    case 'webp': return 'image/webp';
    case 'avif': return 'image/avif';
    case 'bmp': return 'image/bmp';
    case 'woff': return 'font/woff';
    case 'woff2': return 'font/woff2';
    case 'otf': return 'font/otf';
    case 'ttf': return 'font/ttf';
    default:
      return isEpubDocument(declared) || /^(?:font\/(?:ttf|otf|woff2?)|text\/css|image\/(?:png|jpeg|gif|webp|avif|bmp))$/.test(declared) ? declared : '';
  }
}

export function epubFileInRoot(root: string, key: string): string {
  if (!key || epubResourceKey(epubResourceUrl(key)) !== key) return '';
  try {
    if (fileIo.lstatSync(root).isSymbolicLink()) return '';
    let path = root;
    const parts = key.split('/');
    for (let i = 0; i < parts.length; i++) {
      path += '/' + parts[i];
      const stat = fileIo.lstatSync(path);
      if (stat.isSymbolicLink() || (i === parts.length - 1 ? !stat.isFile() : !stat.isDirectory())) return '';
    }
    return path;
  } catch (_) {
    return '';
  }
}

export class EpubPublication {
  readonly navigation: EpubTocEntry[];
  private readonly root: string;
  private readonly mimeTypes: Map<string, string>;
  private readonly formats: Map<string, boolean>;
  private readonly direction: string;
  private readonly fixed: boolean;

  constructor(root: string, types: Map<string, string>, formats: Map<string, boolean>, direction: string,
    fixed: boolean, navigation: EpubTocEntry[]) {
    this.root = root;
    this.mimeTypes = types;
    this.formats = formats;
    this.direction = direction;
    this.fixed = fixed;
    this.navigation = navigation;
  }

  page(address: string): EpubPage {
    const sep = address.indexOf('#');
    const path = sep < 0 ? address : address.substring(0, sep);
    const key = path.startsWith(this.root + '/') ? path.substring(this.root.length + 1) : '';
    const mime = this.mimeTypes.get(key) ?? '';
    if (!isEpubDocument(mime) || !epubFileInRoot(this.root, key)) throw new Error('EPUB 页面不存在或格式不受支持');
    return { url: epubResourceUrl(key, sep < 0 ? '' : address.substring(sep + 1)),
      fixed: this.formats.get(key) ?? (this.fixed || mime === 'image/svg+xml'), direction: this.direction };
  }

  matches(address: string, chapterUrl: string): boolean {
    const key = epubResourceKey(address);
    return key.length > 0 && `${this.root}/${key}` === chapterUrl.split('#')[0];
  }

  linkedChapter(address: string, chapterUrl: string): string {
    if (!this.matches(address, chapterUrl)) return '';
    const frag = address.indexOf('#');
    if (frag < 0) return chapterUrl.split('#')[0];
    try { return chapterUrl.split('#')[0] + '#' + decodeURIComponent(address.substring(frag + 1)); }
    catch (_) { return ''; }
  }

  resource(address: string): EpubResource | null {
    const key = epubResourceKey(address);
    const mime = this.mimeTypes.get(key) ?? epubMime(key);
    if (!mime) return null;
    const path = epubFileInRoot(this.root, key);
    if (!path) return null;
    let file: fileIo.File | null = null;
    try {
      file = fileIo.openSync(path, fileIo.OpenMode.READ_ONLY);
      const size = fileIo.statSync(file.fd).size;
      if (size <= 0 || size > 32 * 1024 * 1024) return null;
      const data = new ArrayBuffer(size);
      if (fileIo.readSync(file.fd, data) !== size) return null;
      return { data: data, mime: mime };
    } catch (_) {
      return null;
    } finally {
      if (file !== null) fileIo.closeSync(file);
    }
  }
}
