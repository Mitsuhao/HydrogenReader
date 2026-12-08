import { common } from '@kit.AbilityKit';
import { preferences } from '@kit.ArkData';

const STORE_NAME: string = 'legado_explore_info';
const KEY_PREFIX: string = 'explore_info_v1_';

interface ExploreInfoRecord {
  /** 只保存 Map<String,String> 的 JSON，不与 Cookie、源变量或登录信息混合。 */
  json: string;
  /** 0 表示永久；其他值是 Unix 毫秒截止时间，与上游 CacheManager 秒级 saveTime 对齐。 */
  deadline: number;
}

/** 校验桥返回或 Preferences 中的 infoMap，禁止数组、对象值和原型污染进入原生状态。 */
export function normalizeExploreInfoJson(json: string): string {
  const text: string = json.trim().length === 0 ? '{}' : json;
  const parsed: Record<string, string> = JSON.parse(text) as Record<string, string>;
  if (parsed === null || typeof parsed !== 'object' || Array.isArray(parsed)) {
    throw new Error('探索 infoMap 必须是字符串键值对象');
  }
  const normalized: Record<string, string> = {};
  const keys: string[] = Object.keys(parsed);
  for (const key of keys) {
    if (key === '__proto__' || key === 'prototype' || key === 'constructor') {
      throw new Error('探索 infoMap 包含不安全键名');
    }
    if (typeof parsed[key] !== 'string') {
      throw new Error(`探索 infoMap 的“${key}”值必须是字符串`);
    }
    normalized[key] = parsed[key];
  }
  const result: string = JSON.stringify(normalized);
  if (result.length > 256 * 1024) {
    throw new Error('探索 infoMap 超过 256 KiB 限制');
  }
  return result;
}

/**
 * 上游 InfoMap 的原生存储对应：按 bookSourceUrl 隔离，saveTime=0 永久保存。
 * 未调用 save/saveNow 的控件修改仅写内存，与上游 onPause 前不落盘的语义一致。
 */
export class ExploreInfoStore {
  private readonly context: common.UIAbilityContext | null;
  private readonly memory: Map<string, ExploreInfoRecord> = new Map<string, ExploreInfoRecord>();

  constructor(context: common.UIAbilityContext | null = null) {
    this.context = context;
  }

  private storageKey(sourceKey: string): string {
    if (sourceKey.trim().length === 0) {
      throw new Error('书源地址不能为空，无法隔离探索状态');
    }
    return KEY_PREFIX + encodeURIComponent(sourceKey);
  }

  private async preferences(): Promise<preferences.Preferences> {
    if (this.context === null) {
      throw new Error('探索状态存储尚未初始化');
    }
    return preferences.getPreferences(this.context, STORE_NAME);
  }

  private validMemory(key: string): ExploreInfoRecord | null {
    const record: ExploreInfoRecord | undefined = this.memory.get(key);
    if (record === undefined) return null;
    if (record.deadline !== 0 && record.deadline <= Date.now()) {
      this.memory.delete(key);
      return null;
    }
    return record;
  }

  async load(sourceKey: string): Promise<string> {
    const key: string = this.storageKey(sourceKey);
    const cached: ExploreInfoRecord | null = this.validMemory(key);
    if (cached !== null) return cached.json;
    if (this.context === null) {
      this.memory.set(key, { json: '{}', deadline: 0 });
      return '{}';
    }
    const store: preferences.Preferences = await this.preferences();
    const raw: string = store.getSync(key, '') as string;
    if (raw.length === 0) {
      this.memory.set(key, { json: '{}', deadline: 0 });
      return '{}';
    }
    const record: ExploreInfoRecord = JSON.parse(raw) as ExploreInfoRecord;
    if (typeof record.json !== 'string' || typeof record.deadline !== 'number' ||
      !Number.isSafeInteger(record.deadline) || record.deadline < 0) {
      throw new Error('探索 infoMap 持久记录无效');
    }
    record.json = normalizeExploreInfoJson(record.json);
    if (record.deadline !== 0 && record.deadline <= Date.now()) {
      store.deleteSync(key);
      await store.flush();
      this.memory.set(key, { json: '{}', deadline: 0 });
      return '{}';
    }
    this.memory.set(key, record);
    return record.json;
  }

  /** 页面渲染只读已加载的内存快照，不在 ArkUI build 中发起异步 IO。 */
  getCached(sourceKey: string): string {
    const record: ExploreInfoRecord | null = this.validMemory(this.storageKey(sourceKey));
    return record === null ? '{}' : record.json;
  }

  /** 控件输入先更新进程内状态；是否持久化由后续 action 中的 infoMap.save 决定。 */
  setCachedValue(sourceKey: string, title: string, value: string): void {
    if (title === '__proto__' || title === 'prototype' || title === 'constructor') {
      throw new Error('探索 infoMap 包含不安全键名');
    }
    const key: string = this.storageKey(sourceKey);
    const previous: ExploreInfoRecord | null = this.validMemory(key);
    const parsed: Record<string, string> = JSON.parse(previous === null ? '{}' : previous.json) as Record<string, string>;
    parsed[title] = value;
    this.memory.set(key, {
      json: normalizeExploreInfoJson(JSON.stringify(parsed)),
      deadline: previous === null ? 0 : previous.deadline
    });
  }

  /** 每次完整探索操作结束后合并脚本快照；只有显式 save 标记才写 Preferences 并 flush。 */
  async commit(sourceKey: string, json: string, save: boolean, saveTime: number): Promise<void> {
    const key: string = this.storageKey(sourceKey);
    const normalized: string = normalizeExploreInfoJson(json);
    if (!Number.isInteger(saveTime) || saveTime < -2147483648 || saveTime > 2147483647) {
      throw new Error('探索 infoMap.saveTime 必须是 Java Int 秒数');
    }
    const previous: ExploreInfoRecord | null = this.validMemory(key);
    const deadline: number = save ? (saveTime === 0 ? 0 : Date.now() + saveTime * 1000) :
      (previous === null ? 0 : previous.deadline);
    this.memory.set(key, { json: normalized, deadline: deadline });
    if (!save) return;
    if (this.context === null) return;
    const store: preferences.Preferences = await this.preferences();
    if (deadline !== 0 && deadline <= Date.now()) {
      store.deleteSync(key);
    } else {
      const record: ExploreInfoRecord = { json: normalized, deadline: deadline };
      store.putSync(key, JSON.stringify(record));
    }
    await store.flush();
  }
}
