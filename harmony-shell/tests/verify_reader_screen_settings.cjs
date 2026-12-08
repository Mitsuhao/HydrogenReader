const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');
const test = require('node:test');
const vm = require('node:vm');
const { stripTypeScriptTypes } = require('node:module');

const ets = path.join(__dirname, '../entry/src/main/ets');
const load = (file) => fs.readFileSync(path.join(ets, file), 'utf8');
const toScript = (source) => stripTypeScriptTypes(source.replace(/^import .+$/gm, '').replace(/^export /gm, ''));

test('screen settings default to system and migrate the previous keep-awake preference', () => {
  const { defaultReaderConfig, copyReaderConfig, normalizeReaderConfig, readerScreenTimeout } = vm.runInNewContext(
    toScript(load('core/book/ReaderConfigStore.ets')) +
      '; ({defaultReaderConfig, copyReaderConfig, normalizeReaderConfig, readerScreenTimeout})'
  );
  const defaults = defaultReaderConfig();
  assert.equal(readerScreenTimeout(defaults), 0);
  assert.equal(defaults.followSystemBrightness, true);

  const oldConfig = { ...defaults, keepScreenAwake: true };
  delete oldConfig.screenTimeoutMinutes;
  delete oldConfig.followSystemBrightness;
  delete oldConfig.screenBrightness;
  assert.equal(readerScreenTimeout(normalizeReaderConfig(oldConfig)), -1);
  assert.equal(normalizeReaderConfig(oldConfig).followSystemBrightness, true);
  oldConfig.keepScreenAwake = false;
  assert.equal(readerScreenTimeout(normalizeReaderConfig(oldConfig)), 0);

  const manual = normalizeReaderConfig({ ...defaults, screenTimeoutMinutes: 10,
    followSystemBrightness: false, screenBrightness: 32 });
  assert.equal(copyReaderConfig(manual).screenTimeoutMinutes, 10);
  assert.equal(copyReaderConfig(manual).followSystemBrightness, false);
  assert.equal(copyReaderConfig(manual).screenBrightness, 32);
});

test('reader activity extends the idle interval and system mode clears the timer', () => {
  const index = load('pages/Index.ets');
  const start = index.indexOf('  private readerShouldKeepAwake(');
  const end = index.indexOf('  private refreshReaderSystemBrightness(', start);
  let clock = 1000;
  const timers = new Map();
  let nextTimer = 0;
  const reader = vm.runInNewContext(toScript(`class Reader {
    readerScreenMinutes = 0;
    readerScreenActivity = 0;
    readerScreenTimer = -1;
    keepAwake = false;
    syncReaderWindow() { this.keepAwake = this.readerShouldKeepAwake(this.readerScreenMinutes); }
    ${index.slice(start, end)}
  }; new Reader();`), {
    Date: { now: () => clock },
    setTimeout(callback, delay) {
      timers.set(++nextTimer, { callback, deadline: clock + delay });
      return nextTimer;
    },
    clearTimeout(id) { timers.delete(id); }
  });
  const advanceTo = (time) => {
    clock = time;
    for (const [id, timer] of [...timers]) {
      if (timer.deadline > clock) continue;
      timers.delete(id);
      timer.callback();
    }
  };

  assert.equal(reader.readerShouldKeepAwake(5), true);
  clock = 60000;
  reader.recordReaderScreenActivity();
  advanceTo(301000);
  assert.equal(reader.keepAwake, true);
  advanceTo(360000);
  assert.equal(reader.keepAwake, false);
  reader.recordReaderScreenActivity();
  assert.equal(reader.keepAwake, true);
  assert.equal(reader.readerShouldKeepAwake(-1), true);
  assert.equal(timers.size, 0);
  assert.equal(reader.readerShouldKeepAwake(0), false);
});

test('window brightness follows the system and restores the previous setting after exit', async () => {
  let brightness = 0.42;
  const calls = [];
  const mainWindow = {
    getPreferredOrientation: () => 0,
    getWindowProperties: () => ({ isKeepScreenOn: false, brightness }),
    async setWindowBrightness(value) {
      brightness = value;
      calls.push(value);
    }
  };
  const Settings = vm.runInNewContext(toScript(load('core/book/ReaderWindowSettings.ets')) + '; ReaderWindowSettings', {
    window: { Orientation: { UNSPECIFIED: 0 }, async getLastWindow() { return mainWindow; } }
  });
  const windowSettings = new Settings();
  const update = (reading, level) => windowSettings.update({}, reading, 0, false, false, false, '', false, false, level);
  await Promise.all([update(true, 0.25), update(true, 0.25), update(true, -1), update(false, -1)]);
  assert.deepEqual(calls, [0.25, -1, 0.42]);
});
