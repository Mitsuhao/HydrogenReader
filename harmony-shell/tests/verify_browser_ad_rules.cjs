const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');
const test = require('node:test');
const vm = require('node:vm');
const { stripTypeScriptTypes } = require('node:module');

const filename = path.join(__dirname, '../entry/src/main/ets/core/browser/BrowserAdRules.ets');
const source = fs.readFileSync(filename, 'utf8').replace(/^import .*\n/gm, '').replace(/^export /gm, '');
const manifest = '/files/browser_ad_rules.json';
const legacy = '/files/browser_ad_rules.txt';

function runtime(files) {
  let nextFd = 0;
  let nextId = 0;
  let selected = [];
  const descriptors = new Map();
  const storage = new Map();
  const native = { content: '', fail: false };
  const fileIo = {
    OpenMode: { CREATE: 1, TRUNC: 2, WRITE_ONLY: 4, READ_ONLY: 8 },
    accessSync: name => files.has(name),
    readTextSync: name => files.get(name).toString(),
    openSync(name, mode) {
      const fd = ++nextFd;
      descriptors.set(fd, { name, offset: 0 });
      if (mode & this.OpenMode.TRUNC) files.set(name, Buffer.alloc(0));
      return { fd };
    },
    writeSync(fd, bytes) {
      const data = Buffer.from(bytes);
      files.set(descriptors.get(fd).name, data);
      return data.length;
    },
    closeSync: file => descriptors.delete(file.fd),
    renameSync(from, to) {
      files.set(to, files.get(from));
      files.delete(from);
    },
    unlinkSync: name => files.delete(name),
    async open(name, mode) { return this.openSync(name, mode); },
    async stat(fd) { return { size: files.get(descriptors.get(fd).name).length }; },
    async read(fd, buffer) {
      const entry = descriptors.get(fd);
      const data = files.get(entry.name).subarray(entry.offset, entry.offset + buffer.byteLength);
      new Uint8Array(buffer).set(data);
      entry.offset += data.length;
      return data.length;
    },
    async close(file) { this.closeSync(file); }
  };
  const BrowserAdRules = vm.runInNewContext(stripTypeScriptTypes(source) + '\nBrowserAdRules', {
    AppStorage: { get: key => storage.get(key), setOrCreate: (key, value) => storage.set(key, value) },
    fileIo,
    fileUri: { FileUri: class { constructor(name) { this.name = path.basename(name); } } },
    picker: {
      DocumentSelectOptions: class {},
      DocumentSelectMode: { FILE: 0 },
      DocumentViewPicker: class { async select() { return selected; } }
    },
    util: {
      generateRandomUUID: () => '00000000-0000-0000-0000-' + String(++nextId).padStart(12, '0'),
      TextDecoder: { create: (encoding, options) => {
        const decoder = new TextDecoder(encoding, options);
        return { decodeToString: bytes => decoder.decode(bytes) };
      } },
      TextEncoder: class { encodeInto(text) { return new TextEncoder().encode(text); } }
    },
    webview: { AdsBlockManager: { setAdsBlockRules(name, replace) {
      if (native.fail) throw new Error('Native install failed');
      assert.equal(replace, true);
      native.content = files.get(name).toString();
    } } }
  });
  const context = { filesDir: '/files', resourceManager: {
    getRawFileContentSync: () => Buffer.from('[Adblock Plus 2.0]\n||builtin.test^\n')
  } };
  return { BrowserAdRules, context, native, select: names => { selected = names; } };
}

test('EasyList and multiple imports combine, while each saved switch controls only its own rules', async () => {
  const files = new Map([
    ['/alpha.txt', Buffer.from('[Adblock Plus 2.0]\r\n||alpha.test^\r\n')],
    ['/beta.txt', Buffer.from('@@||builtin.test^\n||beta.test^')]
  ]);
  const app = runtime(files);
  const { BrowserAdRules: rules, context, native } = app;
  assert.equal(rules.ensure(context), true);
  app.select(['/alpha.txt', '/beta.txt']);
  const entries = await rules.chooseCustom(context, () => true);
  assert.equal(entries.length, 3);
  assert.match(native.content, /\|\|alpha\.test\^/);
  assert.match(native.content, /@@\|\|builtin\.test\^/);
  assert.match(native.content, /\|\|beta\.test\^/);
  assert.equal(native.content.match(/\[Adblock/g).length, 1);
  rules.toggle(context, entries[1].id, false);
  assert.doesNotMatch(native.content, /alpha\.test/);
  assert.match(native.content, /beta\.test/);
  const restarted = runtime(files);
  assert.equal(restarted.BrowserAdRules.list(context)[1].enabled, false);
  rules.toggle(context, entries[0].id, false);
  rules.remove(context, entries[2].id);
  assert.equal(rules.ensure(context), false);
});

test('an existing custom file stays active and a failed batch leaves the prior selection intact', async () => {
  const files = new Map([
    [legacy, Buffer.from('[Adblock Plus 2.0]\n||legacy.test^')],
    ['/alpha.txt', Buffer.from('||alpha.test^')],
    ['/bad.txt', Buffer.from('<html>Wrong format</html>')]
  ]);
  const app = runtime(files);
  const { BrowserAdRules: rules, context, native } = app;
  assert.equal(rules.list(context)[0].enabled, false);
  assert.equal(rules.ensure(context), true);
  assert.match(native.content, /legacy\.test/);
  app.select(['/alpha.txt', '/bad.txt']);
  await assert.rejects(rules.chooseCustom(context, () => true), /EasyList/);
  assert.equal(files.has(manifest), false);
  assert.equal([...files.keys()].some(key => key.startsWith('/files/browser_ad_rule_')), false);
  native.fail = true;
  assert.throws(() => rules.toggle(context, 'easylist', true), /无法保存屏蔽规则/);
  assert.equal(rules.list(context)[0].enabled, false);
});
