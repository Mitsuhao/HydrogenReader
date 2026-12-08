import { Book } from './Book';

/**
 * 书架布局：排序、手动顺序、自定义分组与加入时间。
 * 纯函数便于单测；持久化由 ShelfLayoutStore 负责。
 */

export const SHELF_SORT_READ: string = 'read';
export const SHELF_SORT_ADDED: string = 'added';
export const SHELF_SORT_NAME: string = 'name';
export const SHELF_SORT_MANUAL: string = 'manual';

export const SHELF_SCOPE_ALL: string = 'all';
export const SHELF_SCOPE_LOCAL: string = 'local';
export const SHELF_SCOPE_ONLINE: string = 'online';

export const SHELF_SORT_LABELS: string[] = ['阅读顺序', '加入时间', '书名', '手动排序'];
export const SHELF_SORT_VALUES: string[] = [SHELF_SORT_READ, SHELF_SORT_ADDED, SHELF_SORT_NAME, SHELF_SORT_MANUAL];

export interface ShelfGroup {
  id: string;
  name: string;
  /** 组内书籍的稳定键（origin|bookUrl）。 */
  keys: string[];
}

export interface ShelfLayoutData {
  sortMode: string;
  manualOrder: string[];
  groups: ShelfGroup[];
  /** 书籍加入书架的时间；旧书架在首次加载时补齐。 */
  addedAt: Record<string, number>;
  /** 当前筛选的分组 id，空串表示不筛选。 */
  selectedGroupId: string;
}

export function emptyShelfLayout(): ShelfLayoutData {
  return {
    sortMode: SHELF_SORT_READ,
    manualOrder: [],
    groups: [],
    addedAt: {},
    selectedGroupId: ''
  };
}

export function shelfBookKey(book: Book): string {
  return `${book.origin}|${book.bookUrl}`;
}

export function cloneShelfLayout(layout: ShelfLayoutData): ShelfLayoutData {
  const groups: ShelfGroup[] = layout.groups.map((group: ShelfGroup): ShelfGroup => {
    return { id: group.id, name: group.name, keys: group.keys.slice() };
  });
  const addedAt: Record<string, number> = {};
  const keys: string[] = Object.keys(layout.addedAt);
  for (const key of keys) addedAt[key] = layout.addedAt[key];
  return {
    sortMode: layout.sortMode,
    manualOrder: layout.manualOrder.slice(),
    groups: groups,
    addedAt: addedAt,
    selectedGroupId: layout.selectedGroupId
  };
}

export function normalizeShelfLayout(raw: ShelfLayoutData | null): ShelfLayoutData {
  const layout: ShelfLayoutData = emptyShelfLayout();
  if (raw === null || raw === undefined) return layout;
  layout.sortMode = SHELF_SORT_VALUES.includes(raw.sortMode) ? raw.sortMode : SHELF_SORT_READ;
  if (Array.isArray(raw.manualOrder)) {
    for (const key of raw.manualOrder) {
      if (typeof key === 'string' && key.length > 0 && !layout.manualOrder.includes(key)) layout.manualOrder.push(key);
    }
  }
  if (Array.isArray(raw.groups)) {
    const ids: string[] = [];
    for (const group of raw.groups) {
      if (group === null || group === undefined || typeof group.id !== 'string' || group.id.length === 0) continue;
      if (ids.includes(group.id)) continue;
      const keys: string[] = [];
      if (Array.isArray(group.keys)) {
        for (const key of group.keys) {
          if (typeof key === 'string' && key.length > 0 && !keys.includes(key)) keys.push(key);
        }
      }
      const name: string = typeof group.name === 'string' && group.name.trim().length > 0 ? group.name.trim() : '未命名分组';
      layout.groups.push({ id: group.id, name: name, keys: keys });
      ids.push(group.id);
    }
  }
  if (raw.addedAt !== null && raw.addedAt !== undefined) {
    const keys: string[] = Object.keys(raw.addedAt);
    for (const key of keys) {
      const value: number = raw.addedAt[key];
      if (typeof value === 'number' && Number.isFinite(value) && value > 0) layout.addedAt[key] = value;
    }
  }
  if (typeof raw.selectedGroupId === 'string' && layout.groups.some((group: ShelfGroup): boolean => group.id === raw.selectedGroupId)) {
    layout.selectedGroupId = raw.selectedGroupId;
  }
  return layout;
}

