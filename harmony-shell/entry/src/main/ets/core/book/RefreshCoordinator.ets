import { Book, BookChapter, copyBook } from './Book';

export interface ShelfCatalogRefreshSummary {
  total: number;
  updated: number;
  failed: number;
  skipped: number;
  cancelled: boolean;
  firstError: string;
}

/** Merge source-derived fields onto the current row so progress can advance while a request runs. */
export function mergeShelfCatalog(current: Book, draft: Book, chapters: BookChapter[]): Book {
  const book: Book = copyBook(current);
  book.tocUrl = draft.tocUrl;
  book.name = draft.name;
  book.author = draft.author;
  book.kind = draft.kind;
  book.rating = draft.rating ?? current.rating;
  book.coverUrl = draft.coverUrl;
  book.intro = draft.intro;
  book.wordCount = draft.wordCount;
  book.variable = draft.variable;
  book.infoHtml = draft.infoHtml;
  book.tocHtml = draft.tocHtml;
  book.downloadUrls = draft.downloadUrls?.slice();
  book.totalChapterNum = chapters.length;
  for (let index: number = chapters.length - 1; index >= 0; index--) {
    if (!chapters[index].isVolume) {
      book.latestChapterTitle = chapters[index].title;
      break;
    }
  }
  book.lastCheckTime = Date.now();
  if (book.totalChapterNum > current.totalChapterNum) {
    book.lastCheckCount = book.totalChapterNum - current.totalChapterNum;
    book.latestChapterTime = book.lastCheckTime;
  }
  return book;
}

/** The application decides which online books can load and which current rows can be committed. */
export async function refreshShelfCatalogs(books: Book[], load: (draft: Book) => Promise<BookChapter[] | null>,
  apply: (original: Book, draft: Book, chapters: BookChapter[]) => Promise<boolean>,
  isCurrent: () => boolean): Promise<ShelfCatalogRefreshSummary> {
  const summary: ShelfCatalogRefreshSummary = {
    total: books.length, updated: 0, failed: 0, skipped: 0, cancelled: false, firstError: ''
  };
  for (const book of books) {
    if (!isCurrent()) {
      summary.cancelled = true;
      break;
    }
    if (!book.canUpdate) {
      summary.skipped++;
      continue;
    }
    try {
      const draft: Book = copyBook(book);
      draft.downloadUrls = book.downloadUrls?.slice();
      const chapters: BookChapter[] | null = await load(draft);
      if (!isCurrent()) {
        summary.cancelled = true;
        break;
      }
      if (chapters === null) {
        summary.skipped++;
        continue;
      }
      if (!chapters.some(chapter => !chapter.isVolume)) {
        throw new Error('未取得可阅读的目录');
      }
      if (await apply(book, draft, chapters)) summary.updated++;
      else summary.skipped++;
    } catch (error) {
      if (!isCurrent()) {
        summary.cancelled = true;
        break;
      }
      summary.failed++;
      if (summary.firstError.length === 0) {
        summary.firstError = error instanceof Error ? error.message : String(error);
      }
    }
  }
  return summary;
}

async function refreshActiveView<T>(load: () => Promise<T>, apply: (value: T) => Promise<void>,
  isCurrent: () => boolean): Promise<boolean> {
  if (!isCurrent()) return false;
  let value: T;
  try {
    value = await load();
  } catch (error) {
    if (!isCurrent()) return false;
    throw new Error(error instanceof Error ? error.message : String(error));
  }
  if (!isCurrent()) return false;
  await apply(value);
  return true;
}

export async function refreshCurrentChapter<T>(load: () => Promise<T>, apply: (value: T) => Promise<void>,
  isCurrent: () => boolean): Promise<boolean> {
  return refreshActiveView(load, apply, isCurrent);
}

export async function refreshSourceDetails<T>(load: () => Promise<T>, apply: (value: T) => Promise<void>,
  isCurrent: () => boolean): Promise<boolean> {
  return refreshActiveView(load, apply, isCurrent);
}
