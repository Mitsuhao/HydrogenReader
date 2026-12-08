import { common } from '@kit.AbilityKit';
import { preferences } from '@kit.ArkData';
import { fileIo, fileUri, picker } from '@kit.CoreFileKit';
import { image } from '@kit.ImageKit';

const STORE = 'legado_app_wallpaper';
const KEY = 'wallpaper';
const MAX_BYTES = 12 * 1024 * 1024;
const MAX_PIXELS = 12000000;
export const WALLPAPER_MAX_ZOOM = 3;

export interface WallpaperCrop {
  zoom: number;
  x: number;
  y: number;
}

export interface AppWallpaperConfig extends WallpaperCrop {
  asset: string;
  uri: string;
  width: number;
  height: number;
}

export interface WallpaperFrame {
  width: number;
  height: number;
  x: number;
  y: number;
}

export function normalizeWallpaperCrop(zoom: number, x: number, y: number): WallpaperCrop {
  return {
    zoom: Number.isFinite(zoom) ? Math.max(1, Math.min(WALLPAPER_MAX_ZOOM, zoom)) : 1,
    x: Number.isFinite(x) ? Math.max(-1, Math.min(1, x)) : 0,
    y: Number.isFinite(y) ? Math.max(-1, Math.min(1, y)) : 0
  };
}

export function emptyAppWallpaper(): AppWallpaperConfig {
  return { asset: '', uri: '', width: 0, height: 0, zoom: 1, x: 0, y: 0 };
}

/** Retains the relative crop as available excess space changes with the window aspect ratio. */
export function appWallpaperFrame(viewWidth: number, viewHeight: number, imageWidth: number, imageHeight: number,
  crop: WallpaperCrop): WallpaperFrame {
  if (viewWidth <= 0 || viewHeight <= 0 || imageWidth <= 0 || imageHeight <= 0) {
    return { width: 0, height: 0, x: 0, y: 0 };
  }
  const scale = Math.max(viewWidth / imageWidth, viewHeight / imageHeight) * crop.zoom;
  const width = Math.max(viewWidth, imageWidth * scale);
  const height = Math.max(viewHeight, imageHeight * scale);
  return { width: width, height: height, x: (viewWidth - width) * (1 - crop.x) / 2,
    y: (viewHeight - height) * (1 - crop.y) / 2 };
}

function isWallpaperAsset(asset: string): boolean {
  return /^wallpaper_\d+_\d+\.(?:jpe?g|png|webp)$/.test(asset);
}

export class AppWallpaperStore {
  private readonly context: common.UIAbilityContext;
  private readonly directory: string;

  constructor(context: common.UIAbilityContext) {
    this.context = context;
    this.directory = `${context.filesDir}/app_wallpaper`;
  }

  async load(): Promise<AppWallpaperConfig> {
    const store = await preferences.getPreferences(this.context, STORE);
    const saved = store.getSync(KEY, '') as string;
    if (!saved) return emptyAppWallpaper();
    try {
      const value = JSON.parse(saved) as AppWallpaperConfig;
      if (!value || !isWallpaperAsset(value.asset) || !Number.isInteger(value.width) ||
        !Number.isInteger(value.height) || value.width < 1 || value.height < 1 ||
        value.width * value.height > MAX_PIXELS) return emptyAppWallpaper();
      const path = `${this.directory}/${value.asset}`;
      if (!(await fileIo.access(path))) return emptyAppWallpaper();
      const crop = normalizeWallpaperCrop(value.zoom, value.x, value.y);
      return { asset: value.asset, uri: fileUri.getUriFromPath(path), width: value.width, height: value.height,
        zoom: crop.zoom, x: crop.x, y: crop.y };
    } catch (_) {
      return emptyAppWallpaper();
    }
  }

