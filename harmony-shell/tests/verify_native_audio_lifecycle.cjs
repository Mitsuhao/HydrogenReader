const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');
const test = require('node:test');
const vm = require('node:vm');
const { stripTypeScriptTypes } = require('node:module');

const filename = path.join(__dirname, '../entry/src/main/ets/core/media/NativeAudioService.ets');
const source = fs.readFileSync(filename, 'utf8').replace(/^import .*\n/gm, '').replace(/^export /gm, '');

function runtime(options = {}) {
  const audio = {
    StreamUsage: { STREAM_USAGE_AUDIOBOOK: 1, STREAM_USAGE_MUSIC: 2 },
    InterruptForceType: { INTERRUPT_FORCE: 0 },
    InterruptHint: { INTERRUPT_HINT_PAUSE: 2 },
    AudioStreamDeviceChangeReason: { REASON_OLD_DEVICE_UNAVAILABLE: 2 }
  };
  const players = [];
  const createAVPlayer = async () => {
    const handlers = new Map();
    const player = {
      state: 'idle',
      duration: 10000,
      currentTime: 0,
      on(name, handler) { handlers.set(name, handler); },
      notify(name, value) { handlers.get(name)?.(value); },
      change(state) { this.state = state; this.notify('stateChange', state); },
      set url(_) { this.change('initialized'); },
      async prepare() { this.change('prepared'); },
      async play() { this.playCalled = true; if (!options.manualPlay) this.change('playing'); },
      async pause() { this.change('paused'); },
      async release() { this.change('released'); },
      setSpeed(mode) { this.mode = mode; }
    };
    players.push(player);
    return player;
  };
  const NativeAudioService = vm.runInNewContext(stripTypeScriptTypes(source) + '\nNativeAudioService', {
    audio,
    media: {
      createAVPlayer,
      PlaybackSpeed: { SPEED_FORWARD_1_00_X: 0, SPEED_FORWARD_1_25_X: 1, SPEED_FORWARD_1_50_X: 2,
        SPEED_FORWARD_1_75_X: 3, SPEED_FORWARD_2_00_X: 4 }
    },
    avSession: { PlaybackState: { PLAYBACK_STATE_PLAY: 1, PLAYBACK_STATE_PAUSE: 2 } },
    textToSpeech: { createEngine: options.createEngine },
    splitSpeech: text => text.split('|'),
    setTimeout,
    clearTimeout
  });
  const service = new NativeAudioService();
  let state;
  service.subscribe(change => { state = change; });
  return { service, players, state: () => state, drain: () => service.chain };
}

function item(key) {
  return { key, title: key, author: '' };
}

function speechEngine() {
  return {
    ids: [],
    setListener(listener) { this.listener = listener; },
    speak(_, params) { this.ids.push(params.requestId); },
    stop() {
      this.listener.onComplete(this.ids.at(-1), { type: 1 });
      this.listener.onStop(this.ids.at(-1));
    },
    shutdown() { this.closed = true; }
  };
}

test('system speech starts from a callback, ignores synthesis completion and preserves the sentence on pause', async () => {
  const engine = speechEngine();
  const { service, state, drain } = runtime({ createEngine: async () => engine });
  service.startSpeech(item('speech'), '第一句|第二句');
  await drain();
  const first = engine.ids[0];
  assert.equal(state().phase, 'loading');
  engine.listener.onStart(first);
  await drain();
  assert.equal(state().phase, 'playing');
  engine.listener.onComplete(first, { type: 0 });
  await drain();
  assert.equal(engine.ids.length, 1);

  service.toggle();
  await drain();
  await drain();
  assert.equal(state().phase, 'paused');
  assert.equal(state().position, 0);
  service.toggle();
  await drain();
  const resumed = engine.ids.at(-1);
  assert.notEqual(resumed, first);
  engine.listener.onStart(resumed);
  engine.listener.onComplete(first, { type: 1 });
  engine.listener.onComplete(resumed, { type: 1 });
  engine.listener.onComplete(resumed, { type: 1 });
  await drain();
  assert.equal(engine.ids.length, 3);
  engine.listener.onStart(engine.ids.at(-1));
  await drain();
  assert.equal(state().position, 1);
  service.stop();
  await drain();
  assert.equal(engine.closed, true);
});

test('stopping while the system speech engine is opening releases it without speaking', async () => {
  let completeCreation;
  let startCreation;
  const createStarted = new Promise(resolve => { startCreation = resolve; });
  const { service, state, drain } = runtime({ createEngine: () => new Promise(resolve => {
    completeCreation = resolve;
    startCreation();
  }) });
  const engine = speechEngine();
  service.startSpeech(item('speech'), '还未播放');
  await createStarted;
  service.stop();
  completeCreation(engine);
  await drain();
  assert.equal(engine.ids.length, 0);
  assert.equal(engine.closed, true);
  assert.equal(state().phase, 'idle');
});

test('stream playback waits for native play, pauses on disconnect, and keeps speed across chapters', async () => {
  const { service, players, state, drain } = runtime({ manualPlay: true });
  const next = { item: item('second'), address: 'https://example.test/second', headers: {}, navigation: null };
  service.startStream(item('first'), 'https://example.test/first', {}, {
    hasPrevious: false, hasNext: true, load: async () => next
  });
  await new Promise(setImmediate);
  const first = players[0];
  assert.equal(first.playCalled, true);
  assert.equal(state().phase, 'loading');
  first.change('playing');
  await drain();
  service.cycleSpeed();
  await drain();
  first.notify('audioOutputDeviceChangeWithInfo', { changeReason: 2 });
  await drain();
  await drain();
  assert.equal(state().phase, 'paused');
  assert.equal(state().speed, 1.25);
  service.changeStreamChapter(1);
  await new Promise(setImmediate);
  const second = players[1];
  assert.equal(first.state, 'released');
  assert.equal(second.mode, 1);
  second.change('playing');
  await drain();
  assert.equal(state().itemKey, 'second');
  assert.equal(state().speed, 1.25);
  assert.equal(state().phase, 'playing');
  service.stop();
  await drain();
});
