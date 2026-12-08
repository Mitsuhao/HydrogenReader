import { common } from '@kit.AbilityKit';
import { preferences } from '@kit.ArkData';
import { fileIo } from '@kit.CoreFileKit';
import { util } from '@kit.ArkTS';
import { BookSource } from './BookSource';
import { bookSourceCategory, bookSourceInGroup, filterBookSources } from './BookSourceCollection';

export const ALL_SOURCE_TYPES = 6;
const SOURCE_FAVORITES_MAX_BYTES = 64 * 1024 * 1024;
const SEARCH_FILTERS_KEY = 'search_filters';

export interface SourcePickerFilter {
  category: number;
  group: string | null;
  all: boolean;
}

export function normalizeSourcePicker(value?: SourcePickerFilter): SourcePickerFilter {
  return {
    category: value && Number.isInteger(value.category) && value.category >= 0 && value.category <= ALL_SOURCE_TYPES ?
      value.category : ALL_SOURCE_TYPES,
    group: typeof value?.group === 'string' ? value.group : null,
    all: value?.all === true
  };
}

export function sourcePickerIsQuick(filter: SourcePickerFilter): boolean {
  return !filter.all && filter.category === ALL_SOURCE_TYPES && filter.group === null;
}

export function sourcePickerScope(sources: BookSource[], filter: SourcePickerFilter,
  favoriteUrls: string[], favoritesOnly: boolean = sourcePickerIsQuick(filter)): BookSource[] {
  const favorites = favoritesOnly ? new Set<string>(favoriteUrls) : null;
  return sources.filter((source: BookSource) =>
    (favorites === null || favorites.has(source.bookSourceUrl)) &&
    (filter.category === ALL_SOURCE_TYPES || bookSourceCategory(source) === filter.category) &&
    bookSourceInGroup(source, filter.group));
}

/** A keyword can find a source outside favorites without expanding the book-search request scope. */
export function sourcePickerMatches(sources: BookSource[], scope: BookSource[], filter: SourcePickerFilter,
  query: string): BookSource[] {
  if (!query.trim()) return scope;
  return filterBookSources(sourcePickerIsQuick(filter) ? sources : scope, query);
}

export function sourceOrderAfterDrag(sources: BookSource[], movingId: string, anchorId: string,
  after: boolean): BookSource[] {
  if (movingId === anchorId) return sources;
  const from = sources.findIndex((source: BookSource) => source.bookSourceUrl === movingId);
  const anchor = sources.findIndex((source: BookSource) => source.bookSourceUrl === anchorId);
  if (from < 0 || anchor < 0) return sources;
  const index = anchor - (from < anchor ? 1 : 0) + (after ? 1 : 0);
  if (index === from) return sources;
  const ordered = sources.slice();
  const item = ordered.splice(from, 1)[0];
  ordered.splice(index, 0, item);
  return ordered;
}

export class SourcePickerStore {
  private readonly context: common.UIAbilityContext;
  private pending: Promise<void> = Promise.resolve();

  constructor(context: common.UIAbilityContext) {
    this.context = context;
  }

  async loadFavorites(): Promise<string[]> {
    const path = this.favoritesPath();
    if (!await fileIo.access(path)) return [];
    if ((await fileIo.stat(path)).size > SOURCE_FAVORITES_MAX_BYTES) throw new Error('书源收藏文件过大');
    const urls = JSON.parse(await fileIo.readText(path)) as string[];
    if (!Array.isArray(urls)) throw new Error('书源收藏文件格式无效');
    return Array.from(new Set<string>(urls.filter((url: string) => typeof url === 'string' && url.length > 0)));
  }

  async saveFavorites(urls: string[]): Promise<void> {
    const bytes = util.TextEncoder.create().encodeInto(JSON.stringify(urls));
    if (bytes.byteLength > SOURCE_FAVORITES_MAX_BYTES) throw new Error('书源收藏文件过大');
    const path = this.favoritesPath();
    const temporary = `${path}.tmp`;
    try {
      const file = await fileIo.open(temporary, fileIo.OpenMode.CREATE | fileIo.OpenMode.WRITE_ONLY | fileIo.OpenMode.TRUNC);
      try {
        if (await fileIo.write(file.fd, bytes.buffer as ArrayBuffer) !== bytes.byteLength) {
          throw new Error('书源收藏写入不完整');
        }
        await fileIo.fsync(file.fd);
      } finally {
        await fileIo.close(file);
      }
      await fileIo.rename(temporary, path);
    } finally {
      try { await fileIo.unlink(temporary); } catch (_) { /* Already renamed or never created. */ }
    }
  }

  private favoritesPath(): string {
    return `${this.context.filesDir}/book_source_favorites.json`;
  }

  async load(page: string): Promise<SourcePickerFilter> {
    try {
      const store = await preferences.getPreferences(this.context, 'legado_source_picker');
      if (page === 'search') {
        const saved = store.getSync(SEARCH_FILTERS_KEY, '') as string;
        if (saved) return normalizeSourcePicker(JSON.parse(saved) as SourcePickerFilter);
      }
      const filter = normalizeSourcePicker(JSON.parse(store.getSync(page, '{}') as string) as SourcePickerFilter);
      // 旧版搜索选择类型或分组后使用全部书源，恢复时保留原来的范围。
      if (page === 'search') filter.all = !sourcePickerIsQuick(filter);
      return filter;
    } catch (_) {
      return normalizeSourcePicker();
    }
  }

  save(page: string, filter: SourcePickerFilter): Promise<void> {
    const value = JSON.stringify(normalizeSourcePicker(filter));
    const write = this.pending.then(async (): Promise<void> => {
      const store = await preferences.getPreferences(this.context, 'legado_source_picker');
      store.putSync(page === 'search' ? SEARCH_FILTERS_KEY : page, value);
      await store.flush();
    });
    this.pending = write.catch(() => {});
    return write;
  }
}
