const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');
const test = require('node:test');
const vm = require('node:vm');
const { stripTypeScriptTypes } = require('node:module');

const ets = path.join(__dirname, '../entry/src/main/ets');
const read = (file) => fs.readFileSync(path.join(ets, file), 'utf8');
const index = read('pages/Index.ets');
const collection = read('core/source/SearchResultCollection.ets').replace(/^import .+$/gm, '').replace(/^export /gm, '');
const methods = index.slice(index.indexOf('  private canAdvanceExplore()'), index.indexOf('  private mergeShelfProgress('));
const cacheLimits = index.match(/^const EXPLORE_(?:CATEGORY_CACHE_(?:SIZE|BOOKS)|MAX_REPEATED_PAGES): number = \d+;/gm).join('\n');
const { Explore, filterLoadedExploreBooks } = vm.runInNewContext(stripTypeScriptTypes(`
  ${collection}
  ${cacheLimits}
  class Explore {
    appPageVisible = true;
    jsReady = true;
    currentPage = 'explore';
    exploreLastVisible = 0;
    explorePage = 0;
    exploreRemotePage = 0;
    exploreBookCursor = null;
    explorePageHasBooks = false;
    explorePageHasNewBooks = false;
    exploreRepeatedPages = 0;
    exploreViewportHeight = 560;
    exploreHasMore = false;
    exploreKindsLoading = false;
    exploreActionRunning = false;
    exploring = false;
    exploreMessageIsError = false;
    exploreMessage = '';
    exploreKindsRequestId = 0;
    exploreBookQuery = '';
    exploreResults = [];
    exploreResultIdentities = new Set();
    exploreCategoryCache = new Map();
    exploreBookRows = { books: [], append(added) { this.books.push(...added); }, totalCount() { return this.books.length; } };
    loadedMore = 0;
    async loadMoreExploreResults() { this.loadedMore++; }
    getActiveExploreSource() { return { bookSourceUrl: 'fixture' }; }
    getActiveExploreKind() { return { title: '测试分类', url: '/books?page={{page}}' }; }
    ${methods}
  }
  ({ Explore, filterLoadedExploreBooks });
`));

const book = (name, author) => ({ origin: 'fixture', bookUrl: '/' + name, name, author });

test('a short first page renders immediately and later pages append in order without duplicates', async () => {
  const state = new Explore();
  const first = book('第一本', '作者甲');
  const second = book('第二本', '作者乙');
  const third = book('第三本', '作者甲');
  const pages = [[first, second], [second, third], []];
  const requests = [];
  state.exploreService = { async explore(_source, _kind, page) {
    requests.push(page);
    return pages[page - 1];
  } };
  state.exploreBookQuery = '作者甲';
  await state.executeExplore(false);
  assert.deepEqual(requests, [1]);
  assert.equal(state.explorePage, 1);
  assert.equal(state.exploreResults.length, 2);
  assert.deepEqual(Array.from(state.exploreBookRows.books), [first]);
  await state.executeExplore(true);
  assert.deepEqual(requests, [1, 2]);
  assert.deepEqual(Array.from(state.exploreResults), [first, second, third]);
  assert.deepEqual(Array.from(state.exploreBookRows.books), [first, third]);
  await state.executeExplore(true);
  assert.equal(state.canAdvanceExplore(), false);
  await state.executeExplore(true);
  assert.deepEqual(requests, [1, 2, 3]);
});

test('near-end scrolling requests more only after passing the first visible results', () => {
  const state = new Explore();
  state.explorePage = 1;
  state.exploreHasMore = true;
  state.exploreBookRows.books = Array.from({ length: 10 }, () => book('一本书', '作者'));
  for (const index of [0, 3, 6]) {
    state.exploreLastVisible = index;
    state.loadExploreNearEnd();
  }
  assert.equal(state.loadedMore, 0);
  state.exploreLastVisible = 8;
  state.loadExploreNearEnd();
  assert.equal(state.loadedMore, 1);
  state.exploreLastVisible = 1;
  state.loadExploreNearEnd(true);
  assert.equal(state.loadedMore, 2);
  state.exploring = true;
  state.loadExploreNearEnd(true);
  state.exploring = false;
  state.exploreMessageIsError = true;
  state.loadExploreNearEnd(true);
  assert.equal(state.loadedMore, 2);
});

test('the first screen fills from short pages and stops at its viewport budget', async () => {
  const state = new Explore();
  const requests = [];
  state.exploreService = { async explore(_source, _kind, page) {
    requests.push(page);
    return [book('Book ' + page, 'Author')];
  } };
  await state.executeExplore(false);
  assert.deepEqual(requests, [1, 2, 3, 4, 5]);
  assert.equal(state.exploreBookRows.totalCount(), 5);
});

test('a large unpaginated response continues from its retained rows without another request', async () => {
  const state = new Explore();
  const all = Array.from({ length: 13 }, (_, index) => book('Book ' + index, 'Author'));
  let position = 0;
  let requests = 0;
  const cursor = {
    hasMore: () => position < all.length,
    async read(limit) {
      const start = position;
      position += limit;
      return all.slice(start, position);
    }
  };
  state.getActiveExploreKind = () => ({ title: '测试分类', url: '/all-books' });
  state.exploreService = { async explore(_source, _kind, _page, limit, keep) {
    requests++;
    keep(cursor);
    return cursor.read(limit);
  }, resume(_source, pending, limit) {
    return pending.read(limit);
  } };
  await state.executeExplore(false);
  assert.equal(position, 5);
  assert.equal(state.exploreBookRows.totalCount(), 5);
  await state.executeExplore(true);
  await state.executeExplore(true);
  assert.equal(requests, 1);
  assert.equal(state.canAdvanceExplore(), false);
  assert.deepEqual(Array.from(state.exploreBookRows.books), all);
});

