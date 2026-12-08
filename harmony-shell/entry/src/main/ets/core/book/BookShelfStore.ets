import { common } from '@kit.AbilityKit';
import { preferences, relationalStore } from '@kit.ArkData';
import { Book, MixedChapterPosition, copyBook } from './Book';

const STORE_NAME: string = 'legado_bookshelf';
const BOOKS_KEY: string = 'books';
const SHELF_DATABASE: string = 'legado_bookshelf.db';
const BOOK_ROWS: string = 'shelf_books';

interface BookReadingPosition {
  durChapterTitle?: string;
  durChapterTocTitle?: string;
  durChapterIndex: number;
  durVolumeIndex: number;
  chapterInVolumeIndex: number;
  durChapterPos: number;
  durChapterTextOffset?: number;
  durChapterPageMode?: number;
  durChapterMixedPosition?: MixedChapterPosition;
  durChapterTime: number;
  webChapterIndex?: number;
  webChapterPosition?: number;
  epubChapterResource?: string;
  epubLocation?: string;
}

function readingPosition(book: Book): BookReadingPosition {
  return {
    durChapterTitle: book.durChapterTitle, durChapterTocTitle: book.durChapterTocTitle,
    durChapterIndex: book.durChapterIndex, durVolumeIndex: book.durVolumeIndex,
    chapterInVolumeIndex: book.chapterInVolumeIndex, durChapterPos: book.durChapterPos,
    durChapterTextOffset: book.durChapterTextOffset, durChapterPageMode: book.durChapterPageMode,
    durChapterMixedPosition: book.durChapterMixedPosition, durChapterTime: book.durChapterTime, webChapterIndex: book.webChapterIndex,
    webChapterPosition: book.webChapterPosition, epubChapterResource: book.epubChapterResource,
    epubLocation: book.epubLocation
  };
}

function applyPosition(book: Book, position: BookReadingPosition): void {
  book.durChapterTitle = position.durChapterTitle;
  book.durChapterTocTitle = position.durChapterTocTitle;
  book.durChapterIndex = position.durChapterIndex;
  book.durVolumeIndex = position.durVolumeIndex;
  book.chapterInVolumeIndex = position.chapterInVolumeIndex;
  book.durChapterPos = position.durChapterPos;
  book.durChapterTextOffset = position.durChapterTextOffset;
  book.durChapterPageMode = position.durChapterPageMode;
  book.durChapterMixedPosition = position.durChapterMixedPosition;
  book.durChapterTime = position.durChapterTime;
  book.webChapterIndex = position.webChapterIndex;
  book.webChapterPosition = position.webChapterPosition;
  book.epubChapterResource = position.epubChapterResource;
  book.epubLocation = position.epubLocation;
}

function identity(book: Book): string {
  return JSON.stringify([book.origin, book.bookUrl]);
}

export class BookShelfStore {
  private static database: Promise<relationalStore.RdbStore> | null = null;
  private static pending: Promise<void> = Promise.resolve();
  private readonly context: common.UIAbilityContext;

  constructor(context: common.UIAbilityContext) {
    this.context = context;
  }

  loadBooks(): Promise<Book[]> {
    return this.enqueue(async (db: relationalStore.RdbStore): Promise<Book[]> => {
      return this.readBooks(await db.querySql('SELECT book, reading FROM shelf_books ORDER BY shelf_index'));
    });
  }

  loadBook(book: Book): Promise<Book | null> {
    const origin = book.origin;
    const url = book.bookUrl;
    return this.enqueue((db: relationalStore.RdbStore): Promise<Book | null> => this.findBook(db, origin, url));
  }

  /** Full shelf mutations commit together. A backup restore can explicitly replace prior reading positions. */
  saveBooks(books: Book[], preserveNewerProgress: boolean = false): Promise<Book[]> {
    const snapshots = books.map((book: Book): Book => copyBook(book));
    return this.enqueue(async (db: relationalStore.RdbStore): Promise<Book[]> => {
      if (preserveNewerProgress && snapshots.length > 0) {
        const existing = this.readBooks(await db.querySql('SELECT book, reading FROM shelf_books'));
        const positions = new Map<string, Book>();
        for (const book of existing) positions.set(identity(book), book);
        for (const book of snapshots) {
          const saved = positions.get(identity(book));
          if (saved !== undefined && saved.durChapterTime >= book.durChapterTime) applyPosition(book, readingPosition(saved));
        }
      }
      const transaction = await db.createTransaction();
      try {
        await transaction.execute('DELETE FROM shelf_books');
        await this.insertBooks(transaction, snapshots);
        await transaction.commit();
      } catch (error) {
        await transaction.rollback().catch(() => {});
        throw new Error(error instanceof Error ? error.message : String(error));
      }
      return snapshots;
    });
  }

