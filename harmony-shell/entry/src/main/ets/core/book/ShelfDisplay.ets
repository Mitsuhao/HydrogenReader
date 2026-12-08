import { common } from '@kit.AbilityKit';
import { preferences } from '@kit.ArkData';

const STORE = 'legado_shelf_display';
const KEY = 'layout';
export const SHELF_COLUMN_OPTIONS: number[] = [2, 3, 4, 5, 6];
export const SHELF_COVER_GAP: number = 12;

export interface ShelfDisplay {
  grid: boolean;
  columns: number;
  smartReach?: boolean;
  recentCarousel?: boolean;
}

export function normalizeShelfDisplay(value?: ShelfDisplay): ShelfDisplay {
  const columns = value?.columns ?? 3;
  return { grid: value?.grid !== false, columns: SHELF_COLUMN_OPTIONS.includes(columns) ? columns : 3,
    smartReach: value?.smartReach === true, recentCarousel: value?.recentCarousel !== false };
}

export function shelfCoverWidth(available: number, preferredColumns: number): number {
  const fitting = Math.floor((available + SHELF_COVER_GAP) / (64 + SHELF_COVER_GAP));
  const columns = Math.max(1, Math.min(preferredColumns, fitting));
  return Math.max(1, Math.floor((available - (columns - 1) * SHELF_COVER_GAP) / columns));
}

export class ShelfDisplayStore {
  private readonly context: common.UIAbilityContext;

  constructor(context: common.UIAbilityContext) {
    this.context = context;
  }

  async load(): Promise<ShelfDisplay> {
    const store = await preferences.getPreferences(this.context, STORE);
    const saved = store.getSync(KEY, '') as string;
    return saved ? normalizeShelfDisplay(JSON.parse(saved) as ShelfDisplay) : normalizeShelfDisplay();
  }

  async save(display: ShelfDisplay): Promise<void> {
    const store = await preferences.getPreferences(this.context, STORE);
    const previous = store.getSync(KEY, '') as string;
    store.putSync(KEY, JSON.stringify(normalizeShelfDisplay(display)));
    try {
      await store.flush();
    } catch (error) {
      store.putSync(KEY, previous);
      throw new Error(error instanceof Error ? error.message : String(error));
    }
  }
}