/** 旧书架没有加入时间：按当前顺序补齐，第一本视为最新。 */
export function ensureShelfAddedAt(layout: ShelfLayoutData, books: Book[], now: number): ShelfLayoutData {
  const next: ShelfLayoutData = cloneShelfLayout(layout);
  const keys: string[] = books.map((book: Book): string => shelfBookKey(book));
  for (let index = 0; index < keys.length; index++) {
    if (next.addedAt[keys[index]] === undefined) next.addedAt[keys[index]] = now - index * 1000;
  }
  const kept: Record<string, number> = {};
  for (const key of keys) {
    if (next.addedAt[key] !== undefined) kept[key] = next.addedAt[key];
  }
  next.addedAt = kept;
  const order: string[] = next.manualOrder.filter((key: string): boolean => keys.includes(key));
  for (const key of keys) {
    if (!order.includes(key)) order.push(key);
  }
  next.manualOrder = order;
  return next;
}

export function markShelfBookAdded(layout: ShelfLayoutData, book: Book, now: number): ShelfLayoutData {
  const next: ShelfLayoutData = cloneShelfLayout(layout);
  const key: string = shelfBookKey(book);
  next.addedAt[key] = now;
  next.manualOrder = [key, ...next.manualOrder.filter((entry: string): boolean => entry !== key)];
  return next;
}

export function removeShelfBooksFromLayout(layout: ShelfLayoutData, keys: string[]): ShelfLayoutData {
  const next: ShelfLayoutData = cloneShelfLayout(layout);
  next.manualOrder = next.manualOrder.filter((key: string): boolean => !keys.includes(key));
  next.groups = next.groups.map((group: ShelfGroup): ShelfGroup => {
    return { id: group.id, name: group.name, keys: group.keys.filter((key: string): boolean => !keys.includes(key)) };
  });
  const kept: Record<string, number> = {};
  for (const key of Object.keys(next.addedAt)) {
    if (!keys.includes(key)) kept[key] = next.addedAt[key];
  }
  next.addedAt = kept;
  return next;
}

export function shelfBooksInGroup(books: Book[], layout: ShelfLayoutData, groupId: string): Book[] {
  if (groupId.length === 0) return books.slice();
  const group: ShelfGroup | undefined = layout.groups.find((entry: ShelfGroup): boolean => entry.id === groupId);
  if (group === undefined) return books.slice();
  return books.filter((book: Book): boolean => group.keys.includes(shelfBookKey(book)));
}

export function shelfBooksSorted(books: Book[], layout: ShelfLayoutData): Book[] {
  const result: Book[] = books.slice();
  if (layout.sortMode === SHELF_SORT_NAME) {
    result.sort((left: Book, right: Book): number => {
      const byName: number = left.name.localeCompare(right.name, 'zh-Hans-CN');
      return byName !== 0 ? byName : shelfBookKey(left).localeCompare(shelfBookKey(right));
    });
  } else if (layout.sortMode === SHELF_SORT_ADDED) {
    result.sort((left: Book, right: Book): number => {
      const leftAt: number = layout.addedAt[shelfBookKey(left)] ?? 0;
      const rightAt: number = layout.addedAt[shelfBookKey(right)] ?? 0;
      return rightAt - leftAt;
    });
  } else if (layout.sortMode === SHELF_SORT_MANUAL) {
    const order: string[] = layout.manualOrder;
    result.sort((left: Book, right: Book): number => {
      const leftIndex: number = order.indexOf(shelfBookKey(left));
      const rightIndex: number = order.indexOf(shelfBookKey(right));
      const leftRank: number = leftIndex < 0 ? Number.MAX_SAFE_INTEGER : leftIndex;
      const rightRank: number = rightIndex < 0 ? Number.MAX_SAFE_INTEGER : rightIndex;
      if (leftRank !== rightRank) return leftRank - rightRank;
      return right.durChapterTime - left.durChapterTime;
    });
  } else {
    result.sort((left: Book, right: Book): number => {
      if (right.durChapterTime !== left.durChapterTime) return right.durChapterTime - left.durChapterTime;
      const leftAt: number = layout.addedAt[shelfBookKey(left)] ?? 0;
      const rightAt: number = layout.addedAt[shelfBookKey(right)] ?? 0;
      return rightAt - leftAt;
    });
  }
  return result;
}

export function shelfSortLabel(mode: string): string {
  const index: number = SHELF_SORT_VALUES.indexOf(mode);
  return index < 0 ? SHELF_SORT_LABELS[0] : SHELF_SORT_LABELS[index];
}

export function autoShelfGroupName(groups: ShelfGroup[]): string {
  let nextNumber: number = 1;
  const used: number[] = [];
  for (const group of groups) {
    const match: RegExpMatchArray | null = group.name.match(/^新建分组(\d+)$/);
    if (match !== null) used.push(Number(match[1]));
  }
  while (used.includes(nextNumber)) nextNumber++;
  return `新建分组${nextNumber}`;
}

