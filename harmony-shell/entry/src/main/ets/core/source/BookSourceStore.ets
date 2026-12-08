import { common } from '@kit.AbilityKit';
import { preferences } from '@kit.ArkData';
import { fileIo } from '@kit.CoreFileKit';
import { util } from '@kit.ArkTS';
import { BookSource, MAX_BOOK_SOURCE_BYTES, normalizeBookSourceRules, parseBookSources, validateBookSources } from './BookSource';

const STORE_NAME: string = 'legado_book_sources';
const SOURCES_KEY: string = 'imported_sources';

/** 用户导入书源的原生持久化；内置 rawfile 回归样本不在此存储。 */
export class BookSourceStore {
  private readonly context: common.UIAbilityContext;

  constructor(context: common.UIAbilityContext) {
    this.context = context;
  }

  async loadSources(): Promise<BookSource[]> {
    const path = this.sourcePath();
    if (await fileIo.access(path)) {
      const size = (await fileIo.stat(path)).size;
      if (size < 2 || size > MAX_BOOK_SOURCE_BYTES) throw new Error('本机书源文件大小无效');
      const stored: BookSource[] = JSON.parse(await fileIo.readText(path)) as BookSource[];
      if (!Array.isArray(stored)) throw new Error('本机书源文件格式无效');
      return validateBookSources(stored).map((source: BookSource) => normalizeBookSourceRules(source, false));
    }
    const store: preferences.Preferences = await preferences.getPreferences(this.context, STORE_NAME);
    const json: string = store.getSync(SOURCES_KEY, '[]') as string;
    // 空数组是首次启动的有效状态，其余内容仍执行完整书源校验。
    if (json === '[]') {
      return [];
    }
    return parseBookSources(json, false);
  }

  /** 先写独立临时文件，再原子替换，失败时继续读取上一份列表。 */
  async saveSources(sources: BookSource[]): Promise<void> {
    const bytes = util.TextEncoder.create().encodeInto(JSON.stringify(validateBookSources(sources)));
    if (bytes.byteLength > MAX_BOOK_SOURCE_BYTES) throw new Error('书源数据超过 64 MiB');
    const path = this.sourcePath();
    const temporary = `${path}.${Date.now()}.${Math.floor(Math.random() * 1000000)}.tmp`;
    try {
      const file = await fileIo.open(temporary, fileIo.OpenMode.CREATE | fileIo.OpenMode.WRITE_ONLY | fileIo.OpenMode.TRUNC);
      try {
        if (await fileIo.write(file.fd, bytes.buffer as ArrayBuffer) !== bytes.byteLength) throw new Error('书源文件写入不完整');
        await fileIo.fsync(file.fd);
      } finally {
        await fileIo.close(file);
      }
      await fileIo.rename(temporary, path);
    } finally {
      try { await fileIo.unlink(temporary); } catch (_) { /* Already renamed or never created. */ }
    }
  }

  private sourcePath(): string {
    return `${this.context.filesDir}/book_sources.json`;
  }
}
