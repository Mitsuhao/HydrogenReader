import { useEffect, useLayoutEffect, useRef, useState } from 'react';
import { createRoot } from 'react-dom/client';
import { sampleBook } from './sample-book.js';
import { hasReaderBridge } from './reader-bridge.js';
import { OnlineReader } from './online-reader.jsx';
import './reader.css';

const shelfHash = '#shelf';
const chapterHash = (index) => '#chapter/' + (index + 1);

// Hash 路由在浏览器和 rawfile 中都指向同一个入口，也支持直接刷新章节。
function readChapterIndex() {
  const match = /^#chapter\/([1-9][0-9]*)$/.exec(window.location.hash);
  if (match) {
    const index = Number(match[1]) - 1;
    if (index < sampleBook.chapters.length) return index;
  }
  return null;
}

function Shelf() {
  return (
    <>
      <header className="bar">
        <span className="brand">氢阅读</span>
      </header>
      <main className="shelf" aria-labelledby="shelf-title">
        <h1 id="shelf-title">书架</h1>
        <article className="book">
          <div className="book-spine" aria-hidden="true" />
          <div className="book-content">
            <h2>{sampleBook.title}</h2>
            <p>离线样章 · {sampleBook.chapters.length} 章</p>
            <a className="primary" href={chapterHash(0)}>开始阅读</a>
          </div>
        </article>
      </main>
    </>
  );
}

function Reader({ title, chapter, chapterIndex, chapterTitles, onSelect, onBack, busy, feedback,
  backLabel = '书架', layout, onSaveLayout, onPosition, onPlayAudio, onOpenVisual, onReadAloud }) {
  const lastIndex = chapterTitles.length - 1;
  const article = useRef(null);
  const positionHandler = useRef(onPosition);
  const [editing, setEditing] = useState(false);
  const hasText = !chapter.mediaKind || chapter.mediaKind === 'mixed';
  const paged = hasText && layout?.pageMode === 1;
  useLayoutEffect(() => {
    if (!layout || !article.current) return;
    const style = article.current.style;
    style.setProperty('--reading-font', layout.fontSize + 'px');
    style.setProperty('--reading-line', String(layout.lineSpacing));
    style.setProperty('--reading-gap', layout.paragraphSpacing + 'px');
  }, [layout]);
  useLayoutEffect(() => {
    // DOM 和字体尺寸已经更新，再从原生书架恢复当前章节的相对位置。
    const range = Math.max(0, document.documentElement.scrollHeight - window.innerHeight);
    window.scrollTo(0, range * (chapter.position ?? 0));
  }, [chapter, chapterIndex]);
  useLayoutEffect(() => { positionHandler.current = onPosition; }, [onPosition]);
  useEffect(() => {
    let timer;
    const onScroll = () => {
      clearTimeout(timer);
      timer = setTimeout(() => positionHandler.current?.(readPosition()), 650);
    };
    window.addEventListener('scroll', onScroll, { passive: true });
    return () => {
      clearTimeout(timer);
      window.removeEventListener('scroll', onScroll);
    };
  }, [chapter]);

  function readPosition() {
    const range = document.documentElement.scrollHeight - window.innerHeight;
    return range > 0 ? Math.min(1, Math.max(0, window.scrollY / range)) : 0;
  }

  function chooseChapter(index) {
    onSelect(index, readPosition());
  }

  function turnScreen(direction) {
    const scroller = document.scrollingElement;
    if (!scroller) return;
    const remaining = scroller.scrollHeight - window.innerHeight - window.scrollY;
    if (direction > 0 && remaining < 2 && chapterIndex < lastIndex) chooseChapter(chapterIndex + 1);
    else if (direction < 0 && window.scrollY < 2 && chapterIndex > 0) chooseChapter(chapterIndex - 1);
    else window.scrollBy(0, direction * Math.max(80, window.innerHeight - 160));
  }
  return (
    <div className={'reading-view theme-' + (layout?.themeIndex ?? 0) + (paged ? ' paged' : '')}>
      <header className="bar reader-bar">
        {onBack ? (
          <button className="back" disabled={busy} onClick={() => onBack(readPosition())}>← {backLabel}</button>
        ) : <a className="back" href={shelfHash}><span aria-hidden="true">←</span> {backLabel}</a>}
        <label className="chapter-picker">
          章节
          <select value={chapterIndex} disabled={busy} onChange={(event) => chooseChapter(Number(event.target.value))}>
            {chapterTitles.map((chapterTitle, index) => (
              <option key={index} value={index}>{chapterTitle}</option>
            ))}
          </select>
        </label>
        {layout && onSaveLayout && hasText &&
          <button className="back" disabled={busy}
          aria-expanded={editing} onClick={() => setEditing(open => !open)}>排版</button>}
      </header>
      {/* 从正文中段打开排版或切章失败时，反馈和控件仍停在顶部操作栏下方。 */}
      <aside className="reader-tools">
        {feedback}
        {editing && hasText && <LayoutEditor key={JSON.stringify(layout)} layout={layout} disabled={busy}
          onSave={onSaveLayout} />}
      </aside>
      <main className="reading" aria-labelledby="chapter-title">
        <p className="book-title">{title}</p>
        <h1 id="chapter-title">{chapter.title}</h1>
        {onReadAloud && (chapter.paragraphs.length > 0 || chapter.blocks?.some(block => block.kind === 'text')) &&
          <button className="back" type="button" disabled={busy} onClick={onReadAloud}>朗读</button>}
        <article className="chapter" ref={article}>
          {chapter.mediaKind
            ? <MediaChapter chapter={chapter} onPlayAudio={onPlayAudio} onOpenVisual={onOpenVisual} busy={busy} />
            : chapter.paragraphs.map((paragraph, index) => <p key={index}>{paragraph.trimStart()}</p>)}
        </article>
        <nav className="navigation" aria-label="章节导航">
          <button type="button" disabled={busy || chapterIndex === 0}
            onClick={() => chooseChapter(chapterIndex - 1)}>上一章</button>
          <span aria-live="polite">{chapterIndex + 1} / {chapterTitles.length}</span>
          <button type="button" disabled={busy || chapterIndex === lastIndex}
            onClick={() => chooseChapter(chapterIndex + 1)}>下一章</button>
        </nav>
      </main>
      {paged && <nav className="screen-controls" aria-label="屏幕翻页">
        <button className="back" disabled={busy} onClick={() => turnScreen(-1)}>上一屏</button>
        <button className="back" disabled={busy} onClick={() => turnScreen(1)}>下一屏</button>
      </nav>}
    </div>
  );
}

