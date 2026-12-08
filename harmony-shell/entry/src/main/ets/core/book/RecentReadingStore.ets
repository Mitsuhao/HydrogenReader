import { common } from '@kit.AbilityKit';
import { preferences } from '@kit.ArkData';
import { Book, copyBook } from './Book';
import { isSameBook } from './BookShelfStore';

const STORE_NAME = 'legado_recent_reading';
const STATE_KEY = 'state';
export const RECENT_READING_LIMIT = 15;
export const TEMPORARY_READING_TTL_MS = 7 * 24 * 60 * 60 * 1000;
const PROMPT_HISTORY_LIMIT = 512;

export interface RecentReadingEntry {
  book: Book;
  shelved: boolean;
  prompted: boolean;
  readAt: number;
  cacheOnly?: boolean;
}

interface RecentReadingState {
  entries: RecentReadingEntry[];
  promptedIds: string[];
}

function readingId(book: Book): string {
  return JSON.stringify([book.origin, book.bookUrl]);
}

function snapshotBook(book: Book): Book {
  const snapshot = copyBook(book);
  snapshot.infoHtml = undefined;
  snapshot.tocHtml = undefined;
  snapshot.cacheDir = undefined;
  snapshot.cachedChapterCount = undefined;
  // Rule variables and download addresses can carry source access state.
  snapshot.variable = undefined;
  snapshot.downloadUrls = undefined;
  return snapshot;
}

function validBook(book?: Book): boolean {
  return !!book && typeof book.origin === 'string' && book.origin.length > 0 &&
    typeof book.bookUrl === 'string' && book.bookUrl.length > 0 && typeof book.name === 'string';
}

function readState(saved: string): RecentReadingState {
  const state: RecentReadingState = { entries: [], promptedIds: [] };
  if (saved.length === 0) return state;
  try {
    const parsed = JSON.parse(saved) as RecentReadingState | null;
    if (parsed === null) return state;
    if (Array.isArray(parsed.entries)) state.entries = parsed.entries;
    if (Array.isArray(parsed.promptedIds)) {
      // Migrate existing IDs in the order they were originally recorded.
      const unique = new Set<string>();
      for (let index = parsed.promptedIds.length - 1; index >= 0 && unique.size < PROMPT_HISTORY_LIMIT; index--) {
        const id = parsed.promptedIds[index];
        if (typeof id === 'string' && id.length > 0) unique.add(id);
      }
      state.promptedIds = Array.from(unique).reverse();
    }
  } catch (_) {
    // Use an empty recent history if the Preferences value cannot be parsed.
  }
  return state;
}

function currentEntries(state: RecentReadingState, now: number): RecentReadingEntry[] {
  const entries = state.entries.filter((entry: RecentReadingEntry) => entry && validBook(entry.book) &&
    Number.isFinite(entry.readAt) && entry.readAt > 0 &&
    (entry.shelved === true || now - entry.readAt < TEMPORARY_READING_TTL_MS));
  entries.sort((left: RecentReadingEntry, right: RecentReadingEntry) => right.readAt - left.readAt);
  const seen = new Set<string>();
  const result: RecentReadingEntry[] = [];
  const prompted = new Set<string>(state.promptedIds);
  let shelvedCount = 0;
  for (const entry of entries) {
    const id = readingId(entry.book);
    if (seen.has(id)) continue;
    seen.add(id);
    if (entry.cacheOnly === true && entry.shelved === true) continue;
    if (entry.shelved === true) {
      if (shelvedCount >= RECENT_READING_LIMIT) continue;
      shelvedCount++;
    }
    result.push({ book: snapshotBook(entry.book), shelved: entry.shelved === true,
      prompted: prompted.has(id), readAt: entry.readAt, cacheOnly: entry.cacheOnly === true });
  }
  return result;
}

/** Keeps reading history independent of the canonical bookshelf and its cache. */
export class RecentReadingStore {
  private readonly context: common.UIAbilityContext;
  private static pending: Promise<void> = Promise.resolve();

  private readonly clearExpired: (book: Book) => void;

  constructor(context: common.UIAbilityContext, clearExpired: (book: Book) => void = (_book: Book): void => {}) {
    this.context = context;
    this.clearExpired = clearExpired;
  }

  load(): Promise<RecentReadingEntry[]> {
    return this.update((_state: RecentReadingState) => {});
  }

