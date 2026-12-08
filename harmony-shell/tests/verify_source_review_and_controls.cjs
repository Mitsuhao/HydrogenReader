const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');
const test = require('node:test');
const vm = require('node:vm');
const { stripTypeScriptTypes } = require('node:module');

const main = path.join(__dirname, '../entry/src/main');
const read = (name) => fs.readFileSync(path.join(main, name), 'utf8');
const portable = (name) => stripTypeScriptTypes(
  read('ets/core/source/' + name + '.ets').replace(/^import .*\n/gm, '').replace(/^export /gm, '')
);
const ruleSandbox = read('resources/rawfile/rule_sandbox.js');
const emptyAuth = JSON.stringify({ loginInfo: '', loginHeader: '', sourceVariable: '', cookie: '', cookieJar: '[]', values: {} });

function evaluator(window = {}) {
  const sandbox = { window, URL };
  vm.runInNewContext(ruleSandbox, sandbox);
  return window.LegadoRuleProbe;
}

test('native scalar lookup agrees with the rule engine and leaves complex rules to the engine', async () => {
  const engine = evaluator();
  const api = vm.runInNewContext(portable('SourceScalarRules') + '\n({parseSourceScalarRow, sourceScalarField})');
  const input = JSON.stringify({ name: '甲 &amp; 乙', count: 12, active: false, tags: ['甲'], extra: null });
  const row = api.parseSourceScalarRow(input);
  for (const expression of ['$.name', '$.count', '$.active']) {
    const result = JSON.parse(await engine.evaluateAsync(expression, input, '', 1, 'https://fixture.invalid', true,
      '', emptyAuth, false, '', '', '', false));
    assert.equal(api.sourceScalarField(expression, row), result.text);
  }
  for (const expression of ['$.tags', '$.extra', '$.missing', '$.toString', '$.name##amp', "$['name']"]) {
    assert.equal(api.sourceScalarField(expression, row), undefined);
  }
});

test('legacy comment JSON extracts structured text, nickname, avatar, and the next page', async () => {
  const rule = vm.runInNewContext(portable('LegacyReviewFeed') + '\nLEGACY_REVIEW_FEED_RULE');
  const input = JSON.stringify({ comments: [{
    id: 'c7', user: { nickname: '读者甲', avatar_url: '/avatar.png' },
    content: { text: '段评消息' }, digg_count: 7
  }], next_page_url: '/comments?page=2' });
  const envelope = JSON.parse(await evaluator().evaluateAsync(rule, input, '', 1, 'https://fixture.invalid', false,
    '', emptyAuth, false, '', '', '', false));
  assert.equal(envelope.ok, true, envelope.error);
  const feed = JSON.parse(envelope.text);
  assert.equal(feed.recognized, true);
  assert.equal(feed.items[0].name, '读者甲');
  assert.equal(feed.items[0].text, '段评消息');
  assert.equal(feed.items[0].avatar, '/avatar.png');
  assert.equal(feed.items[0].likes, 7);
  assert.equal(feed.next, '/comments?page=2');
});

test('tsukkomi feeds retain author, avatar, likes and numbered pagination', async () => {
  const rule = vm.runInNewContext(portable('LegacyReviewFeed') + '\nLEGACY_REVIEW_FEED_RULE');
  const address = 'https://fixture.invalid/chaps/0/42/tsukkomis?page=0&size=1';
  const input = { status: { httpCode: 200 }, data: [
    { tsukkomiId: 1, postUser: { nickName: '读者乙', expand: { avatar: '/avatar.png' } },
      content: '吐槽内容', postDate: '2026-12-08', favNum: 9 }
  ] };
  const parse = async body => {
    const envelope = JSON.parse(await evaluator().evaluateAsync(rule, JSON.stringify(body), '', 1, address,
      false, '', emptyAuth, false, '', '', '', false));
    assert.equal(envelope.ok, true, envelope.error);
    return JSON.parse(envelope.text);
  };
  const feed = await parse(input);
  assert.deepEqual(feed.items[0], { id: '1', name: '读者乙', text: '吐槽内容', time: '2026-12-08',
    avatar: '/avatar.png', likes: 9 });
  assert.deepEqual(feed.pagination, { key: 'page', value: '1' });
  assert.equal((await parse({ ...input, data: [] })).recognized, true);
  assert.equal((await parse({ status: { httpCode: 401 }, data: null })).loginRequired, true);
});

