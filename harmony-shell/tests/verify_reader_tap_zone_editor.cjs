const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');
const test = require('node:test');
const vm = require('node:vm');
const { stripTypeScriptTypes } = require('node:module');

const ets = path.join(__dirname, '../entry/src/main/ets');
const read = (file) => fs.readFileSync(path.join(ets, file), 'utf8');
const config = read('core/book/ReaderConfigStore.ets').replace(/^import .+$/gm, '').replace(/^export /gm, '');
const index = read('pages/Index.ets');
const methods = index.slice(index.indexOf('  private setReaderTapZoneAction('),
  index.indexOf('  private readerTapZoneLabel('));

const { Editor, readerGridTapAction } = vm.runInNewContext(stripTypeScriptTypes(`
  ${config}
  class Editor {
    readerConfig = defaultReaderConfig();
    readerConfigSaving = false;
    readerTapZoneDraft = defaultReaderTapZones();
    readerConfigMessage = '';
    readerConfigMessageIsError = false;
    readerLayoutError = '';
    saveAttempts = 0;
    failSave = false;
    async updateReaderConfig(next: ReaderConfig) {
      this.saveAttempts++;
      if (this.failSave) return false;
      this.readerConfig = normalizeReaderConfig(next);
      return true;
    }
    ${methods}
  }
  ({ Editor, readerGridTapAction });
`));

test('cancel discards grid changes without changing the stored tap mapping', () => {
  const editor = new Editor();
  editor.setReaderTapZoneAction(4, 3);
  assert.equal(editor.readerTapZoneDraft[4], 3);
  assert.equal(editor.readerConfig.tapZoneActions, undefined);
  editor.closeReaderTapZoneEditor();
  assert.equal(editor.readerTapZoneDraft, null);
  assert.equal(editor.saveAttempts, 0);
});

test('save requires a menu region and applies the active grid to reader taps', async () => {
  const editor = new Editor();
  for (const index of [1, 4, 7]) editor.setReaderTapZoneAction(index, 3);
  await editor.saveReaderTapZoneEditor();
  assert.equal(editor.saveAttempts, 0);
  assert.notEqual(editor.readerTapZoneDraft, null);

  editor.setReaderTapZoneAction(8, 1);
  await editor.saveReaderTapZoneEditor();
  assert.equal(editor.saveAttempts, 1);
  assert.equal(editor.readerTapZoneDraft, null);
  assert.equal(readerGridTapAction(editor.readerConfig.tapZoneActions, 0.5, 0.5), 3);
  assert.equal(readerGridTapAction(editor.readerConfig.tapZoneActions, 0.9, 0.9), 1);
});

test('a failed save keeps the edited grid available for retry', async () => {
  const editor = new Editor();
  editor.failSave = true;
  editor.setReaderTapZoneAction(4, 2);
  await editor.saveReaderTapZoneEditor();
  assert.equal(editor.readerTapZoneDraft[4], 2);
  assert.ok(editor.readerLayoutError);
  assert.equal(editor.readerConfig.tapZoneActions, undefined);
  editor.failSave = false;
  await editor.saveReaderTapZoneEditor();
  assert.equal(editor.readerTapZoneDraft, null);
  assert.equal(editor.readerConfig.tapZoneActions[4], 2);
});
