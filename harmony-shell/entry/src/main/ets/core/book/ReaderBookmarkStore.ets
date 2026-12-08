import { common } from '@kit.AbilityKit';
import { preferences } from '@kit.ArkData';
import { ReaderBookmark } from './ReaderBookmark';

const STORE_NAME = 'legado_reader_bookmarks';
const KEY = 'bookmarks';

export class ReaderBookmarkStore {
  private readonly context: common.UIAbilityContext;

  constructor(context: common.UIAbilityContext) {
    this.context = context;
  }

  async load(): Promise<ReaderBookmark[]> {
    const store = await preferences.getPreferences(this.context, STORE_NAME);
    const raw = JSON.parse(store.getSync(KEY, '[]') as string) as ReaderBookmark[];
    if (!Array.isArray(raw) || raw.some((item: ReaderBookmark) => !this.isBookmark(item))) {
      throw new Error('本机书签数据格式错误');
    }
    return raw;
  }

  async save(items: ReaderBookmark[]): Promise<void> {
    const store = await preferences.getPreferences(this.context, STORE_NAME);
    const previous = store.getSync(KEY, '[]') as string;
    store.putSync(KEY, JSON.stringify(items));
    try {
      await store.flush();
    } catch (_) {
      store.putSync(KEY, previous);
      throw new Error('书签未保存，请重试');
    }
  }

  private isBookmark(item: ReaderBookmark): boolean {
    return !!item && typeof item.id === 'string' && typeof item.origin === 'string' &&
      typeof item.bookUrl === 'string' && typeof item.chapterUrl === 'string' &&
      typeof item.chapterTitle === 'string' && Number.isSafeInteger(item.chapterIndex) && item.chapterIndex >= 0 &&
      Number.isSafeInteger(item.offset) && item.offset >= 0 && typeof item.excerpt === 'string' &&
      typeof item.note === 'string' && Number.isFinite(item.createdAt);
  }
}
