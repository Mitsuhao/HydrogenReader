import { common } from '@kit.AbilityKit';
import { webview } from '@kit.ArkWeb';
import { util } from '@kit.ArkTS';
import { fileIo, fileUri, picker } from '@kit.CoreFileKit';

const MAX_RULE_BYTES: number = 4 * 1024 * 1024;
const BUILTIN_ID: string = 'easylist';
const LEGACY_ID: string = 'legacy';
const BUILTIN_RULES: string = 'browser_easylist.txt';
const RULE_HEADER: string = '[Adblock Plus 2.0]\n';
export const BROWSER_AD_RULES_REVISION: string = 'browserAdRulesRevision';

export interface BrowserAdRule {
  id: string;
  name: string;
  enabled: boolean;
  builtin: boolean;
}

function writeRules(path: string, data: Uint8Array): void {
  const bytes = new ArrayBuffer(data.length);
  new Uint8Array(bytes).set(data);
  const file = fileIo.openSync(path, fileIo.OpenMode.CREATE | fileIo.OpenMode.TRUNC | fileIo.OpenMode.WRITE_ONLY);
  try {
    if (fileIo.writeSync(file.fd, bytes) !== bytes.byteLength) throw new Error('屏蔽规则写入不完整');
  } finally {
    fileIo.closeSync(file);
  }
}

function removeFile(path: string): void {
  try { fileIo.unlinkSync(path); } catch (_) {}
}

function manifestPath(context: common.UIAbilityContext): string {
  return context.filesDir + '/browser_ad_rules.json';
}

function customPath(context: common.UIAbilityContext, id: string): string {
  return context.filesDir + (id === LEGACY_ID ? '/browser_ad_rules.txt' : '/browser_ad_rule_' + id + '.txt');
}

function ruleBody(source: string): string {
  return source.replace(/^\uFEFF/, '').replace(/^\s*\[Adblock(?: Plus)?(?: [\d.]+)?\][ \t]*(?:\r?\n|$)/i, '');
}

