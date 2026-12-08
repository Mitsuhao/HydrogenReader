import { util } from '@kit.ArkTS';
import { fileIo } from '@kit.CoreFileKit';
import zlib from '@ohos.zlib';

export const MAX_ARCHIVE_BYTES: number = 64 * 1024 * 1024;

interface ThemeZipEntry {
  offset: number;
  packed: number;
  size: number;
  method: number;
  crc: number;
}

/** Reads only requested flat entries without extracting archive paths to disk. */
export class ReaderThemeArchive {
  private readonly buffer: ArrayBuffer;
  private readonly cacheDir: string;
  private readonly entries: Map<string, ThemeZipEntry> = new Map();

  constructor(buffer: ArrayBuffer, cacheDir: string, maxEntries: number = 16, nested: boolean = false,
    maxEntryBytes: number = 24 * 1024 * 1024) {
    this.cacheDir = cacheDir;
    this.buffer = buffer;
    const view = new DataView(buffer);
    const decoder = util.TextDecoder.create('utf-8', { fatal: true });
    let end: number = buffer.byteLength - 22;
    const minimum: number = Math.max(0, end - 65535);
    while (end >= minimum && (view.getUint32(end, true) !== 0x06054B50 ||
      end + 22 + view.getUint16(end + 20, true) !== buffer.byteLength)) end--;
    if (end < minimum || view.getUint32(end + 4, true) !== 0) throw new Error('阅读主题 ZIP 无效');
    const count: number = view.getUint16(end + 10, true);
    const base: number = view.getUint32(end + 16, true);
    if (count < 1 || count > maxEntries || count !== view.getUint16(end + 8, true) ||
      base + view.getUint32(end + 12, true) !== end) throw new Error('阅读主题 ZIP 目录无效');
    let cursor: number = base;
    let expandedBytes = 0;
    for (let i = 0; i < count; i++) {
      if (cursor + 46 > end || view.getUint32(cursor, true) !== 0x02014B50) throw new Error('阅读主题 ZIP 条目无效');
      const flags: number = view.getUint16(cursor + 8, true);
      const method: number = view.getUint16(cursor + 10, true);
      const crc: number = view.getUint32(cursor + 16, true);
      const packed: number = view.getUint32(cursor + 20, true);
      const size: number = view.getUint32(cursor + 24, true);
      const nameLength: number = view.getUint16(cursor + 28, true);
      const local: number = view.getUint32(cursor + 42, true);
      const next: number = cursor + 46 + nameLength + view.getUint16(cursor + 30, true) +
        view.getUint16(cursor + 32, true);
      if (nameLength < 1 || nameLength > 255 || next > end || (flags & ~0x080E) !== 0 ||
        (method !== 0 && method !== 8) || (method === 0 && packed !== size) ||
        local + 30 > base || view.getUint32(local, true) !== 0x04034B50 ||
        view.getUint16(local + 6, true) !== flags || view.getUint16(local + 8, true) !== method ||
        view.getUint16(local + 26, true) !== nameLength) throw new Error('阅读主题 ZIP 条目无效');
      const offset: number = local + 30 + nameLength + view.getUint16(local + 28, true);
      if (offset + packed > base) throw new Error('阅读主题 ZIP 条目超出范围');
      const name: string = decoder.decodeToString(new Uint8Array(buffer, cursor + 46, nameLength));
      const localName: string = decoder.decodeToString(new Uint8Array(buffer, local + 30, nameLength));
      const directory = nested && name.endsWith('/');
      const relative = directory ? name.slice(0, -1) : name;
      if (name !== localName || /[\\:\x00-\x1F]/.test(name) || (!nested && name.includes('/')) ||
        relative.split('/').some(segment => !segment || segment === '.' || segment === '..') || this.entries.has(name)) {
        throw new Error('ZIP 文件名无效或重复');
      }
      if (nested) {
        expandedBytes += size;
        if (size > maxEntryBytes || expandedBytes > MAX_ARCHIVE_BYTES || (directory && size !== 0)) {
          throw new Error('EPUB 解压大小超过限制');
        }
      }
      this.entries.set(name, { offset: offset, packed: packed, size: size, method: method, crc: crc });
      cursor = next;
    }
    if (cursor !== end) throw new Error('阅读主题 ZIP 目录长度无效');
  }

  fileNames(): string[] {
    return Array.from(this.entries.keys()).filter(name => !name.endsWith('/'));
  }

  async read(name: string, maxBytes: number, allowEmpty: boolean = false): Promise<ArrayBuffer | null> {
    const entry: ThemeZipEntry | undefined = this.entries.get(name);
    if (entry === undefined) return null;
    if ((!allowEmpty && entry.size === 0) || entry.size > maxBytes) throw new Error('阅读主题资源为空或过大');
    const input: ArrayBuffer = this.buffer.slice(entry.offset, entry.offset + entry.packed);
    const data: ArrayBuffer = entry.method === 0 ? input : await this.inflate(input, entry);
    const checksum = await zlib.createChecksum();
    if (((await checksum.crc32(0, data)) >>> 0) !== entry.crc) throw new Error('阅读主题 ZIP 校验失败');
    return data;
  }

  private async inflate(input: ArrayBuffer, entry: ThemeZipEntry): Promise<ArrayBuffer> {
    // Gzip and ZIP share raw DEFLATE payloads. Wrap this single entry with its CRC and size
    // so the native reader can stop at a fixed output limit without extracting archive paths.
    const wrapped = new Uint8Array(10 + input.byteLength + 8);
    wrapped.set([0x1F, 0x8B, 8, 0, 0, 0, 0, 0, 0, 255]);
    wrapped.set(new Uint8Array(input), 10);
    const trailer = new DataView(wrapped.buffer, 10 + input.byteLength);
    trailer.setUint32(0, entry.crc, true);
    trailer.setUint32(4, entry.size, true);
    const path: string = `${this.cacheDir}/reader_theme_${Date.now()}_${Math.floor(Math.random() * 1000000)}.gz`;
    try {
      const file: fileIo.File = await fileIo.open(path,
        fileIo.OpenMode.CREATE | fileIo.OpenMode.WRITE_ONLY | fileIo.OpenMode.TRUNC);
      try {
        if (await fileIo.write(file.fd, wrapped.buffer) !== wrapped.byteLength) throw new Error('ZIP 解压缓存写入不完整');
      } finally {
        fileIo.closeSync(file);
      }
      const zip: zlib.GZip = await zlib.createGZip();
      await zip.gzopen(path, 'rb');
      try {
        const output: ArrayBuffer = new ArrayBuffer(entry.size + 1);
        if (await zip.gzread(output) !== entry.size) throw new Error('ZIP 解压长度无效');
        return output.slice(0, entry.size);
      } finally {
        await zip.gzclose();
      }
    } finally {
      try {
        await fileIo.unlink(path);
      } catch (_) {
        // The temporary file may not have been created.
      }
    }
  }
}
