import { common } from '@kit.AbilityKit';
import { preferences } from '@kit.ArkData';
import { parseWebBookUrl } from '../book/WebBook';

export interface BrowserEntry {
  url: string;
  title: string;
  time: number;
  kind: string;
}

export interface BrowserData {
  history: BrowserEntry[];
  bookmarks: BrowserEntry[];
  recent: BrowserEntry[];
  desktop: boolean;
}

const STORE = 'qing_browser';
const KEY = 'browser_data';
export const BROWSER_HISTORY_LIMIT: number = 200;
export const BROWSER_BOOKMARK_LIMIT: number = 200;
export const BROWSER_RECENT_LIMIT: number = 30;
const SEARCH_URL: string = 'https://www.bing.com/search?q=';

export function newBrowserData(): BrowserData {
  return { history: [], bookmarks: [], recent: [], desktop: false };
}

export function browserDestination(value: string): BrowserEntry | null {
  const input = value.trim();
  if (!input || input.length > 2048 || /[\x00-\x1f\x7f]/.test(input)) return null;
  let address = '';
  if (/^https?:\/\//i.test(input)) {
    address = parseWebBookUrl(input);
    if (!address) return null;
  } else if (/^(?:(?:[\p{L}\d](?:[\p{L}\d-]*[\p{L}\d])?\.)+[\p{L}\d-]+|localhost|\[[\da-f:]+\])(?::\d+)?(?:[/?#]\S*)?$/iu.test(input)) {
    address = parseWebBookUrl(`https://${input}`);
    if (!address) return null;
  } else if (/^[a-z][a-z\d+.-]*:/i.test(input) || input.startsWith('//')) {
    return null;
  }
  if (address) return { url: address, title: address, time: Date.now(), kind: 'visit' };
  try {
    const query = input.slice(0, 150);
    return { url: SEARCH_URL + encodeURIComponent(query), title: query, time: Date.now(), kind: 'search' };
  } catch (_) {
    return null;
  }
}

export function prependBrowserEntry(list: BrowserEntry[], entry: BrowserEntry, limit: number): BrowserEntry[] {
  return [entry, ...list.filter((item: BrowserEntry): boolean => item.url !== entry.url || item.kind !== entry.kind)]
    .slice(0, limit);
}

export function browserSuggestions(recent: BrowserEntry[], query: string): BrowserEntry[] {
  const filter = query.trim().toLowerCase();
  const seen: Set<string> = new Set();
  const results: BrowserEntry[] = [];
  for (const item of recent) {
    if ((filter && !item.title.toLowerCase().includes(filter) && !item.url.toLowerCase().includes(filter)) ||
      seen.has(item.url)) continue;
    results.push(item);
    seen.add(item.url);
    if (results.length === 5) break;
  }
  return results;
}

function browserEntries(entries: BrowserEntry[], limit: number): BrowserEntry[] {
  if (!Array.isArray(entries)) return [];
  const list: BrowserEntry[] = [];
  for (const item of entries.slice(0, limit)) {
    if (!item || typeof item.url !== 'string' || typeof item.title !== 'string') continue;
    const address = parseWebBookUrl(item.url);
    if (!address) continue;
    list.push({ url: address, title: item.title.trim().slice(0, 200) || address,
      time: typeof item.time === 'number' && Number.isFinite(item.time) ? item.time : 0,
      kind: item.kind === 'search' ? 'search' : 'visit' });
  }
  return list;
}

function normalizeBrowserData(data: BrowserData | null): BrowserData {
  if (!data) return newBrowserData();
  return {
    history: browserEntries(data.history, BROWSER_HISTORY_LIMIT),
    bookmarks: browserEntries(data.bookmarks, BROWSER_BOOKMARK_LIMIT),
    recent: browserEntries(data.recent, BROWSER_RECENT_LIMIT),
    desktop: data.desktop === true
  };
}

export interface BrowserBookmarkMerge {
  bookmarks: BrowserEntry[];
  added: number;
  duplicates: number;
  overflow: number;
}

export function mergeBrowserBookmarks(existing: BrowserEntry[], incoming: BrowserEntry[]): BrowserBookmarkMerge {
  const bookmarks = existing.slice();
  const seen = new Set<string>(existing.map((entry: BrowserEntry): string => entry.url));
  let added = 0;
  let duplicates = 0;
  let overflow = 0;
  for (const entry of incoming) {
    if (seen.has(entry.url)) {
      duplicates++;
      continue;
    }
    seen.add(entry.url);
    if (bookmarks.length >= BROWSER_BOOKMARK_LIMIT) {
      overflow++;
      continue;
    }
    bookmarks.push(entry);
    added++;
  }
  return { bookmarks: bookmarks, added: added, duplicates: duplicates, overflow: overflow };
}

export class BrowserStore {
  private readonly context: common.UIAbilityContext;
  private pending: Promise<void> = Promise.resolve();

  constructor(context: common.UIAbilityContext) {
    this.context = context;
  }

  private read(store: preferences.Preferences): BrowserData {
    try {
      return normalizeBrowserData(JSON.parse(store.getSync(KEY, 'null') as string) as BrowserData | null);
    } catch (_) {
      return newBrowserData();
    }
  }

  async load(): Promise<BrowserData> {
    await this.pending;
    return this.read(await preferences.getPreferences(this.context, STORE));
  }

  importBookmarks(entries: BrowserEntry[]): Promise<BrowserBookmarkMerge> {
    const operation = this.pending.then(async (): Promise<BrowserBookmarkMerge> => {
      const store = await preferences.getPreferences(this.context, STORE);
      const data = this.read(store);
      const result = mergeBrowserBookmarks(data.bookmarks, entries);
      if (result.added > 0) {
        data.bookmarks = result.bookmarks;
        store.putSync(KEY, JSON.stringify(data));
        await store.flush();
      }
      return result;
    });
    this.pending = operation.then((): void => {}, (): void => {});
    return operation;
  }

  save(data: BrowserData): Promise<void> {
    const snapshot = JSON.stringify(normalizeBrowserData(data));
    const operation = this.pending.then(async (): Promise<void> => {
      const store = await preferences.getPreferences(this.context, STORE);
      store.putSync(KEY, snapshot);
      await store.flush();
    });
    this.pending = operation.catch((): void => {});
    return operation;
  }
}
