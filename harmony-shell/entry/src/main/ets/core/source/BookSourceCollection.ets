import { BookSource, copyBookSource } from './BookSource';

/** 与上游一致：只有实际配置 exploreUrl 的书源才能启用探索。 */
export function bookSourceHasExplore(source: BookSource): boolean {
  return !!source.exploreUrl && source.exploreUrl.trim().length > 0;
}

/** 同地址再导入时更新规则，但保留本机的搜索和探索启停状态。 */
export function mergeBookSources(current: BookSource[], incoming: BookSource[], backupOrder: boolean = false): BookSource[] {
  const existing = new Map<string, BookSource>();
  for (const source of current) existing.set(source.bookSourceUrl, source);
  const imported = new Map<string, BookSource>();
  for (const source of incoming) {
    const before = existing.get(source.bookSourceUrl) ?? imported.get(source.bookSourceUrl);
    const updated = copyBookSource(source);
    if (before !== undefined) {
      updated.enabled = before.enabled;
      updated.enabledExplore = before.enabledExplore;
    }
    imported.set(source.bookSourceUrl, updated);
  }
  if (backupOrder) {
    const ordered = Array.from(imported.values());
    for (const source of current) if (!imported.has(source.bookSourceUrl)) ordered.push(source);
    return ordered;
  }
  for (const update of imported.values()) existing.set(update.bookSourceUrl, update);
  return Array.from(existing.values(), (source: BookSource) => imported.has(source.bookSourceUrl) ? source : copyBookSource(source));
}

/** 所有更新都返回新数组和新对象，确保 ArkUI 不继续捕获旧书源状态。 */
export function setBookSourceEnabled(sources: BookSource[], bookSourceUrl: string,
  enabled: boolean): BookSource[] {
  const next: BookSource[] = sources.map((source: BookSource) => copyBookSource(source));
  for (const source of next) {
    if (source.bookSourceUrl === bookSourceUrl) {
      source.enabled = enabled;
      break;
    }
  }
  return next;
}

export function setBookSourceExploreEnabled(sources: BookSource[], bookSourceUrl: string,
  enabledExplore: boolean): BookSource[] {
  const next: BookSource[] = sources.map((source: BookSource) => copyBookSource(source));
  for (const source of next) {
    if (source.bookSourceUrl === bookSourceUrl) {
      source.enabledExplore = enabledExplore;
      break;
    }
  }
  return next;
}

export function removeBookSource(sources: BookSource[], bookSourceUrl: string): BookSource[] {
  return sources.filter((source: BookSource) => source.bookSourceUrl !== bookSourceUrl);
}

export const BOOK_SOURCE_CATEGORIES: string[] = ['小说', '有声', '漫画', '视频', '音频', '未分类', '全部'];

export function bookSourceCategory(source: BookSource): number {
  const labels = `${source.bookSourceGroup || ''} ${source.bookSourceName}`;
  switch (source.bookSourceType) {
    case 1:
      return /听书|有声|评书|广播剧/.test(labels) ? 1 : /音频|音乐|播客/.test(labels) ? 4 : 1;
    case 2: return 2;
    case 4: return 3;
    case 0:
    case undefined:
      if (/听书|有声|评书|广播剧/.test(labels)) return 1;
      if (/漫画|漫源|条漫/.test(labels)) return 2;
      if (/视频|影视|电影|短剧/.test(labels)) return 3;
      if (/音频|音乐|播客/.test(labels)) return 4;
      return source.bookSourceType === 0 || /小说|网文|文字/.test(labels) ? 0 : 5;
    default: return 5;
  }
}

export function changeBookSourceSelection(current: string[], candidates: BookSource[], invert: boolean): string[] {
  const selected = new Set<string>(current);
  for (const source of candidates) {
    const id = source.bookSourceUrl;
    if (invert && selected.has(id)) selected.delete(id);
    else selected.add(id);
  }
  return Array.from(selected);
}

/** Position is the 1-based slot in the complete collection after removing the selected block. */
export function applyBookSourceBatch(sources: BookSource[], ids: string[], action: string,
  position: number = 1): BookSource[] {
  const selected = new Set<string>(ids);
  const remaining = sources.filter((source: BookSource) => !selected.has(source.bookSourceUrl));
  if (action === 'delete') return remaining;
  if (action === 'enable' || action === 'disable') {
    return sources.map((source: BookSource) => {
      if (!selected.has(source.bookSourceUrl) || source.enabled === (action === 'enable')) return source;
      const updated = copyBookSource(source);
      updated.enabled = action === 'enable';
      return updated;
    });
  }
  const moving = sources.filter((source: BookSource) => selected.has(source.bookSourceUrl));
  if (moving.length === 0) return sources;
  const slot = action === 'top' ? 0 : action === 'bottom' ? remaining.length : position - 1;
  if (!Number.isInteger(slot) || slot < 0 || slot > remaining.length) throw new Error('移动位置超出范围');
  const ordered = remaining.slice(0, slot).concat(moving, remaining.slice(slot));
  if (ordered.every((source: BookSource, index: number) => source === sources[index])) return sources;
  return ordered.map((source: BookSource, index: number) => {
    if (source.customOrder === index) return source;
    const updated = copyBookSource(source);
    updated.customOrder = index;
    return updated;
  });
}

function splitBookSourceGroups(value: string): string[] {
  return value.split(/[,;，；]/).map((group: string) => group.trim()).filter((group: string) => group.length > 0);
}

export function bookSourceGroupNames(sources: BookSource[]): string[] {
  const groups = new Set<string>();
  for (const source of sources) {
    for (const group of splitBookSourceGroups(source.bookSourceGroup || '')) groups.add(group);
  }
  return Array.from(groups).sort((left: string, right: string) => left.localeCompare(right, 'zh-CN'));
}

/** null 表示全部，空串表示未分组。 */
export function bookSourceInGroup(source: BookSource, group: string | null): boolean {
  if (group === null) return true;
  const groups = splitBookSourceGroups(source.bookSourceGroup || '');
  return group.length === 0 ? groups.length === 0 : groups.includes(group);
}

export function editBookSourceGroups(sources: BookSource[], ids: string[], value: string, add: boolean): BookSource[] {
  const edits = new Set<string>(splitBookSourceGroups(value));
  if (edits.size === 0) return sources;
  const selected = new Set<string>(ids);
  let changed = false;
  const next = sources.map((source: BookSource): BookSource => {
    if (!selected.has(source.bookSourceUrl)) return source;
    const groups = new Set<string>(splitBookSourceGroups(source.bookSourceGroup || ''));
    const before = groups.size;
    for (const group of edits) {
      if (add) groups.add(group);
      else groups.delete(group);
    }
    if (before === groups.size) return source;
    const updated = copyBookSource(source);
    updated.bookSourceGroup = Array.from(groups).join(',');
    changed = true;
    return updated;
  });
  return changed ? next : sources;
}

/** 对齐上游书源搜索字段：名称、分组、地址和备注；空白关键词恢复完整列表。 */
export function filterBookSources(sources: BookSource[], keyword: string): BookSource[] {
  const query: string = keyword.trim().toLowerCase();
  if (query.length === 0) {
    return sources.map((source: BookSource) => source);
  }
  return sources.filter((source: BookSource) => {
    const name: string = source.bookSourceName.toLowerCase();
    const group: string = (source.bookSourceGroup || '').toLowerCase();
    const url: string = source.bookSourceUrl.toLowerCase();
    const comment: string = (source.bookSourceComment || '').toLowerCase();
    return name.includes(query) || group.includes(query) || url.includes(query) || comment.includes(query);
  });
}
