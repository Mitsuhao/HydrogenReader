import { Book, BookChapter } from './Book';

export interface ReaderBookmark {
  id: string;
  origin: string;
  bookUrl: string;
  chapterUrl: string;
  chapterTitle: string;
  chapterIndex: number;
  offset: number;
  excerpt: string;
  note: string;
  createdAt: number;
}

export function bookmarksForBook(bookmarks: ReaderBookmark[], book: Book): ReaderBookmark[] {
  return bookmarks.filter((item: ReaderBookmark) => item.origin === book.origin && item.bookUrl === book.bookUrl)
    .sort((left: ReaderBookmark, right: ReaderBookmark) => right.createdAt - left.createdAt);
}

export function bookmarkChapter(bookmark: ReaderBookmark, chapters: BookChapter[]): BookChapter | null {
  const readable = chapters.filter((chapter: BookChapter) => !chapter.isVolume);
  const urlMatches = readable.filter((chapter: BookChapter) => chapter.url === bookmark.chapterUrl);
  if (urlMatches.length === 1) return urlMatches[0];
  const candidates = urlMatches.length > 0 ? urlMatches : readable;
  const titleMatches = candidates.filter((chapter: BookChapter) => chapter.title === bookmark.chapterTitle);
  if (titleMatches.length === 1) return titleMatches[0];
  if (urlMatches.length > 0) {
    return titleMatches.find((chapter: BookChapter) => chapter.index === bookmark.chapterIndex) ?? null;
  }
  return null;
}

/** Match the saved text near its old position when replacement rules or a source update shift it. */
export function bookmarkOffset(bookmark: ReaderBookmark, text: string): number {
  const original = Math.min(Math.max(0, bookmark.offset), Math.max(0, text.length - 1));
  const excerpt = bookmark.excerpt;
  if (!excerpt || text.startsWith(excerpt, original)) return original;
  const previous = text.lastIndexOf(excerpt, original);
  const next = text.indexOf(excerpt, original);
  if (previous < 0) return next < 0 ? original : next;
  return next >= 0 && next - original < original - previous ? next : previous;
}

export function paragraphForReaderOffset(paragraphs: string[], offset: number): number {
  let end = 0;
  for (let index = 0; index < paragraphs.length; index++) {
    end += paragraphs[index].length;
    if (offset < end) return index;
  }
  return Math.max(0, paragraphs.length - 1);
}

export function bookmarkExcerpt(text: string, offset: number): string {
  const end = offset + 96;
  const last = text.charCodeAt(end - 1);
  return text.slice(offset, last >= 0xD800 && last <= 0xDBFF ? end + 1 : end);
}
