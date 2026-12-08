import { common } from '@kit.AbilityKit';
import { Book } from './Book';
import { BookShelfStore } from './BookShelfStore';
import { ShelfDisplay, ShelfDisplayStore } from './ShelfDisplay';
import { ShelfLayoutData } from './ShelfLayoutService';
import { ShelfLayoutStore } from './ShelfLayoutStore';
import { AppAppearance, AppAppearanceStore } from './AppAppearance';
import { AppWallpaperConfig, AppWallpaperStore } from './AppWallpaperStore';

export interface ShelfStartupData {
  books: Book[];
  layout: ShelfLayoutData | null;
  display: ShelfDisplay | null;
  appearance: AppAppearance | null;
  wallpaper: AppWallpaperConfig | null;
}

export class ShelfStartup {
  private static staged: ShelfStartupData | null = null;

  static async read(context: common.UIAbilityContext): Promise<ShelfStartupData | null> {
    try {
      const results = await Promise.all([
        new BookShelfStore(context).loadBooks(),
        new ShelfLayoutStore(context).loadLayout().catch(() => null),
        new ShelfDisplayStore(context).load().catch(() => null),
        new AppAppearanceStore(context).load().catch(() => null),
        new AppWallpaperStore(context).load().catch(() => null)
      ]);
      return { books: results[0], layout: results[1], display: results[2], appearance: results[3], wallpaper: results[4] };
    } catch (_) {
      return null;
    }
  }

  static stage(data: ShelfStartupData | null): void {
    ShelfStartup.staged = data;
  }

  static take(): ShelfStartupData | null {
    const data = ShelfStartup.staged;
    ShelfStartup.staged = null;
    return data;
  }
}