const mediaLabels = { comic: '漫画', image: '图片', audio: '音频', video: '视频', media: '音视频', mixed: '混合内容' };

function MediaChapter({ chapter, onPlayAudio, onOpenVisual, busy }) {
  const actionFor = kind => kind === 'image' ? '查看图片' : kind === 'video' ? '播放视频' : '打开媒体';
  return <>
    {chapter.blocks.map((block, index) => {
      if (block.kind === 'text') return <div className="media-chapter-text" key={index}>{block.text}</div>;
      const action = block.kind === 'audio' ? onPlayAudio : onOpenVisual;
      return <div className="media-chapter-item" key={index}>
        {action ? <button className="primary" type="button" disabled={busy} onClick={() => action(index)}>
          {block.kind === 'audio' ? '播放音频' : actionFor(block.kind)}
        </button> : mediaLabels[block.kind]}
      </div>;
    })}
  </>;
}

function LayoutEditor({ layout, onSave, disabled }) {
  const [draft, setDraft] = useState(layout);
  const update = (key, value) => setDraft(current => ({ ...current, [key]: Number(value) }));
  return <form className="layout-editor" onSubmit={event => { event.preventDefault(); onSave(draft); }}>
    <label>字号 <input type="number" min="14" max="36" required value={draft.fontSize}
      onChange={event => update('fontSize', event.target.value)} /></label>
    <label>行距 <input type="number" min="1.2" max="2.4" step="0.1" required value={draft.lineSpacing}
      onChange={event => update('lineSpacing', event.target.value)} /></label>
    <label>段距 <input type="number" min="0" max="32" required value={draft.paragraphSpacing}
      onChange={event => update('paragraphSpacing', event.target.value)} /></label>
    <label>主题 <select value={draft.themeIndex} onChange={event => update('themeIndex', event.target.value)}>
      <option value={0}>跟随系统</option><option value={1}>暖色</option>
      <option value={2}>护眼</option><option value={3}>夜间</option>
    </select></label>
    <label>阅读方式 <select value={draft.pageMode} onChange={event => update('pageMode', event.target.value)}>
      <option value={0}>滚动</option><option value={1}>按屏翻页</option>
    </select></label>
    <button className="primary" disabled={disabled} type="submit">保存排版</button>
  </form>;
}

function App() {
  const [chapterIndex, setChapterIndex] = useState(readChapterIndex);

  useEffect(() => {
    const update = () => setChapterIndex(readChapterIndex());
    window.addEventListener('hashchange', update);
    return () => window.removeEventListener('hashchange', update);
  }, []);

  useEffect(() => {
    const chapter = chapterIndex === null ? null : sampleBook.chapters[chapterIndex];
    document.title = chapter ? chapter.title + ' · ' + sampleBook.title : '书架 · 氢阅读';
    window.scrollTo(0, 0);
  }, [chapterIndex]);

  if (chapterIndex === null) return <Shelf />;
  return <Reader title={sampleBook.title} chapter={sampleBook.chapters[chapterIndex]} chapterIndex={chapterIndex}
    chapterTitles={sampleBook.chapters.map(chapter => chapter.title)}
    onSelect={index => { window.location.hash = chapterHash(index); }} />;
}

createRoot(document.getElementById('root')).render(hasReaderBridge ? <OnlineReader Reader={Reader} /> : <App />);
