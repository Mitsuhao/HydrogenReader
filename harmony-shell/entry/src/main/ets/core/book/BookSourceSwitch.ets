import { Book, BookChapter, copyBook } from './Book';
import { isSameBook } from './BookShelfStore';

function normalizedTitle(value: string): string {
  return value.normalize('NFKC').toLowerCase().replace(/[\s\p{P}]+/gu, '');
}

export function sourceSwitchMatches(name: string, author: string, candidateName: string, candidateAuthor: string): boolean {
  const title = normalizedTitle(name);
  const originalAuthor = normalizedTitle(author.replace(/^\s*作者\s*[:：]\s*/, ''));
  const otherAuthor = normalizedTitle(candidateAuthor.replace(/^\s*作者\s*[:：]\s*/, ''));
  return title.length > 0 && title === normalizedTitle(candidateName) &&
    (!originalAuthor || !otherAuthor || originalAuthor === otherAuthor);
}

function savedDirectoryTitle(book: Book): string {
  const title = typeof book.durChapterTocTitle === 'string' ? normalizedTitle(book.durChapterTocTitle) : '';
  return title || normalizedTitle(book.durChapterTitle ?? '');
}

export function suggestSourceSwitchChapter(book: Book, chapters: BookChapter[]): BookChapter | null {
  const readable = chapters.filter((chapter: BookChapter): boolean => !chapter.isVolume);
  const title = savedDirectoryTitle(book);
  if (!title) return book.durChapterTime <= 0 ? readable[0] ?? null : null;
  const matches = readable.filter((chapter: BookChapter): boolean => normalizedTitle(chapter.title) === title);
  return matches.length === 1 ? matches[0] : null;
}

/** Match saved progress against a refreshed directory without guessing between duplicate titles. */
export function findSavedChapterIndex(book: Book, chapters: BookChapter[]): number {
  if (book.durChapterTime <= 0) return -1;
  const title = savedDirectoryTitle(book);
  if (!title) return -1;
  let match = -1;
  for (let index = 0; index < chapters.length; index++) {
    const chapter = chapters[index];
    if (chapter.isVolume || normalizedTitle(chapter.title) !== title) continue;
    if (match >= 0) return -1;
    match = index;
  }
  return match;
}

export function stageSourceSwitch(shelf: Book[], original: Book, candidate: Book,
  chapters: BookChapter[], chapter: BookChapter): Book[] {
  const saved = shelf.find((book: Book): boolean => isSameBook(book, original));
  if (saved === undefined) throw new Error('原书已离开书架，请重新打开书籍');
  if (candidate.origin === saved.origin || shelf.some((book: Book): boolean => isSameBook(book, candidate))) {
    throw new Error('目标书籍已在书架，现有两份进度均已保留');
  }
  if (chapter.isVolume || chapter.bookUrl !== candidate.bookUrl ||
    !chapters.some((item: BookChapter): boolean => item.index === chapter.index && item.url === chapter.url)) {
    throw new Error('请选择新书源的正文章节');
  }
  const next: Book = copyBook(candidate);
  next.group = saved.group;
  next.order = saved.order;
  next.customTag = saved.customTag;
  next.customCoverUrl = saved.customCoverUrl;
  next.customIntro = saved.customIntro;
  next.canUpdate = saved.canUpdate;
  next.useReplaceRule = saved.useReplaceRule;
  next.totalChapterNum = chapters.length;
  next.durChapterIndex = chapter.index;
  next.durChapterTitle = chapter.title;
  next.durChapterTocTitle = chapter.title;
  next.durChapterPos = 0;
  next.durChapterTextOffset = undefined;
  next.durChapterPageMode = undefined;
  next.durChapterMixedPosition = undefined;
  next.durChapterTime = saved.durChapterTime;
  next.durVolumeIndex = 0;
  next.chapterInVolumeIndex = 0;
  next.webChapterIndex = undefined;
  next.webChapterPosition = undefined;
  next.cacheDir = undefined;
  next.cachedChapterCount = 0;
  return shelf.map((book: Book): Book => isSameBook(book, saved) ? next : book);
}
