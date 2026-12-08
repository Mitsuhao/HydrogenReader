const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');
const test = require('node:test');
const vm = require('node:vm');
const { stripTypeScriptTypes } = require('node:module');

const storePath = path.join(__dirname, '../entry/src/main/ets/core/book/ReaderConfigStore.ets');
const source = fs.readFileSync(storePath, 'utf8').replace(/^import .+$/gm, '').replace(/^export /gm, '');

test('defaults, saved typography, and spacing limits use actual line-height multipliers', async () => {
  let stored = '';
  const preferences = {
    async getPreferences() {
      return {
        getSync: () => stored,
        putSync: (_key, value) => { stored = value; },
        async flush() {}
      };
    }
  };
  const { ReaderConfigStore, normalizeReaderConfig, readerBodyLineHeight } = vm.runInNewContext(
    stripTypeScriptTypes(source) + '; ({ ReaderConfigStore, normalizeReaderConfig, readerBodyLineHeight })',
    { preferences }
  );
  const store = new ReaderConfigStore({});
  const defaults = await store.loadConfig();
  assert.equal(defaults.fontSize, 22);
  assert.equal(defaults.justifyText, true);
  assert.equal(defaults.lineSpacing, 1);
  assert.equal(defaults.paragraphSpacing, 2);
  assert.equal(readerBodyLineHeight(defaults), 22);

  stored = JSON.stringify({ ...defaults, fontSize: 20, justifyText: undefined, lineSpacing: 1.4 });
  const legacy = await store.loadConfig();
  assert.equal(legacy.fontSize, 20);
  assert.equal(legacy.justifyText, undefined);
  assert.equal(legacy.lineSpacing, 1.4);

  await store.saveConfig({ ...defaults, justifyText: false, lineSpacing: 10 });
  const widened = await store.loadConfig();
  assert.equal(widened.justifyText, false);
  assert.equal(widened.lineSpacing, 10);
  assert.equal(readerBodyLineHeight(widened), 220);
  assert.equal(normalizeReaderConfig({ ...defaults, lineSpacing: 12 }).lineSpacing, 10);
  assert.equal(normalizeReaderConfig({ ...defaults, lineSpacing: 0.7 }).lineSpacing, 1);
});
