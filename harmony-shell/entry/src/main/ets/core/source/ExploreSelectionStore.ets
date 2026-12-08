import { common } from '@kit.AbilityKit';
import { preferences } from '@kit.ArkData';
import { util } from '@kit.ArkTS';
import { cryptoFramework } from '@kit.CryptoArchitectureKit';
import { ExploreKind } from './BookSourceExploreService';
import { BookSource, SearchBook } from './BookSource';

export interface ExploreFirstPage {
  source: string;
  title: string;
  rule: string;
  address: string;
  savedAt: number;
  books: SearchBook[];
  remotePage: number;
  hasMore: boolean;
}

const FIRST_PAGE_KEY = 'last_first_page';
const FIRST_PAGE_FORMAT_VERSION = 2;
const FIRST_PAGE_MAX_LENGTH = 128 * 1024;
const FIRST_PAGE_MAX_AGE = 24 * 60 * 60 * 1000;

export function exploreFirstPageRule(source: BookSource): string {
  return JSON.stringify([FIRST_PAGE_FORMAT_VERSION, source.lastUpdateTime, source.exploreUrl,
    source.ruleExplore, source.ruleSearch]);
}

export function matchingExploreFirstPage(page: ExploreFirstPage | null, source: BookSource, title: string): boolean {
  return page !== null && page.source === source.bookSourceUrl && page.title === title &&
    page.rule === exploreFirstPageRule(source);
}

function readExploreFirstPage(raw: string): ExploreFirstPage | null {
  if (raw.length > FIRST_PAGE_MAX_LENGTH) return null;
  try {
    const page = JSON.parse(raw) as ExploreFirstPage | null;
    const now = Date.now();
    if (page === null || typeof page.source !== 'string' || typeof page.title !== 'string' ||
      typeof page.rule !== 'string' || typeof page.address !== 'string' || !Number.isFinite(page.savedAt) ||
      now < page.savedAt || now - page.savedAt > FIRST_PAGE_MAX_AGE || !Number.isInteger(page.remotePage) ||
      page.remotePage < 1 || typeof page.hasMore !== 'boolean' || !Array.isArray(page.books) ||
      page.books.length === 0 || page.books.length > 80) return null;
    return page.books.every((book: SearchBook): boolean => !!book && book.origin === page.source &&
      typeof book.name === 'string' && typeof book.bookUrl === 'string' && typeof book.tocUrl === 'string' &&
      typeof book.author === 'string' && typeof book.originName === 'string') ? page : null;
  } catch (_) {
    return null;
  }
}

export interface ExploreSelection {
  source: string;
  title: string;
  addressHash?: string;
}

const STORE = 'legado_explore_selection';
const KEY = 'last_selection';

function addressHash(address: string): string {
  const digest = cryptoFramework.createMd('SHA256');
  digest.updateSync({ data: util.TextEncoder.create('utf-8').encodeInto(address) });
  let encoded = '';
  for (const byte of digest.digestSync().data) {
    encoded += byte.toString(16).padStart(2, '0');
  }
  return encoded;
}

function sourceTagKey(source: string): string {
  return 'tag_' + addressHash(source);
}

function readExploreSelection(raw: string): ExploreSelection | null {
  try {
    const value = JSON.parse(raw) as ExploreSelection | null;
    return value && typeof value.source === 'string' && value.source.length > 0 &&
      typeof value.title === 'string' ? value : null;
  } catch (_) {
    return null;
  }
}

export function restoredExploreKind(kinds: ExploreKind[], saved: ExploreSelection | null): number {
  if (!saved?.title) return -1;
  const matches = kinds.filter((kind: ExploreKind) => kind.type === 'url' && kind.url.length > 0 &&
    kind.title === saved.title);
  if (matches.length === 1) return kinds.indexOf(matches[0]);
  if (!saved.addressHash) return -1;
  const sameAddress = matches.find((kind: ExploreKind) => addressHash(kind.url) === saved.addressHash);
  return sameAddress === undefined ? -1 : kinds.indexOf(sameAddress);
}

export class ExploreSelectionStore {
  private readonly context: common.UIAbilityContext;
  private pending: Promise<void> = Promise.resolve();

  constructor(context: common.UIAbilityContext) {
    this.context = context;
  }

  async load(source?: string): Promise<ExploreSelection | null> {
    await this.pending;
    const store = await preferences.getPreferences(this.context, STORE);
    const current = readExploreSelection(store.getSync(KEY, 'null') as string);
    if (source === undefined) return current;
    const saved = readExploreSelection(store.getSync(sourceTagKey(source), 'null') as string);
    return saved?.source === source ? saved : current?.source === source ? current : null;
  }

  async loadFirstPage(): Promise<ExploreFirstPage | null> {
    const store = await preferences.getPreferences(this.context, STORE);
    return readExploreFirstPage(store.getSync(FIRST_PAGE_KEY, '') as string);
  }

  saveFirstPage(page: ExploreFirstPage): Promise<void> {
    const raw = JSON.stringify(page);
    if (raw.length > FIRST_PAGE_MAX_LENGTH || page.books.length > 80) return Promise.resolve();
    const operation = this.pending.then(async (): Promise<void> => {
      const store = await preferences.getPreferences(this.context, STORE);
      store.putSync(FIRST_PAGE_KEY, raw);
      await store.flush();
    });
    this.pending = operation.catch(() => {});
    return operation;
  }

  save(source: string, kind: ExploreKind | null): Promise<void> {
    const selected: ExploreSelection | null = kind === null ? null :
      { source: source, title: kind.title, addressHash: addressHash(kind.url) };
    const operation = this.pending.then(async (): Promise<void> => {
      const store = await preferences.getPreferences(this.context, STORE);
      const previous = readExploreSelection(store.getSync(KEY, 'null') as string);
      if (previous?.title) {
        const previousKey = sourceTagKey(previous.source);
        if (!store.hasSync(previousKey)) store.putSync(previousKey, JSON.stringify(previous));
      }
      const key = sourceTagKey(source);
      if (selected !== null) store.putSync(key, JSON.stringify(selected));
      const remembered: ExploreSelection = selected ??
        readExploreSelection(store.getSync(key, 'null') as string) ?? { source: source, title: '' };
      store.putSync(KEY, JSON.stringify(remembered));
      await store.flush();
    });
    this.pending = operation.catch(() => {});
    return operation;
  }
}