test('native comment tags and older image actions resolve to explicit comment addresses', () => {
  const { extractLegacyReviewMarkup, locateLegacyReviewMarkers } = vm.runInNewContext(portable('LegacyReviewMarkers') +
    '\n({extractLegacyReviewMarkup, locateLegacyReviewMarkers})', { url: { URL: { parseURL: (value, base) => new URL(value, base) } } });
  const markup = extractLegacyReviewMarkup(
    '<p>第一段<comment count="17" onPress="java.showReadingBrowser(\'/feed?para=1&amp;mode=paragraph\',\'段评\')"></p>' +
    '<p>第二段<comment count="2" ident="/feed?para=2" /></p>' +
    `<img src="https://fixture.invalid/icon.png,{'type':'qtbzs','click':"showFanqieComment('/feed?mode=chapter','本章说')"}">` +
    '<img src="/cover" onerror="showReadingBrowser(\'/irrelevant\')">',
    'https://fixture.invalid/chapter');
  const formatted = markup.annotated.replace(/<\/p>/g, '\n').replace(/<[^>]+>/g, '');
  const markers = locateLegacyReviewMarkers(markup, formatted, 0);
  assert.deepEqual(JSON.parse(JSON.stringify(markers)), [
    { paragraphIndex: 1, count: '17', url: 'https://fixture.invalid/feed?para=1&mode=paragraph' },
    { paragraphIndex: 2, count: '2', url: 'https://fixture.invalid/feed?para=2' },
    { paragraphIndex: -1, count: '评', url: 'https://fixture.invalid/feed?mode=chapter' }
  ]);
  assert.match(markup.clean, /\/cover/);
});

test('aggregation platform switches preserve the selected platform in every paragraph and chapter address', () => {
  const { extractLegacyReviewMarkup, locateLegacyReviewMarkers } = vm.runInNewContext(portable('LegacyReviewMarkers') +
    '\n({extractLegacyReviewMarkup, locateLegacyReviewMarkers})', { url: { URL: { parseURL: (value, base) => new URL(value, base) } } });
  for (const platform of ['番茄', '七猫', '书旗', '塔读', 'QQ阅读', 'svip_QQ阅读']) {
    const paragraph = `/get_para_review?book_id=1&item_id=2&para=3&source=${platform}`;
    const chapter = `/get_para_review?mode=chapter&book_id=1&item_id=2&source=${platform}`;
    const raw = `<p>正文<comment count="7" ident="${paragraph}"/></p><comment scope="chapter" ident="${chapter}"/>`;
    const markup = extractLegacyReviewMarkup(raw, 'https://fixture.invalid/chapter');
    const markers = locateLegacyReviewMarkers(markup, markup.annotated.replace(/<\/p>/g, '\n').replace(/<[^>]+>/g, ''), 0);
    assert.equal(markers.length, 2);
    assert.equal(markers[0].paragraphIndex, 1);
    assert.equal(markers[1].paragraphIndex, -1);
    assert.equal(new URL(markers[0].url).searchParams.get('source'), platform);
    assert.equal(new URL(markers[1].url).searchParams.get('source'), platform);
  }
});

test('different JSON field naming conventions and upstream errors share one comment decoder', async () => {
  const rule = vm.runInNewContext(portable('LegacyReviewFeed') + '\nLEGACY_REVIEW_FEED_RULE');
  const parse = async input => {
    const response = JSON.parse(await evaluator().evaluateAsync(rule, JSON.stringify(input), '', 1,
      'https://fixture.invalid/comments', false, '', emptyAuth, false, '', '', '', false));
    assert.equal(response.ok, true, response.error);
    return JSON.parse(response.text);
  };
  const data = await parse({ data: { chapter_comments: [
    { COMMENT_ID: 'c1', USER_NAME: '甲', COMMENT_CONTENT: '正文', LIKE_NUM: 3 },
    { reviewId: 'c2', publisher: { displayName: '乙', head_img: '/avatar.png' }, postContent: '评论', praise_num: 5 }
  ] } });
  assert.deepEqual(data.items.map(item => [item.id, item.name, item.text, item.likes]),
    [['c1', '甲', '正文', 3], ['c2', '乙', '评论', 5]]);
  assert.equal(data.items[1].avatar, '/avatar.png');
  const failure = await parse({ code: 503, data: null, msg: '平台暂时不可用' });
  assert.equal(failure.responseCode, '503');
  assert.equal(failure.recognized, false);
});

test('old comment visibility migrates and each new setting can be saved independently', () => {
  const source = read('ets/core/book/ReaderConfigStore.ets').replace(/^import .*\n/gm, '').replace(/^export /gm, '');
  const { defaultReaderConfig, normalizeReaderConfig, copyReaderConfig } =
    vm.runInNewContext(stripTypeScriptTypes(source) + '\n({defaultReaderConfig, normalizeReaderConfig, copyReaderConfig})');
  const legacy = { ...defaultReaderConfig(), showSourceReviews: false };
  delete legacy.showParagraphReviews;
  delete legacy.showChapterReviews;
  let current = normalizeReaderConfig(legacy);
  assert.equal(current.showParagraphReviews, false);
  assert.equal(current.showChapterReviews, false);
  current = copyReaderConfig({ ...current, showChapterReviews: true });
  assert.equal(current.showParagraphReviews, false);
  assert.equal(current.showChapterReviews, true);
});

