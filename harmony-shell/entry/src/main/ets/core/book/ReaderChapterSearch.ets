export const CHAPTER_SEARCH_LIMIT: number = 200;

export interface ChapterSearchHit {
  paragraph: number;
  start: number;
  end: number;
  offset: number;
  before: string;
  match: string;
  after: string;
}

export interface ChapterSearchResult {
  hits: ChapterSearchHit[];
  truncated: boolean;
}

/** Search the displayed text and use the same UTF-16 offsets as native pagination. */
export function searchReaderChapter(paragraphs: string[], query: string): ChapterSearchResult {
  const hits: ChapterSearchHit[] = [];
  const keyword = query.trim();
  if (!keyword) return { hits: hits, truncated: false };
  let offset = 0;
  for (let index = 0; index < paragraphs.length; index++) {
    const text = paragraphs[index];
    let start = text.indexOf(keyword);
    while (start >= 0) {
      if (hits.length === CHAPTER_SEARCH_LIMIT) return { hits: hits, truncated: true };
      const end = start + keyword.length;
      let left = Math.max(0, start - 20);
      let right = Math.min(text.length, end + 20);
      if (left > 0 && text.charCodeAt(left) >= 0xDC00 && text.charCodeAt(left) <= 0xDFFF) left--;
      if (right < text.length && text.charCodeAt(right) >= 0xDC00 && text.charCodeAt(right) <= 0xDFFF) right++;
      hits.push({ paragraph: index, start: start, end: end, offset: offset + start,
        before: (left > 0 ? '…' : '') + text.slice(left, start), match: text.slice(start, end),
        after: text.slice(end, right) + (right < text.length ? '…' : '') });
      start = text.indexOf(keyword, end);
    }
    offset += text.length;
  }
  return { hits: hits, truncated: false };
}

/** Highlight only the part of a hit on this fragment when a page splits inside it. */
export function chapterSearchHighlight(text: string, fragmentOffset: number, hitOffset: number,
  hitLength: number): string[] {
  const start = Math.max(0, hitOffset - fragmentOffset);
  const end = Math.min(text.length, hitOffset + hitLength - fragmentOffset);
  if (end <= start) return [text, '', ''];
  return [text.slice(0, start), text.slice(start, end), text.slice(end)];
}
