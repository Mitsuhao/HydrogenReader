import { BookSource, parseBookSource } from './BookSource';

export interface BookSourceEditField {
  key: string;
  parent?: string;
  label: string;
  multiline?: boolean;
  object?: boolean;
}

export interface BookSourceEditSection {
  label: string;
  fields: BookSourceEditField[];
}

export const BOOK_SOURCE_EDIT_SECTIONS: BookSourceEditSection[] = [
  { label: '基本信息', fields: [
    { key: 'bookSourceName', label: '书源名称' },
    { key: 'bookSourceGroup', label: '分组' },
    { key: 'bookUrlPattern', label: '书籍地址匹配规则' },
    { key: 'bookSourceComment', label: '书源备注', multiline: true },
    { key: 'variableComment', label: '源变量说明', multiline: true }
  ] },
  { label: '搜索与发现', fields: [
    { key: 'searchUrl', label: '搜索地址或脚本', multiline: true },
    { parent: 'ruleSearch', key: 'bookList', label: '搜索列表规则', multiline: true },
    { parent: 'ruleSearch', key: 'name', label: '搜索书名规则' },
    { parent: 'ruleSearch', key: 'bookUrl', label: '搜索结果地址规则' },
    { parent: 'ruleSearch', key: 'author', label: '搜索作者规则' },
    { key: 'exploreUrl', label: '发现地址或脚本', multiline: true },
    { parent: 'ruleExplore', key: 'bookList', label: '发现列表规则', multiline: true },
    { parent: 'ruleExplore', key: 'name', label: '发现书名规则' },
    { parent: 'ruleExplore', key: 'bookUrl', label: '发现结果地址规则' }
  ] },
  { label: '详情、目录与正文', fields: [
    { parent: 'ruleBookInfo', key: 'init', label: '详情初始化规则', multiline: true },
    { parent: 'ruleBookInfo', key: 'name', label: '详情书名规则' },
    { parent: 'ruleBookInfo', key: 'tocUrl', label: '目录地址规则' },
    { parent: 'ruleToc', key: 'chapterList', label: '目录列表规则', multiline: true },
    { parent: 'ruleToc', key: 'chapterName', label: '章节名称规则' },
    { parent: 'ruleToc', key: 'chapterUrl', label: '章节地址规则' },
    { parent: 'ruleToc', key: 'nextTocUrl', label: '目录下一页规则' },
    { parent: 'ruleContent', key: 'content', label: '正文规则', multiline: true },
    { parent: 'ruleContent', key: 'nextContentUrl', label: '正文下一页规则' },
    { parent: 'ruleContent', key: 'replaceRegex', label: '正文替换规则', multiline: true },
    { key: 'ruleReview', label: '评论规则 JSON', object: true }
  ] },
  { label: '请求与登录', fields: [
    { key: 'header', label: '请求头或脚本', multiline: true },
    { key: 'loginUrl', label: '登录地址或脚本', multiline: true },
    { key: 'loginUi', label: '登录界面规则', multiline: true },
    { key: 'loginCheckJs', label: '登录检查脚本', multiline: true },
    { key: 'jsLib', label: '公共脚本库', multiline: true },
    { key: 'concurrentRate', label: '并发限制' }
  ] },
  { label: '完整 JSON', fields: [] }
];

function parseEditorRecord(text: string, label: string): Record<string, Object | undefined> {
  let value: Object | null;
  try {
    value = JSON.parse(text.trim()) as Object | null;
  } catch (_) {
    // JSON.parse 的错误可能包含请求头或脚本片段，只返回字段名和固定诊断。
    throw new Error(label + '的 JSON 格式无效');
  }
  if (value === null || typeof value !== 'object' || Array.isArray(value)) {
    throw new Error(label + '必须是一个 JSON 对象');
  }
  return value as Record<string, Object | undefined>;
}

function displayEditValue(value: Object | undefined): string {
  if (value === undefined || value === null) return '';
  return typeof value === 'string' ? value : JSON.stringify(value, null, 2);
}