test('the legacy tsukkomi action reads chapter and paragraph arguments without running the script', () => {
  const { extractLegacyReviewMarkup, locateLegacyReviewMarkers } = vm.runInNewContext(portable('LegacyReviewMarkers') +
    '\n({extractLegacyReviewMarkup, locateLegacyReviewMarkers})', { url: { URL: { parseURL: (value, base) => new URL(value, base) } } });
  const image = (row) => `<img src='data:image/svg+xml;,{"style":"text","js":"toReview(\\"YQ==\\",\\"date\\",\\"#000\\",12,3,4,0,10,${row},0,false,false,true) || result"}'>`;
  const library = 'var sfApi = "https://fixture.invalid"; var resource = "/tsukkomis?expand=";';
  const raw = `${image(0)}\n第一段 ${image(1)}`;
  const markup = extractLegacyReviewMarkup(raw, 'https://catalog.invalid/chapter', library);
  const formatted = markup.annotated.replace(/<[^>]+>/g, '');
  const markers = locateLegacyReviewMarkers(markup, formatted, 0);
  assert.deepEqual(Array.from(markers, (marker) => marker.paragraphIndex), [-1, 1]);
  assert.equal(new URL(markers[1].url).pathname, '/chaps/3/4/tsukkomis');
  assert.equal(new URL(markers[1].url).searchParams.get('row'), '1');
});

test('buttons can pass Unicode prompt images and inline HTML to manual verification', async () => {
  const seen = [];
  const window = {
    btoa: globalThis.btoa,
    LegadoRuleBridge: {
      verification(_id, json) {
        const request = JSON.parse(json);
        seen.push(request);
        return JSON.stringify({ ok: true, result: { url: request.url, body: '用户输入' }, auth: JSON.parse(emptyAuth) });
      }
    }
  };
  const engine = evaluator(window);
  const values = [
    '@js:java.getVerificationCode("data:image/svg+xml;base64," + btoa("<svg><text>请输入邮箱</text></svg>"))',
    '@js:java.startBrowserAwait("null", "验证", false, "<p>请验证</p>").body'
  ];
  for (const code of values) {
    const result = JSON.parse(await engine.evaluateAsync(code, '', '', 1, 'https://fixture.invalid', false,
      'https://fixture.invalid', emptyAuth, false, 'fixture-eval', 'function helper() {}', '', false));
    assert.equal(result.ok, true, result.error);
    assert.equal(result.text, '用户输入');
  }
  assert.equal(seen[0].kind, 'code');
  assert.match(Buffer.from(seen[0].url.split(',')[1], 'base64').toString(), /请输入邮箱/);
  assert.match(seen[1].url, /^data:text\/html/);
  assert.match(Buffer.from(seen[1].url.split(',')[1], 'base64').toString(), /请验证/);
});

const arkTextDecoder = { TextDecoder: { create: (label, options) => {
  const decoder = new TextDecoder(label, options);
  return { encoding: decoder.encoding, decodeToString: input => decoder.decode(input) };
}}};

test('review responses recover undeclared or mislabeled GB18030 while retaining valid UTF-8', () => {
  const decode = vm.runInNewContext(portable('BookSourceResponseBody') + '\ndecodeSourceResponseBody',
    { util: arkTextDecoder });
  const chinese = Buffer.from('d6d0cec4', 'hex'); // GB18030 for 中文
  const json = Buffer.concat([Buffer.from('{"text":"'), chinese, Buffer.from('"}')]);
  const html = Buffer.concat([Buffer.from('<head><meta charset="GBK"></head><p>'), chinese, Buffer.from('</p>')]);
  assert.equal(decode(json, { 'Content-Type': ['application/json'] }, 'gb18030'), '{"text":"中文"}');
  assert.equal(decode(json, { 'Content-Type': ['application/json; charset=UTF-8'] }, 'gb18030'), '{"text":"中文"}');
  assert.equal(decode(html, { 'Content-Type': ['text/html'] }, 'gb18030'), '<head><meta charset="GBK"></head><p>中文</p>');
  assert.equal(decode(Buffer.from('评论和表情🙂'), {}, 'gb18030'), '评论和表情🙂');
  assert.equal(decode(Buffer.from([0x63, 0x61, 0x66, 0xe9]),
    { 'Content-Type': ['text/plain; charset=windows-1252'] }, 'gb18030'), 'café');
});

test('review text decodes entities and reversible Chinese mojibake without changing ordinary Unicode', () => {
  const display = vm.runInNewContext(portable('ReviewDisplayText') + '\nreviewDisplayText', { util: arkTextDecoder });
  assert.equal(display('&#x4E2D;&#25991; &quot;好看&quot; &#128578;', 120), '中文 "好看" 🙂');
  assert.equal(display(Buffer.from('中文评论', 'utf8').toString('latin1'), 120), '中文评论');
  const windows = new TextDecoder('windows-1252').decode(Buffer.from('这一章很好看🙂', 'utf8'));
  assert.equal(display(windows, 120), '这一章很好看🙂');
  assert.equal(display('Élodie 的 café，🙂', 120), 'Élodie 的 café，🙂');
  assert.equal(display('&lt;script&gt;仍是纯文本&lt;/script&gt;', 120), '<script>仍是纯文本</script>');
  assert.equal(display('中文🙂', 3), '中文');
});
