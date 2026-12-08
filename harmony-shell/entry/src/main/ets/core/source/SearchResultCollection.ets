import { SearchBook } from './BookSource';

/**
 * 递增维护结果身份集合：只判断本批新增项，避免每批都对全部结果重建 Set 和复制数组。
 * 调用方负责把返回值 concat 到现有结果上（一次性触发一次渲染）。
 */
export function collectNewSearchResults(identities: Set<string>, incoming: SearchBook[]): SearchBook[] {
  const added: SearchBook[] = [];
  for (const book of incoming) {
    const identity: string = searchResultIdentity(book);
    if (identities.has(identity)) continue;
    identities.add(identity);
    added.push(book);
  }
  return added;
}

/** Filter only books the current explore category has already returned. */
export function filterLoadedExploreBooks(books: SearchBook[], query: string): SearchBook[] {
  const terms = query.trim().toLowerCase().split(/\s+/).filter((term: string): boolean => term.length > 0);
  if (terms.length === 0) return books;
  return books.filter((book: SearchBook): boolean => {
    const fields = [book.name, book.author, book.kind, book.latestChapterTitle, book.intro].join(' ').toLowerCase();
    return terms.every((term: string): boolean => fields.includes(term));
  });
}

/** 与书架身份规则保持一致，避免不同来源的同路径书籍被错误去重。 */
export function searchResultIdentity(book: SearchBook): string {
  return `${book.origin}\n${book.bookUrl}`;
}

/** Sigma 允许地址用 <首页片段,次页片段,...> 指定不同页的 URL，超出时沿用最后一项。 */
export function resolveListPageChoices(address: string, page: number): string {
  return address.replace(/<([^<>\r\n]*,[^<>\r\n]*)>/g, (_match: string, choices: string): string => {
    const parts: string[] = choices.split(',');
    return parts[Math.min(Math.max(1, Math.floor(page)), parts.length) - 1].trim();
  });
}

/** 固定分页片段用完后不再请求；带 {{page}} 的规则沿用原来的按结果终止方式。 */
export function searchUrlSupportsPaging(searchUrl?: string, page: number = 1): boolean {
  if (!searchUrl) return false;
  if (/\{\{[^{}]*\bpage\b[^{}]*\}\}/.test(searchUrl)) return true;
  const scripts = searchUrl.match(/<js>[\s\S]*?<\/js>|@js:[\s\S]*$/gi);
  if (scripts?.some((script: string): boolean => /\bpage\b/.test(script))) return true;
  const address: string = searchUrl.replace(/<js>[\s\S]*?<\/js>|@js:[\s\S]*$/gi, '')
    .replace(/\{\{[\s\S]*?\}\}/g, (expression: string): string => encodeURIComponent(expression))
    .split(/,\s*(?=\{)/, 1)[0];
  return resolveListPageChoices(address, page) !== resolveListPageChoices(address, page + 1);
}

/** Size the next batch for the measured list viewport and keep a few rows ahead of a fling. */
export function bookViewportBatch(height: number, rowHeight: number): number {
  return Math.max(3, Math.ceil((height > 0 ? height : 640) / Math.max(1, rowHeight)) + 2);
}