  async select(): Promise<AppWallpaperConfig | null> {
    const options = new picker.DocumentSelectOptions();
    options.maxSelectNumber = 1;
    options.selectMode = picker.DocumentSelectMode.FILE;
    options.fileSuffixFilters = ['.jpg', '.jpeg', '.png', '.webp'];
    const uris: string[] = await new picker.DocumentViewPicker(this.context).select(options);
    if (uris.length === 0) return null;
    const input = await fileIo.open(uris[0], fileIo.OpenMode.READ_ONLY);
    let asset = '';
    try {
      const size = (await fileIo.stat(input.fd)).size;
      if (size < 12 || size > MAX_BYTES) throw new Error('请选择 12 MB 以内的图片');
      const source = image.createImageSource(input.fd);
      let info: image.ImageInfo;
      try {
        info = await source.getImageInfo();
      } finally {
        await source.release();
      }
      const width = info.size.width;
      const height = info.size.height;
      if (width < 1 || height < 1 || width * height > MAX_PIXELS) {
        throw new Error('请选择不超过 1200 万像素的图片');
      }
      const mime = info.mimeType;
      const suffix = mime === 'image/jpeg' ? 'jpg' : mime === 'image/png' ? 'png' :
        mime === 'image/webp' ? 'webp' : '';
      if (!suffix) throw new Error('请选择 JPG、PNG 或 WebP 图片');
      if (!fileIo.accessSync(this.directory)) fileIo.mkdirSync(this.directory, true);
      asset = `wallpaper_${Date.now()}_${Math.floor(Math.random() * 100000000)}.${suffix}`;
      const path = `${this.directory}/${asset}`;
      await fileIo.copyFile(input.fd, path);
      return { asset: asset, uri: fileUri.getUriFromPath(path), width: width, height: height, zoom: 1, x: 0, y: 0 };
    } catch (error) {
      await this.discard(asset);
      throw new Error(error instanceof Error ? error.message : '无法读取图片');
    } finally {
      fileIo.closeSync(input);
    }
  }

  async backupImage(value: AppWallpaperConfig): Promise<ArrayBuffer | null> {
    if (!value.asset) return null;
    if (!isWallpaperAsset(value.asset)) throw new Error('备份壁纸标识无效');
    const file = await fileIo.open(`${this.directory}/${value.asset}`, fileIo.OpenMode.READ_ONLY);
    try {
      const size = (await fileIo.stat(file.fd)).size;
      if (size < 12 || size > MAX_BYTES) throw new Error('备份壁纸大小无效');
      const bytes = new ArrayBuffer(size);
      if (await fileIo.read(file.fd, bytes) !== size) throw new Error('备份壁纸读取不完整');
      return bytes;
    } finally {
      await fileIo.close(file);
    }
  }

  async stageBackupImage(bytes: ArrayBuffer, crop: WallpaperCrop): Promise<AppWallpaperConfig> {
    if (bytes.byteLength < 12 || bytes.byteLength > MAX_BYTES) throw new Error('备份壁纸大小无效');
    const source = image.createImageSource(bytes);
    let info: image.ImageInfo;
    try {
      info = await source.getImageInfo();
    } finally {
      await source.release();
    }
    const width = info.size.width;
    const height = info.size.height;
    const suffix = info.mimeType === 'image/jpeg' ? 'jpg' : info.mimeType === 'image/png' ? 'png' :
      info.mimeType === 'image/webp' ? 'webp' : '';
    if (!suffix || width < 1 || height < 1 || width * height > MAX_PIXELS) throw new Error('备份壁纸格式无效');
    if (!fileIo.accessSync(this.directory)) fileIo.mkdirSync(this.directory, true);
    const asset = `wallpaper_${Date.now()}_${Math.floor(Math.random() * 100000000)}.${suffix}`;
    const path = `${this.directory}/${asset}`;
    if (fileIo.accessSync(path)) throw new Error('备份壁纸名称冲突');
    const file = await fileIo.open(path, fileIo.OpenMode.WRITE_ONLY | fileIo.OpenMode.CREATE | fileIo.OpenMode.NOFOLLOW);
    try {
      try {
        if (await fileIo.write(file.fd, bytes) !== bytes.byteLength) throw new Error('备份壁纸写入不完整');
      } finally {
        await fileIo.close(file);
      }
    } catch (error) {
      await this.discard(asset);
      throw new Error(error instanceof Error ? error.message : '备份壁纸无法保存');
    }
    const position = normalizeWallpaperCrop(crop.zoom, crop.x, crop.y);
    return { asset: asset, uri: fileUri.getUriFromPath(path), width: width, height: height,
      zoom: position.zoom, x: position.x, y: position.y };
  }

  async save(value: AppWallpaperConfig, previousAsset: string): Promise<void> {
    const store = await preferences.getPreferences(this.context, STORE);
    const previous = store.getSync(KEY, '') as string;
    const crop = normalizeWallpaperCrop(value.zoom, value.x, value.y);
    const record: AppWallpaperConfig = { asset: value.asset, uri: '', width: value.width, height: value.height,
      zoom: crop.zoom, x: crop.x, y: crop.y };
    store.putSync(KEY, record.asset ? JSON.stringify(record) : '');
    try {
      await store.flush();
    } catch (error) {
      store.putSync(KEY, previous);
      throw new Error(error instanceof Error ? error.message : '无法保存背景图片');
    }
    if (previousAsset !== record.asset) await this.discard(previousAsset);
  }

  async discard(asset: string): Promise<void> {
    if (!isWallpaperAsset(asset)) return;
    try {
      await fileIo.unlink(`${this.directory}/${asset}`);
    } catch (_) { /* The file may already have been removed. */ }
  }
}
