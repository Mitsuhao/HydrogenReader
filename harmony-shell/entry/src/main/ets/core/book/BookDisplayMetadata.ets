const RATING_LABEL: RegExp = /^(?:(?:豆瓣|网站|读者)?(?:评分|得分)|rating|score)\s*[:：]?\s*/i;

function ratingText(value: string): string {
  const score = value.trim().replace(RATING_LABEL, '');
  if (!/^\d{1,3}(?:\.\d{1,2})?\s*(?:分|\/\s*(?:5|10|100)|%)?$/.test(score)) return '';
  const amount = parseFloat(score);
  const scale = score.match(/\/\s*(\d+)$/);
  if (amount > (scale ? Number(scale[1]) : 100)) return '';
  return score;
}

/** Legado's kind field uses commas and line breaks. Some sources also use Chinese separators. */
export function bookTags(value: string | undefined, limit: number = 12): string[] {
  const result: string[] = [];
  const seen = new Set<string>();
  for (const part of (typeof value === 'string' ? value : '').slice(0, 4096).split(/[,，、;；\r\n]+/)) {
    const text = part.trim();
    const key = text.toLowerCase();
    if (!text || text.length > 80 || /\{\{|@js:|<\/?js\b/i.test(text) || seen.has(key)) continue;
    result.push(text);
    seen.add(key);
    if (result.length >= limit) break;
  }
  return result;
}

export function sourceBookRating(value?: string, kind?: string): string {
  const explicit = typeof value === 'string' ? ratingText(value) : '';
  if (explicit) return explicit;
  for (const tag of bookTags(kind)) {
    if (RATING_LABEL.test(tag)) {
      const rating = ratingText(tag);
      if (rating) return rating;
    }
  }
  return '';
}

export function sourceBookTags(kind?: string, limit: number = 12): string[] {
  return bookTags(kind).filter((tag: string): boolean => !RATING_LABEL.test(tag)).slice(0, limit);
}