  /** Store only this book's locator. The chapter-open path may also have fresh catalog/cache metadata. */
  saveReadingProgress(book: Book, updateCatalog: boolean = false): Promise<Book | null> {
    const incoming = this.toSnapshot(book);
    return this.enqueue(async (db: relationalStore.RdbStore): Promise<Book | null> => {
      const saved = await this.findBook(db, incoming.origin, incoming.bookUrl);
      if (saved === null) return null;
      if (incoming.durChapterTime < saved.durChapterTime) return saved;
      const previous = JSON.stringify(readingPosition(saved));
      const position = readingPosition(incoming);
      const serialized = JSON.stringify(position);
      const catalogChanged = updateCatalog && (saved.tocUrl !== incoming.tocUrl ||
        saved.totalChapterNum !== incoming.totalChapterNum || saved.variable !== incoming.variable ||
        (incoming.cacheDir !== undefined && (saved.cacheDir !== incoming.cacheDir ||
          saved.cachedChapterCount !== incoming.cachedChapterCount)));
      if (catalogChanged) {
        saved.tocUrl = incoming.tocUrl;
        saved.totalChapterNum = incoming.totalChapterNum;
        saved.variable = incoming.variable;
        if (incoming.cacheDir !== undefined) {
          saved.cacheDir = incoming.cacheDir;
          saved.cachedChapterCount = incoming.cachedChapterCount;
        }
        await db.executeSql('UPDATE shelf_books SET book = ?, reading = ? WHERE origin = ? AND url = ?',
          [JSON.stringify(saved), serialized, incoming.origin, incoming.bookUrl]);
      } else if (previous !== serialized) {
        await db.executeSql('UPDATE shelf_books SET reading = ? WHERE origin = ? AND url = ?',
          [serialized, incoming.origin, incoming.bookUrl]);
      }
      applyPosition(saved, position);
      return saved;
    });
  }

  private enqueue<T>(action: (db: relationalStore.RdbStore) => Promise<T>): Promise<T> {
    const result = BookShelfStore.pending.then(async (): Promise<T> => {
      if (BookShelfStore.database === null) {
        BookShelfStore.database = this.open().catch((error: Error) => {
          BookShelfStore.database = null;
          throw error;
        });
      }
      return action(await BookShelfStore.database);
    });
    BookShelfStore.pending = result.then(() => {}, () => {});
    return result;
  }

  private async open(): Promise<relationalStore.RdbStore> {
    const db = await relationalStore.getRdbStore(this.context,
      { name: SHELF_DATABASE, securityLevel: relationalStore.SecurityLevel.S1 });
    await db.executeSql('CREATE TABLE IF NOT EXISTS shelf_books (origin TEXT NOT NULL, url TEXT NOT NULL, ' +
      'shelf_index INTEGER NOT NULL, book TEXT NOT NULL, reading TEXT NOT NULL DEFAULT \'\', PRIMARY KEY (origin, url))');
    await db.executeSql('CREATE TABLE IF NOT EXISTS shelf_migration (id INTEGER PRIMARY KEY)');
    const status = await db.querySql('SELECT id FROM shelf_migration WHERE id = 1');
    const migrated = status.rowCount > 0;
    status.close();
    if (migrated) return db;

    const legacy = await preferences.getPreferences(this.context, STORE_NAME);
    const parsed = JSON.parse(legacy.getSync(BOOKS_KEY, '[]') as string) as Book[];
    if (!Array.isArray(parsed)) throw new Error('书架数据格式错误：根节点不是数组');
    const books: Book[] = [];
    const seen = new Set<string>();
    for (const book of parsed) {
      if (!this.isBookRecord(book) || seen.has(identity(book))) continue;
      seen.add(identity(book));
      books.push(this.toSnapshot(book));
    }
    // Keep the old Preferences intact. The rows and the marker become visible together.
    const transaction = await db.createTransaction();
    try {
      await this.insertBooks(transaction, books);
      await transaction.execute('INSERT INTO shelf_migration (id) VALUES (1)');
      await transaction.commit();
    } catch (error) {
      await transaction.rollback().catch(() => {});
      throw new Error(error instanceof Error ? error.message : String(error));
    }
    return db;
  }

  private async insertBooks(transaction: relationalStore.Transaction, books: Book[]): Promise<void> {
    const rows = books.map((book: Book, index: number): relationalStore.ValuesBucket => ({
      origin: book.origin, url: book.bookUrl, shelf_index: index, book: JSON.stringify(this.toSnapshot(book))
    }));
    for (let start = 0; start < rows.length; start += 128) {
      await transaction.batchInsert(BOOK_ROWS, rows.slice(start, start + 128));
    }
  }

  private async findBook(db: relationalStore.RdbStore, origin: string, url: string): Promise<Book | null> {
    const rows = await db.querySql('SELECT book, reading FROM shelf_books WHERE origin = ? AND url = ?', [origin, url]);
    return this.readBooks(rows)[0] ?? null;
  }

  private readBooks(rows: relationalStore.ResultSet): Book[] {
    const books: Book[] = [];
    try {
      while (rows.goToNextRow()) {
        const book = JSON.parse(rows.getString(0)) as Book;
        const position = rows.getString(1);
        if (position.length > 0) applyPosition(book, JSON.parse(position) as BookReadingPosition);
        books.push(book);
      }
      return books;
    } finally {
      rows.close();
    }
  }

  private isBookRecord(book: Book): boolean {
    return book !== null && typeof book.bookUrl === 'string' && book.bookUrl.length > 0 &&
      typeof book.origin === 'string' && book.origin.length > 0 && typeof book.name === 'string';
  }

  private toSnapshot(book: Book): Book {
    const snapshot = copyBook(book);
    snapshot.infoHtml = undefined;
    snapshot.tocHtml = undefined;
    return snapshot;
  }
}

/** 书源地址与书籍地址共同构成身份，防止不同来源的同名或同路径书籍串书。 */
export function isSameBook(left: Book, right: Book): boolean {
  return left.origin === right.origin && left.bookUrl === right.bookUrl;
}
