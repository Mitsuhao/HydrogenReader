const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');
const test = require('node:test');
const vm = require('node:vm');
const { stripTypeScriptTypes } = require('node:module');

test('ultra-clear glass becomes the default and explicit materials survive loading and saving', async () => {
  let saved = '';
  const sandbox = {
    HARMONY_BUTTON_BLUE: '#FF0A59F7',
    normalizeThemeColors: (colors) => colors ?? null,
    preferences: {
      async getPreferences() {
        return {
          getSync: () => saved,
          putSync: (_key, value) => { saved = value; },
          async flush() {}
        };
      }
    }
  };
  const pathToAppearance = path.join(__dirname, '../entry/src/main/ets/core/book/AppAppearance.ets');
  const source = fs.readFileSync(pathToAppearance, 'utf8').replace(/^import .+$/gm, '').replace(/^export /gm, '');
  const { AppAppearanceStore, APP_CLEAR_GLASS, APP_LIQUID_GLASS, APP_NAV_BLUR_LABELS } = vm.runInNewContext(
    stripTypeScriptTypes(source) + '; ({ AppAppearanceStore, APP_CLEAR_GLASS, APP_LIQUID_GLASS, APP_NAV_BLUR_LABELS })', sandbox);
  const store = new AppAppearanceStore({});
  const defaults = await store.load();
  assert.equal(defaults.navBlur, APP_CLEAR_GLASS);
  assert.equal(APP_NAV_BLUR_LABELS[APP_CLEAR_GLASS], '超透玻璃');
  assert.equal(APP_NAV_BLUR_LABELS[APP_LIQUID_GLASS], '液态玻璃');

  saved = JSON.stringify({ ...defaults, navBlur: 0 });
  assert.equal((await store.load()).navBlur, APP_CLEAR_GLASS);

  for (const navBlur of [1, 2, 3]) {
    saved = JSON.stringify({ ...defaults, navBlur });
    assert.equal((await store.load()).navBlur, navBlur);
  }
  await store.save({ ...defaults, navBlur: 0, navBlurConfigured: true });
  assert.equal((await store.load()).navBlur, 0);
  for (const navBlur of [APP_LIQUID_GLASS, APP_CLEAR_GLASS]) {
    await store.save({ ...defaults, navBlur, navBlurConfigured: true });
    assert.equal((await store.load()).navBlur, navBlur);
  }
});
