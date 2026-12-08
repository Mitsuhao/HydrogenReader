import { useEffect, useRef, useState } from 'react';
import { requestReader } from './reader-bridge.js';

export function OnlineReader({ Reader }) {
  const [view, setView] = useState('shelf');
  const [books, setBooks] = useState([]);
  const [shelfLoaded, setShelfLoaded] = useState(false);
  const [sources, setSources] = useState([]);
  const [sourceIndex, setSourceIndex] = useState(0);
  const [layout, setLayout] = useState(null);
  const [resumeVersion, setResumeVersion] = useState(0);
  const inFlight = useRef(false);
  const positionSave = useRef(Promise.resolve());
  const openedNative = useRef(false);
  const loadedVersion = useRef(-1);
  const [ready, setReady] = useState(false);
  const [keyword, setKeyword] = useState('');
  const [results, setResults] = useState([]);
  const [searched, setSearched] = useState(false);
  const [catalog, setCatalog] = useState(null);
  const [chapter, setChapter] = useState(null);
  const [chapterIndex, setChapterIndex] = useState(0);
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState('');
  const [downloadMessage, setDownloadMessage] = useState('');

  useEffect(() => {
    // 原生 onPageEnd 激活请求后，才读取 Preferences 里的书架。
    const activate = () => setReady(true);
    const resume = () => {
      if (openedNative.current) {
        openedNative.current = false;
        setResumeVersion(version => version + 1);
      }
    };
    window.addEventListener('legado-reader-ready', activate);
    window.addEventListener('legado-reader-resume', resume);
    if (window.LegadoReaderReady) activate();
    return () => {
      window.removeEventListener('legado-reader-ready', activate);
      window.removeEventListener('legado-reader-resume', resume);
    };
  }, []);

  useEffect(() => {
    if (!ready || busy || loadedVersion.current === resumeVersion) return;
    loadedVersion.current = resumeVersion;
    if (view === 'search') showSearch();
    else if (!catalog) loadShelf(true);
  }, [ready, resumeVersion, busy]);

  async function run(operation) {
    if (inFlight.current) return;
    inFlight.current = true;
    setError('');
    setDownloadMessage('');
    setBusy(true);
    try {
      await positionSave.current;
      await operation();
    } catch (failure) {
      setError(failure.message);
    } finally {
      inFlight.current = false;
      setBusy(false);
    }
  }

  function search(event) {
    event.preventDefault();
    run(async () => {
      setResults([]);
      setSearched(false);
      const matches = await requestReader('search', { keyword, sourceIndex });
      setResults(matches);
      setSearched(true);
    });
  }

  function loadShelf(withLayout = false) {
    run(async () => {
      setBooks(await requestReader('listShelf'));
      setShelfLoaded(true);
      if (withLayout) setLayout(await requestReader('loadLayout'));
    });
  }

  function showSearch() {
    setView('search');
    setSources([]);
    setResults([]);
    setSearched(false);
    setSourceIndex(0);
    run(async () => setSources(await requestReader('listSources')));
  }

  function openNative(section) {
    run(async () => {
      openedNative.current = true;
      try {
        await requestReader('openNative', { section });
      } catch (failure) {
        openedNative.current = false;
        throw failure;
      }
    });
  }

  function addToShelf() {
    run(async () => {
      await requestReader('addShelf');
      setCatalog(current => ({ ...current, inShelf: true }));
      setDownloadMessage('已加入书架。');
    });
  }

  function saveLayout(config) {
    run(async () => setLayout(await requestReader('saveLayout', { config })));
  }

  function importBook(format) {
    run(async () => {
      const updated = await requestReader('importLocal', { format });
      if (updated !== null) {
        setBooks(updated);
        setShelfLoaded(true);
      }
    });
  }

  function open(index, startKind) {
    run(async () => {
      const next = await requestReader(view === 'shelf' ? 'openShelf' : 'open', { index });
      setCatalog(next);
      window.scrollTo(0, 0);
      if (startKind) await loadChapter(next.resumeIndex ?? 0, startKind);
    });
  }

  function refreshChapterCache() {
    return run(async () => {
      const { cachedIndexes, manualCachedIndexes } = await requestReader('refreshChapterCache');
      setCatalog(current => current && ({ ...current, cachedIndexes, manualCachedIndexes }));
    });
  }

  function download(index) {
    run(async () => {
      const { reused } = await requestReader('downloadChapter', { index });
      setCatalog(current => ({
        ...current,
        inShelf: true,
        cachedIndexes: [...new Set([...(current.cachedIndexes ?? []), index])],
        manualCachedIndexes: [...new Set([...(current.manualCachedIndexes ?? []), index])]
      }));
      setDownloadMessage(reused ? '已将本章标记为手动下载。' : '本章已下载，可从书架离线阅读。');
    });
  }

  function rememberPosition(position) {
    if (inFlight.current || !catalog.inShelf || chapter.mediaKind) return;
    positionSave.current = positionSave.current
      .then(() => requestReader('savePosition', { index: chapterIndex, position }))
      .catch(failure => setError(failure.message));
  }

  async function loadChapter(index, startKind) {
    const next = await requestReader('chapter', { index });
    setChapter(next);
    setChapterIndex(index);
    const blocks = next.blocks ?? [];
    const audioIndex = blocks.findIndex(block => block.kind === 'audio');
    const visualKind = startKind === 'image' || next.mediaKind === 'comic' || next.mediaKind === 'image' ||
      (next.mediaKind === 'mixed' && blocks.every(block => ['image', 'text'].includes(block.kind))) ? 'image' : 'video';
    const visualIndex = blocks.findIndex(block => block.kind === visualKind ||
      (visualKind === 'video' && block.kind === 'media'));
    if (!next.mediaKind || audioIndex !== -1 || visualIndex !== -1) {
      setCatalog(current => ({ ...current, resumeIndex: index,
        cachedIndexes: next.cacheKind ? [...new Set([...(current.cachedIndexes ?? []), index])] : current.cachedIndexes,
        manualCachedIndexes: next.cacheKind === 'manual' ?
          [...new Set([...(current.manualCachedIndexes ?? []), index])] : current.manualCachedIndexes
      }));
    }
    if (next.chapterToken === undefined) return;
    if (audioIndex !== -1 && (startKind === 'audio' || (!startKind && next.mediaKind === 'audio'))) {
      await requestReader('playAudio', { index: audioIndex, chapterToken: next.chapterToken });
    } else if (visualIndex !== -1 && (startKind === visualKind || ['comic', 'image', 'video', 'media'].includes(next.mediaKind) ||
      (!startKind && visualKind === 'image'))) {
      await requestReader('openVisual', { index: visualIndex, chapterToken: next.chapterToken });
    } else if (startKind) {
      setError('本章没有可打开的对应媒体，可返回目录选择其他章节。');
    }
  }

  function read(index, position) {
    if (position !== undefined) rememberPosition(position);
    run(() => loadChapter(index));
  }

  useEffect(() => {
    if (!chapter || !catalog) return;
    const switchChapter = event => {
      const target = chapterIndex + event.detail;
      if ((event.detail === 1 || event.detail === -1) && target >= 0 && target < catalog.chapters.length) read(target);
    };
    window.addEventListener('legado-visual-chapter', switchChapter);
    return () => window.removeEventListener('legado-visual-chapter', switchChapter);
  }, [chapter, chapterIndex, catalog]);

  const feedback = (
    <>
      {busy && <p role="status">正在加载…</p>}
      {error && <p role="alert">{error}</p>}
      {downloadMessage && <p role="status">{downloadMessage}</p>}
    </>
  );

  if (chapter && catalog) {
    return (
      <Reader title={catalog.title} chapter={chapter} chapterIndex={chapterIndex}
        chapterTitles={catalog.chapters} onSelect={read} busy={busy} feedback={feedback}
        onPlayAudio={chapter.chapterToken === undefined ? undefined : index =>
          run(() => requestReader('playAudio', { index, chapterToken: chapter.chapterToken }))}
        onOpenVisual={chapter.chapterToken === undefined ? undefined : index =>
          run(() => requestReader('openVisual', { index, chapterToken: chapter.chapterToken, selectBlock: true }))}
        onReadAloud={chapter.chapterToken === undefined ? undefined : () =>
          run(() => requestReader('readAloud', { chapterToken: chapter.chapterToken }))}
        layout={layout} onSaveLayout={saveLayout} onPosition={chapter.mediaKind ? undefined : rememberPosition}
        onBack={position => {
          rememberPosition(position);
          setChapter(null);
          setError('');
          if (catalog.cachedIndexes !== undefined && !catalog.mediaKind) refreshChapterCache();
        }} backLabel="目录" />
    );
  }
  return (
    <>
      <header className="bar library-bar">
        <span className="brand">氢阅读</span>
        {!catalog && view === 'shelf' && <button className="back" disabled={!ready || busy}
          onClick={showSearch}>搜索书籍</button>}
      </header>
      <main className="shelf library">
        {catalog ? (
          <>
            <button className="back" disabled={busy}
              onClick={() => { setCatalog(null); setError(''); setDownloadMessage(''); }}>
              ← {view === 'shelf' ? '书架' : '搜索结果'}
            </button>
            <h1>{catalog.title}</h1>
            <div className="shelf-actions">
              {catalog.mediaKind ? <button className="primary" disabled={busy}
                onClick={() => run(() => loadChapter(catalog.resumeIndex ?? 0, catalog.mediaKind))}>
                {catalog.resumeIndex === undefined ? '' : '继续'}{catalog.mediaKind === 'image' ? '阅读' : '播放'}
              </button> : catalog.resumeIndex !== undefined && <button className="primary" disabled={busy}
                onClick={() => read(catalog.resumeIndex)}>继续阅读</button>}
              {!catalog.inShelf && <button className="primary" disabled={busy}
                onClick={addToShelf}>加入书架</button>}
            </div>
            <h2>目录</h2>
            {catalog.cachedIndexes !== undefined && !catalog.mediaKind && <button className="back" disabled={busy}
              onClick={refreshChapterCache}>刷新缓存状态</button>}
            {feedback}
            <ul className="reader-list">
              {catalog.chapters.map((title, index) => {
                const cached = catalog.cachedIndexes?.includes(index);
                const manual = catalog.manualCachedIndexes?.includes(index);
                return (
                  <li className="reader-chapter-row" key={index}>
                    <button disabled={busy} onClick={() => read(index)}>
                      {title}{cached && <small>{manual ? '已下载' : '已缓存'}</small>}
                    </button>
                    {catalog.canDownload && !manual &&
                      <button className="chapter-download" disabled={busy}
                        aria-label={'下载 ' + title} onClick={() => download(index)}>下载</button>}
                  </li>
                );
              })}
            </ul>
          </>
        ) : view === 'shelf' ? (
          <>
            <h1>书架</h1>
            <div className="shelf-actions">
              <button className="primary" disabled={!ready || busy} onClick={() => importBook('txt')}>导入 TXT</button>
              <button className="primary" disabled={!ready || busy} onClick={() => importBook('epub')}>导入 EPUB</button>
            </div>
            {!ready && <p role="status">正在连接阅读容器…</p>}
            {feedback}
            {ready && !busy && error &&
              <button className="back" onClick={() => loadShelf(true)}>重新读取书架</button>}
            {shelfLoaded && books.length === 0 && <p>书架暂无书籍。</p>}
            <ul className="book-grid">
              {books.map(book => (
                <li key={book.index}>
                  <button className="book-tile" disabled={busy} onClick={() => open(book.index)}>
                    <span className="tile-cover" aria-hidden="true">{book.title}</span>
                    <strong>{book.title}</strong>
                    {book.author && <small>{book.author}</small>}
                  </button>
                  {book.mediaKind && <button className="back shelf-play" disabled={busy}
                    aria-label={(book.mediaKind === 'image' ? '阅读 ' : '播放 ') + book.title}
                    onClick={() => open(book.index, book.mediaKind)}>{book.mediaKind === 'image' ? '阅读' : '播放'}</button>}
                </li>
              ))}
            </ul>
          </>
        ) : (
          <>
            <button className="back" disabled={busy}
              onClick={() => { setView('shelf'); loadShelf(); }}>← 书架</button>
            <h1>搜索书籍</h1>
            <label className="source-select">书源
              <select value={sourceIndex} disabled={busy || sources.length === 0} onChange={event => {
                setSourceIndex(Number(event.target.value));
                setResults([]);
                setSearched(false);
                setError('');
              }}>
                {sources.map(source => <option key={source.index} value={source.index}>{source.title}</option>)}
              </select>
            </label>
            <form className="reader-search" onSubmit={search}>
              <input aria-label="书名或作者" placeholder="书名或作者" value={keyword}
                maxLength={120} onChange={event => setKeyword(event.target.value)} />
              <button className="primary" disabled={busy || sources.length === 0 || !keyword.trim()}>搜索</button>
            </form>
            {feedback}
            {!busy && sources.length === 0 && <button className="back" onClick={showSearch}>重新读取书源</button>}
            {searched && results.length === 0 && <p>没有找到匹配的书籍。</p>}
            <ul className="reader-list">
              {results.map(book => (
                <li key={book.index}>
                  <button disabled={busy} onClick={() => open(book.index)}>
                    {book.title}{book.author && <small>{book.author}</small>}
                  </button>
                </li>
              ))}
            </ul>
          </>
        )}
      </main>
      {!catalog && <nav className="library-tabs" aria-label="主导航">
        <button aria-current={view === 'shelf' ? 'page' : undefined} disabled={!ready || busy}
          onClick={() => { setView('shelf'); loadShelf(); }}>书架</button>
        <button disabled={!ready || busy} onClick={() => openNative('explore')}>发现</button>
        <button disabled={!ready || busy} onClick={() => openNative('sources')}>书源</button>
        <button disabled={!ready || busy} onClick={() => openNative('settings')}>我的</button>
      </nav>}
    </>
  );
}
