export interface ReplaceRule {
  id: number;
  name: string;
  group: string;
  pattern: string;
  replacement: string;
  scope: string;
  excludeScope: string;
  scopeTitle: boolean;
  scopeContent: boolean;
  isEnabled: boolean;
  isRegex: boolean;
  timeoutMillisecond: number;
  order: number;
}

export function normalizeReplaceRule(rule: Partial<ReplaceRule>): ReplaceRule {
  if (!rule || typeof rule.pattern !== 'string' || rule.pattern.length === 0 || rule.pattern.length > 8192 ||
    (typeof rule.replacement === 'string' && rule.replacement.length > 8192)) {
    throw new Error('匹配表达式为空或替换字段过长');
  }
  return {
    id: typeof rule.id === 'number' && Number.isSafeInteger(rule.id) && rule.id > 0 ? rule.id : 0,
    name: typeof rule.name === 'string' ? rule.name.trim().slice(0, 256) : '',
    group: typeof rule.group === 'string' ? rule.group.slice(0, 1024) : '',
    pattern: rule.pattern,
    replacement: typeof rule.replacement === 'string' ? rule.replacement : '',
    scope: typeof rule.scope === 'string' ? rule.scope.slice(0, 4096) : '',
    excludeScope: typeof rule.excludeScope === 'string' ? rule.excludeScope.slice(0, 4096) : '',
    scopeTitle: rule.scopeTitle === true,
    scopeContent: rule.scopeContent !== false,
    isEnabled: rule.isEnabled !== false,
    isRegex: rule.isRegex !== false,
    timeoutMillisecond: typeof rule.timeoutMillisecond === 'number' && rule.timeoutMillisecond > 0 ?
      Math.max(1, Math.min(Math.round(rule.timeoutMillisecond), 3000)) : 3000,
    order: typeof rule.order === 'number' && Number.isSafeInteger(rule.order) ? rule.order : 0
  };
}

const MAX_REPLACE_RULES = 5000;

export function parseReplaceRules(json: string, skipInvalid: boolean = false): ReplaceRule[] {
  const items = JSON.parse(json.replace(/^\uFEFF/, '')) as Partial<ReplaceRule>[] | Partial<ReplaceRule>;
  const list = Array.isArray(items) ? items : [items];
  if (list.length > MAX_REPLACE_RULES) throw new Error(`替换规则数量超过 ${MAX_REPLACE_RULES} 条`);
  const rules: ReplaceRule[] = [];
  for (const item of list) {
    try {
      rules.push(normalizeReplaceRule(item));
    } catch (error) {
      if (!skipInvalid) throw new Error(error instanceof Error ? error.message : '替换规则格式无效');
    }
  }
  return rules;
}

export function mergeReplaceRules(current: ReplaceRule[], imported: ReplaceRule[]): ReplaceRule[] {
  const entries = new Map<number, ReplaceRule>();
  current.forEach((rule: ReplaceRule): void => { entries.set(rule.id, rule); });
  let nextId: number = Date.now();
  imported.forEach((rule: ReplaceRule): void => {
    const updated = normalizeReplaceRule(rule);
    if (updated.id === 0) {
      while (entries.has(nextId) || imported.some((item: ReplaceRule) => item.id === nextId)) nextId++;
      updated.id = nextId++;
    }
    entries.set(updated.id, updated);
  });
  if (entries.size > MAX_REPLACE_RULES) throw new Error(`替换规则数量超过 ${MAX_REPLACE_RULES} 条`);
  return Array.from(entries.values()).sort((left: ReplaceRule, right: ReplaceRule) => left.order - right.order);
}

function containsScope(scope: string, name: string, origin: string): boolean {
  const folded = scope.replace(/[A-Z]/g, (letter: string): string => letter.toLowerCase());
  return [name, origin].some((value: string): boolean => value.length > 0 &&
    folded.includes(value.replace(/[A-Z]/g, (letter: string): string => letter.toLowerCase())));
}

export function matchesReplaceScope(rule: ReplaceRule, name: string, origin: string): boolean {
  return rule.isEnabled && (rule.scope.length === 0 || containsScope(rule.scope, name, origin)) &&
    !containsScope(rule.excludeScope, name, origin);
}

export interface ReplaceWork {
  rule: ReplaceRule;
  text: string;
}

export interface ReplaceReply {
  text: string;
  error: string;
}

export const REPLACE_TEXT_LIMIT: number = 2 * 1024 * 1024;

/** Pure execution is called on a terminable worker, including for preview. */
export function replaceText(work: ReplaceWork): string {
  const rule = work.rule;
  if (work.text.length > REPLACE_TEXT_LIMIT) throw new Error('文本超过 2 Mi 字符上限');
  let expression: string = rule.pattern;
  let flags: string = 'gu';
  if (rule.isRegex) {
    const modifier = /^\(\?([ims]+)\)/.exec(expression);
    if (modifier !== null) {
      for (const flag of modifier[1]) if (!flags.includes(flag)) flags += flag;
      expression = expression.slice(modifier[0].length);
    }
    expression = expression.replace(/\\Q([\s\S]*?)\\E/g,
      (_quoted: string, text: string): string => text.replace(/[.*+?^${}()|[\]\\]/g, '\\$&'));
  } else {
    expression = expression.replace(/[.*+?^${}()|[\]\\]/g, '\\$&');
  }
  const pattern = new RegExp(expression, flags);
  const chunks: string[] = [];
  let length = 0;
  let position = 0;
  let match = pattern.exec(work.text);
  while (match !== null) {
    const replacement = rule.isRegex ? expandReplacement(rule.replacement, match) : rule.replacement;
    const preceding = work.text.slice(position, match.index);
    length += preceding.length + replacement.length;
    if (length > REPLACE_TEXT_LIMIT) throw new Error('替换结果过长');
    chunks.push(preceding, replacement);
    position = match.index + match[0].length;
    if (match[0].length === 0) {
      pattern.lastIndex += (work.text.codePointAt(position) ?? 0) > 0xFFFF ? 2 : 1;
    }
    match = pattern.exec(work.text);
  }
  if (position === 0 && chunks.length === 0) return work.text;
  if (length + work.text.length - position > REPLACE_TEXT_LIMIT) throw new Error('替换结果过长');
  chunks.push(work.text.slice(position));
  return chunks.join('');
}

/** Java Matcher replacement syntax, including $0, named captures and escapes. */
function expandReplacement(template: string, match: RegExpExecArray): string {
  const groups: Record<string, string> | undefined = match.groups;
  let length = 0;
  return template.replace(/\\([\s\S]?)|\$(?:([0-9]+)|\{([A-Za-z][A-Za-z0-9]*)\})?|[^\\$]+/g,
    (token: string, escaped: string | undefined, digits: string | undefined, name: string | undefined): string => {
      let value: string;
      if (escaped !== undefined && escaped.length > 0) {
        value = escaped;
      } else if (name !== undefined && groups !== undefined && Object.keys(groups).includes(name)) {
        value = groups[name] ?? '';
      } else if (digits !== undefined && Number(digits[0]) < match.length) {
        let consumed = 1;
        while (consumed < digits.length && Number(digits.slice(0, consumed + 1)) < match.length) consumed++;
        value = (match[Number(digits.slice(0, consumed))] ?? '') + digits.slice(consumed);
      } else if (!token.startsWith('\\') && !token.startsWith('$')) {
        value = token;
      } else {
        throw new Error('替换文本中的捕获组引用或转义无效');
      }
      length += value.length;
      if (length > REPLACE_TEXT_LIMIT) throw new Error('替换结果过长');
      return value;
    });
}
