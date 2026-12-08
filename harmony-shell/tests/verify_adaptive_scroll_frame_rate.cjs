const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');
const test = require('node:test');
const vm = require('node:vm');
const { stripTypeScriptTypes } = require('node:module');

const source = fs.readFileSync(path.join(__dirname, '../entry/src/main/ets/core/AdaptiveScrollFrameRate.ets'), 'utf8')
  .replace(/^import .+$/gm, '').replace(/^export /gm, '');
const script = stripTypeScriptTypes(source + '\n({ AdaptiveScrollFrameRate, scrollFrameRateRange });');
const state = { Idle: 0, Scroll: 1, Fling: 2 };

function environment(screen, api = 20) {
  let time = 1000;
  let timerId = 0;
  const timers = new Map();
  const calls = [];
  const displayIds = [];
  const scenes = [0, 1].map(type => ({ type, setFrameRateRange: range => calls.push([type, range.expected]) }));
  const sandbox = {
    Date: { now: () => time },
    setTimeout(callback, delay) {
      timers.set(++timerId, { callback, deadline: time + delay });
      return timerId;
    },
    clearTimeout(id) { timers.delete(id); },
    ScrollState: state,
    SwiperDynamicSyncSceneType: { GESTURE: 0 },
    deviceInfo: { sdkApiVersion: api },
    display: {
      getDisplayByIdSync(id) { displayIds.push(id); return screen; },
      getDefaultDisplaySync() { displayIds.push(-1); return screen; }
    },
    displaySync: {
      create() {
        return {
          setExpectedFrameRateRange: range => calls.push(['rate', range.min, range.max, range.expected]),
          start: () => calls.push(['start']),
          stop: () => calls.push(['stop'])
        };
      }
    }
  };
  const { AdaptiveScrollFrameRate, scrollFrameRateRange } = vm.runInNewContext(script, sandbox);
  const controller = new AdaptiveScrollFrameRate(() => ({
    runScopedTask(task) { task(); },
    requireDynamicSyncScene: () => scenes
  }));
  return {
    controller, scrollFrameRateRange, calls, displayIds,
    advance(ms) {
      time += ms;
      for (const [id, timer] of [...timers]) {
        if (timer.deadline > time) continue;
        timers.delete(id);
        timer.callback();
      }
    }
  };
}

test('refresh targets follow supported hardware modes without locking a minimum', () => {
  const { scrollFrameRateRange: range } = environment({});
  assert.equal(range([60], 1800), undefined);
  assert.equal(range([30, 60, 90, 120], 100).expected, 60);
  assert.equal(range([30, 60, 90, 120], 900).expected, 90);
  const fast = range([30, 60, 90, 120], 1900);
  assert.equal(fast.expected, 120);
  assert.equal(fast.max, 120);
  assert.equal(fast.min, 0);
  assert.equal(range([60, 90], 1900).max, 90);
});

test('drag and fling share one display request and it ends on idle or inactivity', () => {
  const env = environment({ refreshRate: 60, supportedRefreshRates: [60, 90, 120] });
  const { controller, calls } = env;
  controller.track('books', 3, 4, state.Scroll);
  env.advance(30);
  controller.track('books', 3, 60, state.Scroll);
  env.advance(70);
  controller.track('books', 3, 160, state.Fling);
  assert.deepEqual(calls, [['rate', 0, 120, 60], ['start'], ['rate', 0, 120, 120]]);
  assert.deepEqual(env.displayIds, [3]);
  controller.track('other', 3, 0, state.Idle);
  assert.equal(calls.at(-1)[0], 'rate');
  env.advance(181);
  assert.deepEqual(calls.at(-1), ['stop']);
  controller.track('books', 3, 3, state.Scroll);
  controller.track('books', 3, 0, state.Idle);
  assert.deepEqual(calls.at(-1), ['stop']);
});

test('60 Hz screens keep native scheduling and older versions can use a reported high mode', () => {
  const fixed = environment({ refreshRate: 60, supportedRefreshRates: [60] });
  fixed.controller.track('books', 2, 30, state.Scroll);
  fixed.advance(300);
  assert.deepEqual(fixed.calls, []);
  const legacy = environment({ refreshRate: 90 }, 19);
  assert.equal(legacy.controller.animationRange(-1).max, 90);
  legacy.controller.track('books', -1, 40, state.Scroll);
  assert.deepEqual(legacy.calls, [['rate', 0, 90, 60], ['start']]);
  legacy.controller.stop();
  assert.deepEqual(legacy.calls.at(-1), ['stop']);
});

test('the native pager receives separate gesture and transition targets', () => {
  const { controller, calls } = environment({ refreshRate: 60, supportedRefreshRates: [60, 90, 120] });
  controller.configureSwiper('main-page-swiper', 5);
  assert.deepEqual(calls, [[0, 90], [1, 120]]);
});