  /** A temporary book can resume until expiry even after leaving the visible list. */
  async find(book: Book): Promise<RecentReadingEntry | null> {
    const id = readingId(book);
    const state = await this.transact((_state: RecentReadingState) => {});
    return state.entries.find((entry: RecentReadingEntry) => readingId(entry.book) === id && !entry.cacheOnly) ?? null;
  }

  record(book: Book, shelved: boolean): Promise<RecentReadingEntry[]> {
    const snapshot = snapshotBook(book);
    return this.update((state: RecentReadingState) => {
      if (!validBook(snapshot)) throw new Error('书籍缺少有效的阅读记录标识');
      const id = readingId(snapshot);
      state.entries = state.entries.filter((entry: RecentReadingEntry) => !isSameBook(entry.book, snapshot));
      state.entries.unshift({ book: snapshot, shelved: shelved, prompted: state.promptedIds.includes(id), readAt: Date.now() });
    });
  }

  trackTemporaryCache(book: Book): Promise<RecentReadingEntry[]> {
    const snapshot = snapshotBook(book);
    return this.update((state: RecentReadingState) => {
      if (!validBook(snapshot) || state.entries.some((entry: RecentReadingEntry): boolean => isSameBook(entry.book, snapshot))) return;
      state.entries.push({ book: snapshot, shelved: false, prompted: false, readAt: Date.now(), cacheOnly: true });
    });
  }

  async claimFirstPrompt(book: Book): Promise<boolean> {
    let claimed = false;
    const id = readingId(book);
    await this.transact((state: RecentReadingState) => {
      if (!validBook(book) || state.promptedIds.includes(id)) return;
      if (!state.entries.some((entry: RecentReadingEntry): boolean => readingId(entry.book) === id && !entry.shelved && !entry.cacheOnly)) return;
      state.promptedIds.push(id);
      if (state.promptedIds.length > PROMPT_HISTORY_LIMIT) state.promptedIds.shift();
      claimed = true;
    });
    return claimed;
  }

  markPrompted(book: Book): Promise<RecentReadingEntry[]> {
    const id = readingId(book);
    return this.update((state: RecentReadingState) => {
      if (!validBook(book)) throw new Error('书籍缺少有效的阅读记录标识');
      state.promptedIds = state.promptedIds.filter((existing: string) => existing !== id);
      state.promptedIds.push(id);
      if (state.promptedIds.length > PROMPT_HISTORY_LIMIT) state.promptedIds.shift();
    });
  }

  setShelved(book: Book, shelved: boolean): Promise<RecentReadingEntry[]> {
    const id = readingId(book);
    return this.update((state: RecentReadingState) => {
      const entry = state.entries.find((item: RecentReadingEntry) => readingId(item.book) === id);
      if (entry !== undefined) entry.shelved = shelved;
    });
  }

  clearTemporary(): Promise<RecentReadingEntry[]> {
    return this.update((state: RecentReadingState) => {
      for (const entry of state.entries) {
        if (!entry.shelved) this.clearExpired(entry.book);
      }
      state.entries = state.entries.filter((entry: RecentReadingEntry) => entry.shelved);
    });
  }

  private async update(mutator: (state: RecentReadingState) => void): Promise<RecentReadingEntry[]> {
    const state = await this.transact(mutator);
    return state.entries.filter((entry: RecentReadingEntry): boolean => !entry.cacheOnly).slice(0, RECENT_READING_LIMIT);
  }

  private transact(mutator: (state: RecentReadingState) => void): Promise<RecentReadingState> {
    const operation = RecentReadingStore.pending.then(async (): Promise<RecentReadingState> => {
      const store = await preferences.getPreferences(this.context, STORE_NAME);
      const saved = store.getSync(STATE_KEY, '');
      const state = readState(typeof saved === 'string' ? saved : '');
      const now = Date.now();
      for (const entry of state.entries) {
        if (entry && validBook(entry.book) && !entry.shelved && now - entry.readAt >= TEMPORARY_READING_TTL_MS) {
          this.clearExpired(entry.book);
        }
      }
      state.entries = currentEntries(state, now);
      mutator(state);
      state.entries = currentEntries(state, now);
      const serialized = JSON.stringify(state);
      if (serialized !== saved) {
        store.putSync(STATE_KEY, serialized);
        try {
          await store.flush();
        } catch (error) {
          store.putSync(STATE_KEY, saved);
          throw new Error(error instanceof Error ? error.message : String(error));
        }
      }
      return state;
    });
    RecentReadingStore.pending = operation.then(() => {}, () => {});
    return operation;
  }
}
