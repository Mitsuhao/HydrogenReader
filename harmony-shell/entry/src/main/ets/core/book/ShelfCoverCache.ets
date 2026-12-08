import { util } from '@kit.ArkTS';
import { fileIo } from '@kit.CoreFileKit';
import { cryptoFramework } from '@kit.CryptoArchitectureKit';
import { image } from '@kit.ImageKit';
import { SourceRequestCancellation } from '../source/SourceRequestCancellation';

export const SHELF_COVER_DOWNLOAD_LIMIT: number = 4 * 1024 * 1024;
const CACHE_BYTES: number = 64 * 1024 * 1024;
const CACHE_FILES: number = 768;
const THUMBNAIL_BYTES: number = 2 * 1024 * 1024;
const COVER_FILE: RegExp = /^[0-9a-f]{64}\.png$/;

interface ShelfCoverEntry {
  path: string;
  size: number;
  modified: number;
}

/** 书架与最近阅读共用的沙盒缩略图。不保存 URL 或请求头明文。 */
export class ShelfCoverCache {
  private static current: ShelfCoverCache | null = null;
  private readonly directory: string;
  private readonly entries: Map<string, number> = new Map<string, number>();
  private indexed: boolean = false;
  private bytes: number = 0;
  private pending: Promise<void> = Promise.resolve();

  constructor(cacheDir: string) {
    this.directory = `${cacheDir}/legado_shelf_covers_v1`;
  }

  static shared(cacheDir: string): ShelfCoverCache {
    const current = ShelfCoverCache.current;
    if (current !== null && current.directory === `${cacheDir}/legado_shelf_covers_v1`) return current;
    const next = new ShelfCoverCache(cacheDir);
    ShelfCoverCache.current = next;
    return next;
  }

  pathFor(origin: string, address: string): string {
    const digest = cryptoFramework.createMd('SHA256');
    digest.updateSync({ data: util.TextEncoder.create('utf-8').encodeInto(JSON.stringify([origin, address])) });
    let key: string = '';
    for (const byte of digest.digestSync().data) key += byte.toString(16).padStart(2, '0');
    return `${this.directory}/${key}.png`;
  }

  hit(path: string): boolean {
    try {
      if (!fileIo.accessSync(path)) return false;
      const size = this.entries.get(path);
      if (size !== undefined) {
        this.entries.delete(path);
        this.entries.set(path, size);
      }
      return true;
    } catch (_) {
      return false;
    }
  }

  discard(path: string): boolean {
    try {
      if (fileIo.accessSync(path)) fileIo.unlinkSync(path);
      const size = this.entries.get(path);
      if (size !== undefined) {
        this.entries.delete(path);
        this.bytes -= size;
      }
      return true;
    } catch (_) {
      return false;
    }
  }

  /** 只在首次写入时异步扫描，不阻塞书架的首次缓存读取。 */
  private async indexFiles(): Promise<void> {
    if (!fileIo.accessSync(this.directory)) {
      this.entries.clear();
      this.bytes = 0;
      this.indexed = false;
      await fileIo.mkdir(this.directory, true);
    }
    if (this.indexed) return;
    const entries: ShelfCoverEntry[] = [];
    for (const name of await fileIo.listFile(this.directory)) {
      const path = `${this.directory}/${name}`;
      if (name.endsWith('.tmp') && COVER_FILE.test(name.slice(0, -4))) {
        await fileIo.unlink(path).catch(() => {});
      } else if (COVER_FILE.test(name)) {
        try {
          const stat = await fileIo.stat(path);
          entries.push({ path: path, size: stat.size, modified: stat.mtime });
        } catch (_) { /* An evicted image need not be indexed. */ }
      }
    }
    entries.sort((left: ShelfCoverEntry, right: ShelfCoverEntry): number => left.modified - right.modified);
    for (const entry of entries) {
      if (!fileIo.accessSync(entry.path)) continue;
      this.entries.set(entry.path, entry.size);
      this.bytes += entry.size;
    }
    this.indexed = true;
  }

  async save(path: string, bitmap: image.PixelMap): Promise<void> {
    try {
      const data = await this.encode(bitmap);
      if (data.byteLength === 0 || data.byteLength > THUMBNAIL_BYTES) return;
      this.pending = this.pending.then(() => this.write(path, data)).catch(() => {});
      await this.pending;
    } catch (_) {
      // A failed cache write must not prevent displaying the already decoded cover.
    }
  }

  private async encode(bitmap: image.PixelMap): Promise<ArrayBuffer> {
    const packer = image.createImagePacker();
    try {
      return await packer.packing(bitmap, { format: 'image/png', quality: 100 });
    } finally {
      await packer.release().catch(() => {});
    }
  }

  private async write(path: string, data: ArrayBuffer): Promise<void> {
    await this.indexFiles();
    if (this.hit(path)) return;
    for (const victim of this.entries.keys()) {
      if (this.bytes + data.byteLength <= CACHE_BYTES && this.entries.size < CACHE_FILES) break;
      this.discard(victim);
    }
    if (this.bytes + data.byteLength > CACHE_BYTES || this.entries.size >= CACHE_FILES) return;
    const temporary = `${path}.tmp`;
    const file = await fileIo.open(temporary, fileIo.OpenMode.CREATE | fileIo.OpenMode.WRITE_ONLY | fileIo.OpenMode.TRUNC);
    try {
      try {
        if (await fileIo.write(file.fd, data) !== data.byteLength) return;
      } finally {
        await fileIo.close(file);
      }
      await fileIo.rename(temporary, path);
      this.entries.set(path, data.byteLength);
      this.bytes += data.byteLength;
    } finally {
      await fileIo.unlink(temporary).catch(() => {});
    }
  }
}

/** 限制解码尺寸，保证本地封面适合首屏同步加载。 */
export async function decodeShelfCover(data: number[], cancellation: SourceRequestCancellation): Promise<image.PixelMap> {
  cancellation.check();
  if (data.length === 0 || data.length > SHELF_COVER_DOWNLOAD_LIMIT) throw new Error('封面大小无效');
  const source = image.createImageSource(new Uint8Array(data).buffer);
  try {
    const size = (await source.getImageInfo()).size;
    cancellation.check();
    if (size.width < 1 || size.height < 1 || size.width * size.height > 64 * 1024 * 1024) {
      throw new Error('封面像素数超出范围');
    }
    const scale = Math.min(1, 480 / size.width, 720 / size.height);
    return await source.createPixelMap({ desiredSize: {
      width: Math.max(1, Math.floor(size.width * scale)), height: Math.max(1, Math.floor(size.height * scale))
    } });
  } finally {
    await source.release().catch(() => {});
  }
}
