const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');
const test = require('node:test');
const vm = require('node:vm');
const { stripTypeScriptTypes } = require('node:module');

test('source browsing appends near the end and includes a partial final batch', () => {
  const index = fs.readFileSync(path.resolve(__dirname, '../entry/src/main/ets/pages/Index.ets'), 'utf8');
  const batchSize = index.match(/^const SOURCE_BROWSE_BATCH_SIZE: number = \d+;/m)[0];
  const dataSource = index.slice(index.indexOf('class ListDataSource<'), index.indexOf('interface ReaderPreparedPages'));
  const batchMethod = index.slice(index.indexOf('  private loadNextSourceBatch('), index.indexOf('  private openSourceEditor('));
  const Sources = vm.runInNewContext(stripTypeScriptTypes(`
    ${batchSize}
    ${dataSource}
    class Sources {
      filteredManagerSources = Array.from({ length: 43 }, (_, index) => ({ name: 'source-' + (index + 1) }));
      sourceBrowseRows = new ListDataSource();
      ${batchMethod}
    }
    Sources;
  `));
  const page = new Sources();
  const updates = [];
  page.sourceBrowseRows.replace(page.filteredManagerSources.slice(0, 20));
  page.sourceBrowseRows.registerDataChangeListener({
    onDataAdd(index) { updates.push(index); }
  });

  page.loadNextSourceBatch(15);
  assert.equal(page.sourceBrowseRows.totalCount(), 20);
  page.loadNextSourceBatch(16);
  assert.equal(page.sourceBrowseRows.totalCount(), 40);
  page.loadNextSourceBatch(16);
  assert.equal(page.sourceBrowseRows.totalCount(), 40);
  page.loadNextSourceBatch(36);
  page.loadNextSourceBatch(43);
  assert.equal(page.sourceBrowseRows.totalCount(), 43);
  assert.equal(page.sourceBrowseRows.getData(42).name, 'source-43');
  assert.deepEqual(updates, Array.from({ length: 23 }, (_, index) => index + 20));
});