async function readSelectedRules(uri: string): Promise<Uint8Array> {
  const file = await fileIo.open(uri, fileIo.OpenMode.READ_ONLY);
  let buffer: ArrayBuffer;
  try {
    const size = (await fileIo.stat(file.fd)).size;
    if (size < 1 || size > MAX_RULE_BYTES) throw new Error('单份规则须在 1 字节至 4 MiB 之间');
    buffer = new ArrayBuffer(size);
    let offset = 0;
    while (offset < size) {
      const chunk = new ArrayBuffer(Math.min(64 * 1024, size - offset));
      const count = await fileIo.read(file.fd, chunk);
      if (count <= 0) throw new Error('规则文件读取不完整');
      new Uint8Array(buffer).set(new Uint8Array(chunk, 0, count), offset);
      offset += count;
    }
  } finally {
    await fileIo.close(file);
  }
  const bytes = new Uint8Array(buffer);
  let source: string;
  try {
    source = util.TextDecoder.create('utf-8', { fatal: true }).decodeToString(bytes);
  } catch (_) {
    throw new Error('规则文件须使用 UTF-8 编码');
  }
  const header = /^\s*\[Adblock(?: Plus)?(?: [\d.]+)?\]/i.test(source);
  const usable = ruleBody(source).split('\n').some((line: string): boolean => header ?
    /^\s*[^!\[\s]/.test(line) : /^\s*(?:@@\|\||\|\||[^!\[\s]*#@?#[^#])/.test(line));
  if (source.includes('\u0000') || /^\s*</.test(source) || !usable) {
    throw new Error('请选择 EasyList 格式的规则文本');
  }
  return bytes;
}

/** Keeps the selected lists in one native ruleset so exceptions apply across lists. */
export class BrowserAdRules {
  private static installedKey: string = '';

  static list(context: common.UIAbilityContext): BrowserAdRule[] {
    const manifest = manifestPath(context);
    if (!fileIo.accessSync(manifest)) {
      const legacy = fileIo.accessSync(customPath(context, LEGACY_ID));
      const defaults: BrowserAdRule[] = [{ id: BUILTIN_ID, name: 'EasyList', enabled: !legacy, builtin: true }];
      if (legacy) defaults.push({ id: LEGACY_ID, name: '已导入的规则', enabled: true, builtin: false });
      return defaults;
    }
    const saved = JSON.parse(fileIo.readTextSync(manifest)) as BrowserAdRule[];
    if (!Array.isArray(saved)) throw new Error('无法读取屏蔽规则列表');
    const rules: BrowserAdRule[] = [{ id: BUILTIN_ID, name: 'EasyList',
      enabled: saved.find((rule: BrowserAdRule): boolean => rule?.id === BUILTIN_ID)?.enabled !== false, builtin: true }];
    const seen = new Set<string>();
    for (const rule of saved) {
      if (!rule || typeof rule.id !== 'string' || typeof rule.name !== 'string' ||
        !/^(?:legacy|[a-f0-9-]{36})$/.test(rule.id) || seen.has(rule.id) ||
        !fileIo.accessSync(customPath(context, rule.id))) continue;
      seen.add(rule.id);
      rules.push({ id: rule.id, name: rule.name, enabled: rule.enabled === true, builtin: false });
    }
    return rules;
  }

  static ensure(context: common.UIAbilityContext): boolean {
    return BrowserAdRules.install(context, BrowserAdRules.list(context));
  }

  private static install(context: common.UIAbilityContext, rules: BrowserAdRule[]): boolean {
    const enabled = rules.filter((rule: BrowserAdRule): boolean => rule.enabled);
    if (enabled.length === 0) return false;
    const key = context.filesDir + ':' + enabled.map((rule: BrowserAdRule): string => rule.id).join(',');
    if (key === BrowserAdRules.installedKey) return true;
    const staged = context.filesDir + '/browser_ad_combined.pending.txt';
    const decoder = util.TextDecoder.create('utf-8');
    const bodies = enabled.map((rule: BrowserAdRule): string => ruleBody(rule.builtin ?
      decoder.decodeToString(context.resourceManager.getRawFileContentSync(BUILTIN_RULES)) :
      fileIo.readTextSync(customPath(context, rule.id))));
    BrowserAdRules.installedKey = '';
    try {
      writeRules(staged, new util.TextEncoder().encodeInto(RULE_HEADER + bodies.join('\n') + '\n'));
      webview.AdsBlockManager.setAdsBlockRules(staged, true);
      BrowserAdRules.installedKey = key;
      return true;
    } finally {
      removeFile(staged);
    }
  }

  private static commit(context: common.UIAbilityContext, before: BrowserAdRule[], after: BrowserAdRule[]): BrowserAdRule[] {
    const manifest = manifestPath(context);
    const staged = manifest + '.pending';
    try {
      writeRules(staged, new util.TextEncoder().encodeInto(JSON.stringify(after)));
      BrowserAdRules.install(context, after);
      fileIo.renameSync(staged, manifest);
    } catch (error) {
      try { BrowserAdRules.install(context, before); } catch (_) {}
      throw error instanceof Error ? error : new Error('无法保存屏蔽规则');
    } finally {
      removeFile(staged);
    }
    AppStorage.setOrCreate(BROWSER_AD_RULES_REVISION, (AppStorage.get<number>(BROWSER_AD_RULES_REVISION) ?? 0) + 1);
    return after;
  }

  static toggle(context: common.UIAbilityContext, id: string, enabled: boolean): BrowserAdRule[] {
    const before = BrowserAdRules.list(context);
    const after = before.map((rule: BrowserAdRule): BrowserAdRule => rule.id === id ?
      { id: rule.id, name: rule.name, enabled: enabled, builtin: rule.builtin } : rule);
    return BrowserAdRules.commit(context, before, after);
  }

  static remove(context: common.UIAbilityContext, id: string): BrowserAdRule[] {
    const before = BrowserAdRules.list(context);
    if (!before.some((rule: BrowserAdRule): boolean => rule.id === id && !rule.builtin)) return before;
    const after = BrowserAdRules.commit(context, before, before.filter((rule: BrowserAdRule): boolean => rule.id !== id));
    removeFile(customPath(context, id));
    return after;
  }

  static async chooseCustom(context: common.UIAbilityContext, current: () => boolean): Promise<BrowserAdRule[] | null> {
    const options = new picker.DocumentSelectOptions();
    options.maxSelectNumber = 20;
    options.selectMode = picker.DocumentSelectMode.FILE;
    options.fileSuffixFilters = ['.txt'];
    const picked = await new picker.DocumentViewPicker(context).select(options);
    if (picked.length === 0 || !current()) return null;
    const added: BrowserAdRule[] = [];
    let committed = false;
    try {
      for (const uri of new Set(picked)) {
        const bytes = await readSelectedRules(uri);
        if (!current()) return null;
        const id = util.generateRandomUUID();
        let name = '';
        try { name = new fileUri.FileUri(uri).name; } catch (_) {}
        added.push({ id: id, name: name || '自定义规则', enabled: true, builtin: false });
        writeRules(customPath(context, id), bytes);
      }
      const before = BrowserAdRules.list(context);
      const saved = BrowserAdRules.commit(context, before, before.concat(added));
      committed = true;
      return saved;
    } finally {
      if (!committed) {
        for (const rule of added) removeFile(customPath(context, rule.id));
      }
    }
  }
}
