import { common } from '@kit.AbilityKit';
import { AppAppearance, AppAppearanceStore, normalizeAppAppearance } from './AppAppearance';
import { AppWallpaperStore, WallpaperCrop, emptyAppWallpaper, normalizeWallpaperCrop } from './AppWallpaperStore';
import { ShelfDisplay, ShelfDisplayStore, normalizeShelfDisplay } from './ShelfDisplay';
import { BrowserPreferences, BrowserPreferencesStore } from '../browser/BrowserPreferences';
import { BrowserData, BrowserEntry, BrowserStore, BROWSER_BOOKMARK_LIMIT, mergeBrowserBookmarks } from '../browser/BrowserStore';
import { NativeAudioService, SpeechSettings } from '../media/NativeAudioService';
import { parseWebBookUrl } from './WebBook';

export interface GlobalBackupSettings {
  appearance: AppAppearance;
  shelf: ShelfDisplay;
  browser: BrowserPreferences;
  desktop: boolean;
  speech: SpeechSettings;
  wallpaper: WallpaperCrop | null;
}

export interface SettingsBackupSnapshot {
  settings: GlobalBackupSettings;
  wallpaper: ArrayBuffer | null;
  browserBookmarks: BrowserEntry[];
}

export interface BackupWrite {
  save: () => Promise<void>;
  restore: () => Promise<void>;
}

export interface StagedSettings {
  writes: BackupWrite[];
  commit: () => Promise<void>;
  discard: () => Promise<void>;
}

export function parseGlobalBackupSettings(json: string): GlobalBackupSettings {
  const value = JSON.parse(json) as GlobalBackupSettings;
  if (!value || !value.appearance || !value.shelf || !value.browser || !value.speech ||
    typeof value.desktop !== 'boolean' || value.wallpaper === undefined ||
    typeof value.browser.followAppDark !== 'boolean' || typeof value.browser.safeBrowsing !== 'boolean' ||
    typeof value.browser.httpsOnly !== 'boolean' || typeof value.browser.javaScript !== 'boolean') {
    throw new Error('备份全局设置格式无效');
  }
  return { appearance: normalizeAppAppearance(value.appearance), shelf: normalizeShelfDisplay(value.shelf),
    browser: value.browser, desktop: value.desktop, speech: value.speech, wallpaper: value.wallpaper === null ? null :
      normalizeWallpaperCrop(value.wallpaper.zoom, value.wallpaper.x, value.wallpaper.y) };
}

export function parseBackupBrowserBookmarks(json: string): BrowserEntry[] {
  const entries = JSON.parse(json) as BrowserEntry[];
  if (!Array.isArray(entries) || entries.length > BROWSER_BOOKMARK_LIMIT) throw new Error('备份浏览器书签格式无效');
  const result: BrowserEntry[] = [];
  for (const item of entries) {
    if (!item || typeof item.url !== 'string' || typeof item.title !== 'string') throw new Error('备份浏览器书签格式无效');
    const url = parseWebBookUrl(item.url);
    if (!url) throw new Error('备份浏览器书签地址无效');
    result.push({ url: url, title: item.title.trim().slice(0, 200) || url,
      time: Number.isFinite(item.time) && item.time > 0 ? item.time : 0, kind: 'visit' });
  }
  return mergeBrowserBookmarks([], result).bookmarks;
}

export class LocalBackupSettings {
  private readonly appearance: AppAppearanceStore;
  private readonly shelf: ShelfDisplayStore;
  private readonly browser: BrowserPreferencesStore;
  private readonly browserData: BrowserStore;
  private readonly wallpaper: AppWallpaperStore;

  constructor(context: common.UIAbilityContext, browserData?: BrowserStore) {
    this.appearance = new AppAppearanceStore(context);
    this.shelf = new ShelfDisplayStore(context);
    this.browser = new BrowserPreferencesStore(context);
    this.browserData = browserData ?? new BrowserStore(context);
    this.wallpaper = new AppWallpaperStore(context);
  }

  async snapshot(): Promise<SettingsBackupSnapshot> {
    const wallpaper = await this.wallpaper.load();
    const data = await this.browserData.load();
    const settings: GlobalBackupSettings = {
      appearance: await this.appearance.load(), shelf: await this.shelf.load(), browser: await this.browser.load(),
      desktop: data.desktop, speech: await NativeAudioService.shared.loadSpeechSettings(),
      wallpaper: wallpaper.asset ? normalizeWallpaperCrop(wallpaper.zoom, wallpaper.x, wallpaper.y) : null
    };
    return { settings: settings, wallpaper: await this.wallpaper.backupImage(wallpaper), browserBookmarks: data.bookmarks };
  }

  async stage(settings: GlobalBackupSettings | null, image: ArrayBuffer | null,
    bookmarks: BrowserEntry[] | null): Promise<StagedSettings> {
    const writes: BackupWrite[] = [];
    if (settings !== null || bookmarks !== null) {
      const previous = await this.browserData.load();
      const next: BrowserData = { history: previous.history, recent: previous.recent,
        desktop: settings?.desktop ?? previous.desktop, bookmarks: bookmarks === null ? previous.bookmarks :
          mergeBrowserBookmarks(previous.bookmarks, bookmarks).bookmarks };
      writes.push({ save: () => this.browserData.save(next), restore: () => this.browserData.save(previous) });
    }
    if (settings === null) return { writes: writes, commit: async () => {}, discard: async () => {} };
    const previousAppearance = await this.appearance.load();
    const previousShelf = await this.shelf.load();
    const previousBrowser = await this.browser.load();
    const previousSpeech = await NativeAudioService.shared.loadSpeechSettings();
    const previousWallpaper = await this.wallpaper.load();
    if ((settings.wallpaper === null) !== (image === null)) throw new Error('备份缺少壁纸资源');
    const nextWallpaper = image !== null && settings.wallpaper !== null ?
      await this.wallpaper.stageBackupImage(image, settings.wallpaper) : emptyAppWallpaper();
    let keepStaged = false;
    writes.push({ save: () => this.appearance.save(settings.appearance), restore: () => this.appearance.save(previousAppearance) });
    writes.push({ save: () => this.shelf.save(settings.shelf), restore: () => this.shelf.save(previousShelf) });
    writes.push({ save: () => this.browser.save(settings.browser), restore: () => this.browser.save(previousBrowser) });
    writes.push({ save: () => NativeAudioService.shared.saveSpeechSettings(settings.speech),
      restore: () => NativeAudioService.shared.saveSpeechSettings(previousSpeech) });
    writes.push({ save: async () => {
      keepStaged = true;
      await this.wallpaper.save(nextWallpaper, '');
    }, restore: async () => {
      await this.wallpaper.save(previousWallpaper, '');
      keepStaged = false;
    } });
    return { writes: writes, commit: async () => {
      if (previousWallpaper.asset !== nextWallpaper.asset) await this.wallpaper.discard(previousWallpaper.asset);
    }, discard: async () => {
      if (!keepStaged) await this.wallpaper.discard(nextWallpaper.asset);
    } };
  }
}
