import { common } from '@kit.AbilityKit';
import { worker, MessageEvents, ErrorEvent, util } from '@kit.ArkTS';
import { fileIo, picker } from '@kit.CoreFileKit';
import { preferences } from '@kit.ArkData';
import { ReplaceRule, ReplaceWork, ReplaceReply, mergeReplaceRules, parseReplaceRules, matchesReplaceScope } from './ReplaceRule';

const STORE_NAME = 'reader_replace_rules';
const RULES_KEY = 'rules';
const RULE_FILE_LIMIT = 1024 * 1024;

export interface ReplacedChapter {
  title: string;
  text: string;
  error: string;
}

/** One worker per preview or chapter; a timed-out worker is terminated, not reused. */
class ReplaceRunner {
  private thread?: worker.ThreadWorker;

  close(): void {
    this.thread?.terminate();
    this.thread = undefined;
  }

  async apply(rule: ReplaceRule, text: string, maximumTime: number): Promise<string> {
    const thread = this.thread ?? new worker.ThreadWorker('entry/ets/workers/ReplaceRuleWorker.ets');
    this.thread = thread;
    return new Promise<string>((resolve, reject): void => {
      const timer = setTimeout((): void => {
        this.close();
        reject(new Error('规则执行超时'));
      }, Math.min(rule.timeoutMillisecond, maximumTime));
      thread.onmessage = (event: MessageEvents): void => {
        clearTimeout(timer);
        const reply = event.data as ReplaceReply;
        if (reply.error.length > 0) reject(new Error(reply.error));
        else resolve(reply.text);
      };
      thread.onerror = (_event: ErrorEvent): void => {
        clearTimeout(timer);
        this.close();
        reject(new Error('替换规则线程执行失败'));
      };
      try {
        const work: ReplaceWork = { rule, text };
        thread.postMessage(work);
      } catch (error) {
        clearTimeout(timer);
        this.close();
        reject(new Error(error instanceof Error ? error.message : '替换任务发送失败'));
      }
    });
  }
}

export class ReplaceRuleService {
  private readonly context: common.UIAbilityContext;

  constructor(context: common.UIAbilityContext) {
    this.context = context;
  }

  async load(): Promise<ReplaceRule[]> {
    const store = await preferences.getPreferences(this.context, STORE_NAME);
    const json = store.getSync(RULES_KEY, '[]') as string;
    return mergeReplaceRules([], parseReplaceRules(json));
  }

  async save(rules: ReplaceRule[]): Promise<void> {
    const json = JSON.stringify(rules);
    if (util.TextEncoder.create().encodeInto(json).byteLength > RULE_FILE_LIMIT) throw new Error('规则文件超过 1 MiB');
    const store = await preferences.getPreferences(this.context, STORE_NAME);
    const previous = store.getSync(RULES_KEY, '[]') as string;
    store.putSync(RULES_KEY, json);
    try {
      await store.flush();
    } catch (error) {
      store.putSync(RULES_KEY, previous);
      throw new Error(error instanceof Error ? error.message : '保存替换规则失败');
    }
  }

  async selectImport(): Promise<ReplaceRule[] | null> {
    const options = new picker.DocumentSelectOptions();
    options.maxSelectNumber = 1;
    options.fileSuffixFilters = ['.json'];
    const uris = await new picker.DocumentViewPicker(this.context).select(options);
    if (uris.length === 0) return null;
    const file = await fileIo.open(uris[0], fileIo.OpenMode.READ_ONLY);
    try {
      const size = (await fileIo.stat(file.fd)).size;
      if (size > RULE_FILE_LIMIT || size <= 0) throw new Error('规则文件为空或超过 1 MiB');
      const buffer = new ArrayBuffer(size);
      const count = await fileIo.read(file.fd, buffer);
      if (count !== size) throw new Error('规则文件读取不完整');
      return parseReplaceRules(util.TextDecoder.create('utf-8').decodeToString(new Uint8Array(buffer)));
    } finally {
      await fileIo.close(file);
    }
  }

  async selectExport(rules: ReplaceRule[]): Promise<boolean> {
    const options = new picker.DocumentSaveOptions();
    options.newFileNames = ['replaceRule.json'];
    const uris = await new picker.DocumentViewPicker(this.context).save(options);
    if (uris.length === 0) return false;
    const bytes = util.TextEncoder.create().encodeInto(JSON.stringify(rules));
    const file = await fileIo.open(uris[0], fileIo.OpenMode.WRITE_ONLY | fileIo.OpenMode.TRUNC);
    try {
      if (await fileIo.write(file.fd, bytes.buffer as ArrayBuffer) !== bytes.byteLength) throw new Error('规则文件写入不完整');
    } finally {
      await fileIo.close(file);
    }
    return true;
  }

  async preview(rule: ReplaceRule, sample: string): Promise<string> {
    const runner = new ReplaceRunner();
    try {
      return await runner.apply(rule, sample, 3000);
    } finally {
      runner.close();
    }
  }

  async applyChapter(rules: ReplaceRule[], name: string, origin: string, title: string, text: string): Promise<ReplacedChapter> {
    const result: ReplacedChapter = { title, text, error: '' };
    const deadline = Date.now() + 4000;
    const runner = new ReplaceRunner();
    try {
      for (const rule of rules) {
        if ((!rule.scopeTitle && !rule.scopeContent) || !matchesReplaceScope(rule, name, origin)) continue;
        const label = rule.name || '未命名规则';
        if (Date.now() >= deadline) {
          if (result.error.length === 0) result.error = '替换处理超时，已保留当前正文';
          break;
        }
        try {
          let nextTitle = result.title;
          let nextText = result.text;
          if (rule.scopeTitle) nextTitle = await runner.apply(rule, result.title, Math.max(1, deadline - Date.now()));
          if (rule.scopeContent) nextText = await runner.apply(rule, result.text, Math.max(1, deadline - Date.now()));
          result.title = nextTitle;
          result.text = nextText;
        } catch (error) {
          if (result.error.length === 0) result.error = `${label}：${error instanceof Error ? error.message : '替换失败'}`;
        }
      }
      return result;
    } finally {
      runner.close();
    }
  }
}