function isEditorRecord(value: Object | undefined): boolean {
  return value !== undefined && value !== null && typeof value === 'object' && !Array.isArray(value);
}

function readEditValue(record: Record<string, Object | undefined>, field: BookSourceEditField): Object | undefined {
  if (field.parent === undefined) return record[field.key];
  const parent: Object | undefined = record[field.parent];
  return isEditorRecord(parent) ? (parent as Record<string, Object | undefined>)[field.key] : undefined;
}

export function getSourceEditValues(json: string, fields: BookSourceEditField[]): string[] {
  const record: Record<string, Object | undefined> = parseEditorRecord(json, '书源');
  return fields.map((field: BookSourceEditField) => displayEditValue(readEditValue(record, field)));
}

/** 从完整草稿上更新已改字段，保留其他分区和未知的 Legado 扩展。 */
export function applySourceEditValues(json: string, fields: BookSourceEditField[], values: string[]): string {
  const record: Record<string, Object | undefined> = parseEditorRecord(json, '书源');
  fields.forEach((field: BookSourceEditField, index: number) => {
    const value: string = values[index];
    if (value === displayEditValue(readEditValue(record, field))) return;
    if (field.parent !== undefined) {
      const existing: Object | undefined = record[field.parent];
      if (existing !== undefined && existing !== null && !isEditorRecord(existing)) {
        throw new Error(field.parent + '必须是一个 JSON 对象，请在完整 JSON 中修正');
      }
      const rules: Record<string, Object | undefined> = existing as Record<string, Object | undefined> ?? {};
      rules[field.key] = value;
      record[field.parent] = rules;
      return;
    }
    if (field.object) {
      record[field.key] = value.trim().length > 0 ? parseEditorRecord(value, field.label) : undefined;
    } else {
      record[field.key] = value;
    }
  });
  return JSON.stringify(record, null, 2);
}

/** 书源标识同时用于登录数据、书架和缓存关联。原地编辑沿用同一个标识。 */
export function replaceEditedBookSource(sources: BookSource[], originalId: string, json: string): BookSource[] {
  const record: Record<string, Object | undefined> = parseEditorRecord(json, '书源');
  if (record.bookSourceUrl !== originalId) {
    throw new Error('书源标识 bookSourceUrl 是登录与书架关联的依据，请恢复为原值');
  }
  for (const key of ['ruleSearch', 'ruleExplore', 'ruleBookInfo', 'ruleToc', 'ruleContent', 'ruleReview']) {
    const value: Object | undefined = record[key];
    if (value !== undefined && value !== null && !isEditorRecord(value)) {
      throw new Error(key + '必须是一个 JSON 对象');
    }
  }
  for (const section of BOOK_SOURCE_EDIT_SECTIONS) {
    for (const field of section.fields) {
      const value: Object | undefined = readEditValue(record, field);
      if (value === undefined || value === null) continue;
      if (field.object ? typeof value !== 'object' || Array.isArray(value) : typeof value !== 'string') {
        throw new Error(field.label + (field.object ? '必须是一个 JSON 对象' : '必须是文本'));
      }
    }
  }
  for (const key of ['enabled', 'enabledExplore', 'enabledCookieJar']) {
    const value: Object | undefined = record[key];
    if (value !== undefined && value !== null && typeof value !== 'boolean') {
      throw new Error(key + '必须是布尔值');
    }
  }
  const edited: BookSource = parseBookSource(JSON.stringify(record));
  edited.bookSourceName = edited.bookSourceName.trim();
  const index: number = sources.findIndex((source: BookSource) => source.bookSourceUrl === originalId);
  if (index < 0) throw new Error('原书源已不存在，请返回书源管理');
  const previousTime: number = sources[index].lastUpdateTime;
  edited.lastUpdateTime = Number.isSafeInteger(previousTime) && previousTime < Number.MAX_SAFE_INTEGER ?
    Math.max(Date.now(), previousTime + 1) : Date.now();
  const next: BookSource[] = sources.slice();
  next[index] = edited;
  return next;
}