export function createShelfGroup(layout: ShelfLayoutData, requestedName: string, keys: string[], now: number): ShelfLayoutData {
  const next: ShelfLayoutData = cloneShelfLayout(layout);
  let name: string = requestedName.trim();
  if (name.length === 0) name = autoShelfGroupName(next.groups);
  const existed: ShelfGroup | undefined = next.groups.find((group: ShelfGroup): boolean => group.name === name);
  if (existed !== undefined) {
    // 同名分组时把书并进去，避免出现重复名称。
    const merged: string[] = existed.keys.slice();
    for (const key of keys) if (!merged.includes(key)) merged.push(key);
    existed.keys = merged;
    next.selectedGroupId = existed.id;
    return next;
  }
  const group: ShelfGroup = { id: `group-${now}-${next.groups.length}`, name: name, keys: keys.slice() };
  next.groups.push(group);
  next.selectedGroupId = group.id;
  next.sortMode = next.sortMode;
  return next;
}

export function renameShelfGroup(layout: ShelfLayoutData, groupId: string, name: string): ShelfLayoutData {
  const next: ShelfLayoutData = cloneShelfLayout(layout);
  const trimmed: string = name.trim();
  if (trimmed.length === 0) return next;
  for (const group of next.groups) if (group.id === groupId) group.name = trimmed;
  return next;
}

export function removeShelfGroup(layout: ShelfLayoutData, groupId: string): ShelfLayoutData {
  const next: ShelfLayoutData = cloneShelfLayout(layout);
  next.groups = next.groups.filter((group: ShelfGroup): boolean => group.id !== groupId);
  if (next.selectedGroupId === groupId) next.selectedGroupId = '';
  return next;
}

export function addShelfBooksToGroup(layout: ShelfLayoutData, groupId: string, keys: string[]): ShelfLayoutData {
  if (groupId.length === 0) return cloneShelfLayout(layout);
  const next: ShelfLayoutData = cloneShelfLayout(layout);
  for (const group of next.groups) {
    group.keys = group.keys.filter((key: string): boolean => !keys.includes(key));
  }
  const target: ShelfGroup | undefined = next.groups.find((group: ShelfGroup): boolean => group.id === groupId);
  if (target !== undefined) {
    for (const key of keys) if (!target.keys.includes(key)) target.keys.push(key);
  }
  return next;
}

export function moveShelfBookInManualOrder(layout: ShelfLayoutData, from: number, to: number): ShelfLayoutData {
  const next: ShelfLayoutData = cloneShelfLayout(layout);
  if (from < 0 || from >= next.manualOrder.length || to < 0 || to >= next.manualOrder.length || from === to) return next;
  const moved: string[] = next.manualOrder.splice(from, 1);
  next.manualOrder.splice(to, 0, moved[0]);
  return next;
}

/** 以当前显示顺序覆盖手动顺序。 */
export function syncShelfManualOrder(layout: ShelfLayoutData, booksInOrder: Book[]): ShelfLayoutData {
  const next: ShelfLayoutData = cloneShelfLayout(layout);
  const seen: string[] = [];
  for (const book of booksInOrder) {
    const key: string = shelfBookKey(book);
    if (!seen.includes(key)) seen.push(key);
  }
  for (const key of next.manualOrder) if (!seen.includes(key)) seen.push(key);
  next.manualOrder = seen;
  return next;
}