test('two duplicate pages, including a split page, do not hide later books', async () => {
  const state = new Explore();
  const first = Array.from({ length: 5 }, (_, index) => book('Book ' + index, 'Author'));
  const later = book('Later book', 'Author');
  const requests = [];
  const repeated = first.slice(1);
  const cursor = {
    hasMore: () => repeated.length > 0,
    async read() { return repeated.splice(0); }
  };
  state.exploreService = {
    async explore(_source, _kind, page, _limit, keep) {
      requests.push(page);
      if (page === 1 || page === 3) return first;
      if (page === 2) {
        keep(cursor);
        return [first[0]];
      }
      return page === 4 ? [later] : [];
    },
    resume(_source, pending, limit) { return pending.read(limit); }
  };
  await state.executeExplore(false);
  await state.executeExplore(true);
  assert.equal(state.canAdvanceExplore(), false);
  assert.deepEqual(requests, [1, 2, 3, 4, 5]);
  assert.deepEqual(Array.from(state.exploreResults), [...first, later]);
});

test('a source that repeats the first page stops after a bounded number of requests', async () => {
  const state = new Explore();
  const first = Array.from({ length: 5 }, (_, index) => book('Book ' + index, 'Author'));
  const requests = [];
  state.exploreService = { async explore(_source, _kind, page) {
    requests.push(page);
    return first;
  } };
  await state.executeExplore(false);
  await state.executeExplore(true);
  assert.deepEqual(requests, [1, 2, 3, 4]);
  assert.equal(state.canAdvanceExplore(), false);
  assert.equal(state.exploreBookRows.totalCount(), first.length);
});

test('the category query matches title, author, tags, chapter and description case-insensitively', () => {
  const fantasy = { ...book('Moonlight', 'Author'), kind: 'Fantasy', latestChapterTitle: '第二章', intro: '密室探险' };
  const other = book('Daylight', 'Other');
  const all = [fantasy, other];
  assert.equal(filterLoadedExploreBooks(all, ' '), all);
  assert.deepEqual(Array.from(filterLoadedExploreBooks(all, 'MOON fantasy 密室 第二章')), [fantasy]);
  assert.equal(filterLoadedExploreBooks(all, 'moon other').length, 0);
});

test('recent category cache retains the newest bounded set of results', () => {
  const state = new Explore();
  const entry = { books: [book('一本书', '作者')], remotePage: 1, hasMore: true, savedAt: Date.now() };
  const kinds = Array.from({ length: 7 }, (_, i) => ({ title: String(i), url: '/' + i }));
  for (const kind of kinds) state.rememberExploreCategory(kind, entry);
  assert.equal(state.exploreCategoryCache.size, 6);
  assert.equal(state.exploreCategoryCache.has(state.exploreCategoryCacheKey(kinds[0])), false);
  assert.equal(state.exploreCategoryCache.get(state.exploreCategoryCacheKey(kinds[6])), entry);
});

const { createHash } = require('node:crypto');
const selectionCode = read('core/source/ExploreSelectionStore.ets')
  .replace(/^import .+$/gm, '').replace(/^export /gm, '');

function savedSelectionRuntime(entries = []) {
  const values = new Map(entries);
  const preferences = { async getPreferences() {
    return {
      getSync: (key, fallback) => values.get(key) ?? fallback,
      hasSync: key => values.has(key),
      putSync: (key, value) => values.set(key, value),
      async flush() {}
    };
  }};
  const { ExploreSelectionStore, restoredExploreKind } = vm.runInNewContext(stripTypeScriptTypes(
    selectionCode + '\n({ ExploreSelectionStore, restoredExploreKind })'), {
    preferences,
    util: { TextEncoder: { create: () => ({ encodeInto: text => Buffer.from(text) }) } },
    cryptoFramework: { createMd: () => {
      const hash = createHash('sha256');
      return { updateSync: ({ data }) => hash.update(data), digestSync: () => ({ data: hash.digest() }) };
    } }
  });
  return { values, ExploreSelectionStore, restoredExploreKind };
}

const tag = (title, url) => ({ title, url, type: 'url' });

test('the last label follows each source across switches and app restarts', async () => {
  const { ExploreSelectionStore, values } = savedSelectionRuntime([
    ['last_selection', JSON.stringify({ source: 'A', title: '上次的分类' })]
  ]);
  const store = new ExploreSelectionStore({});
  const write = store.save('B', tag('新书', '/new?session=transient'));
  await store.save('C', null);
  await write;
  assert.equal((await store.load()).source, 'C');
  assert.equal((await store.load('A')).title, '上次的分类');
  await store.save('B', null);
  const restarted = new ExploreSelectionStore({});
  assert.equal((await restarted.load()).title, '新书');
  assert.equal((await restarted.load('A')).title, '上次的分类');
  assert.equal((await restarted.load('C')), null);
  assert.equal([...values.values()].some(value => value.includes('session=transient')), false);
});

test('saved categories disambiguate duplicate titles and restore unique titles after a URL change', async () => {
  const { ExploreSelectionStore, restoredExploreKind } = savedSelectionRuntime();
  const store = new ExploreSelectionStore({});
  const first = tag('新书', '/platform-one');
  const second = tag('新书', '/platform-two');
  await store.save('A', second);
  const saved = await store.load('A');
  assert.equal(restoredExploreKind([second, first], saved), 0);
  assert.equal(restoredExploreKind([first, second], saved), 1);
  assert.equal(restoredExploreKind([tag('新书', '/platform-two?updated')], saved), 0);
  assert.equal(restoredExploreKind([tag('热读', '/platform-two')], saved), -1);
  assert.equal(restoredExploreKind([first, tag('新书', '/other')], saved), -1);
});