export function sanitizeShelfFileName(name: string, fallback: string): string {
  const cleaned: string = name.replace(/[\\/:*?"'`<>|{}\[\]]/g, ' ').replace(/\s+/g, ' ').trim();
  const base: string = cleaned.length > 0 ? cleaned : fallback;
  return base.length > 80 ? base.slice(0, 80) : base;
}

/** 阅读标准书单条目：与 Legado/阅读 的 booklist JSON 字段保持兼容。 */
export interface ShelfBookListEntry {
  name: string;
  author: string;
  bookUrl: string;
  tocUrl: string;
  origin: string;
  originName: string;
  type: number;
  group: number;
  kind: string;
  customTag: string;
  coverUrl: string;
  customCoverUrl: string;
  intro: string;
  charset: string;
  latestChapterTitle: string;
  latestChapterTime: number;
  lastCheckTime: number;
  totalChapterNum: number;
  durChapterTitle: string;
  durChapterIndex: number;
  durChapterPos: number;
  durChapterTime: number;
  wordCount: string;
  canUpdate: boolean;
  order: number;
  originOrder: number;
  variable: string;
  downloadUrls: string[];
}

export function shelfBookListEntry(book: Book): ShelfBookListEntry {
  return {
    name: book.name,
    author: book.author,
    bookUrl: book.bookUrl,
    tocUrl: book.tocUrl,
    origin: book.origin,
    originName: book.originName,
    type: book.type,
    group: book.group,
    kind: book.kind ?? '',
    customTag: book.customTag ?? '',
    coverUrl: book.coverUrl ?? '',
    customCoverUrl: book.customCoverUrl ?? '',
    intro: book.intro ?? '',
    charset: book.charset ?? '',
    latestChapterTitle: book.latestChapterTitle ?? '',
    latestChapterTime: book.latestChapterTime,
    lastCheckTime: book.lastCheckTime,
    totalChapterNum: book.totalChapterNum,
    durChapterTitle: book.durChapterTitle ?? '',
    durChapterIndex: book.durChapterIndex,
    durChapterPos: book.durChapterPos,
    durChapterTime: book.durChapterTime,
    wordCount: book.wordCount ?? '',
    canUpdate: book.canUpdate,
    order: book.order,
    originOrder: book.originOrder,
    variable: book.variable ?? '',
    downloadUrls: book.downloadUrls ?? []
  };
}

export function serializeShelfBookList(books: Book[]): string {
  return JSON.stringify(books.map((book: Book): ShelfBookListEntry => shelfBookListEntry(book)), null, 2);
}

function textOf(value: Object | null | undefined): string {
  return typeof value === 'string' ? value : '';
}

function numberOf(value: Object | null | undefined): number {
  return typeof value === 'number' && Number.isFinite(value) ? value : 0;
}

function boolOf(value: Object | null | undefined): boolean {
  return value === true;
}

export function shelfBookFromListEntry(entry: ShelfBookListEntry): Book {
  const bookUrl: string = textOf(entry.bookUrl);
  const origin: string = textOf(entry.origin);
  const name: string = textOf(entry.name);
  const downloadUrls: string[] = Array.isArray(entry.downloadUrls) ?
    entry.downloadUrls.filter((url: string): boolean => typeof url === 'string' && url.length > 0) : [];
  return {
    bookUrl: bookUrl,
    tocUrl: textOf(entry.tocUrl),
    origin: origin,
    originName: textOf(entry.originName),
    name: name,
    author: textOf(entry.author),
    kind: textOf(entry.kind),
    customTag: textOf(entry.customTag),
    coverUrl: textOf(entry.coverUrl),
    customCoverUrl: textOf(entry.customCoverUrl),
    intro: textOf(entry.intro),
    charset: textOf(entry.charset),
    type: numberOf(entry.type),
    group: numberOf(entry.group),
    latestChapterTitle: textOf(entry.latestChapterTitle),
    latestChapterTime: numberOf(entry.latestChapterTime),
    lastCheckTime: numberOf(entry.lastCheckTime),
    lastCheckCount: 0,
    totalChapterNum: numberOf(entry.totalChapterNum),
    durChapterTitle: textOf(entry.durChapterTitle),
    durChapterIndex: numberOf(entry.durChapterIndex),
    durVolumeIndex: 0,
    chapterInVolumeIndex: 0,
    durChapterPos: numberOf(entry.durChapterPos),
    durChapterTime: numberOf(entry.durChapterTime),
    wordCount: textOf(entry.wordCount),
    canUpdate: boolOf(entry.canUpdate),
    order: numberOf(entry.order),
    originOrder: numberOf(entry.originOrder),
    variable: textOf(entry.variable),
    syncTime: 0,
    downloadUrls: downloadUrls,
    cachedChapterCount: 0
  };
}

/** 接受标准书单数组、{books:[…]} 以及阅读备份的 data 结构。 */
export function parseShelfBookList(text: string): Book[] {
  const parsed: Object = JSON.parse(text.replace(/^\uFEFF/, '')) as Object;
  let list: Object[] = [];
  if (Array.isArray(parsed)) {
    list = parsed as Object[];
  } else {
    const record: Record<string, Object> = parsed as Record<string, Object>;
    if (Array.isArray(record.books)) list = record.books as Object[];
    else if (record.data !== null && typeof record.data === 'object') {
      const data: Record<string, Object> = record.data as Record<string, Object>;
      if (Array.isArray(data.books)) list = data.books as Object[];
    }
  }
  if (list.length === 0) throw new Error('书单文件里没有书籍');
  const books: Book[] = [];
  for (const item of list) {
    if (item === null || typeof item !== 'object') continue;
    const entry: ShelfBookListEntry = item as ShelfBookListEntry;
    const book: Book = shelfBookFromListEntry(entry);
    if (book.bookUrl.length === 0 || book.name.length === 0) continue;
    books.push(book);
  }
  if (books.length === 0) throw new Error('书单条目缺少书名或书籍地址');
  return books;
}
