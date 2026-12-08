import { BookChapter } from './Book';

/** Match by TOC index but walk in display order, excluding volume labels. */
export function chapterPrefetchTargets(chapters: BookChapter[], chapterIndex: number, count: number = 2): BookChapter[] {
  const readable: BookChapter[] = chapters.filter((chapter: BookChapter) => !chapter.isVolume);
  const current: number = readable.findIndex((chapter: BookChapter) => chapter.index === chapterIndex);
  const result: BookChapter[] = [];
  if (current < 0) return result;
  for (let offset = 1; offset <= count && offset < readable.length; offset++) {
    const next: BookChapter | undefined = readable[current + offset];
    if (next !== undefined && (!next.isVip || next.isPay)) result.push(next);
    const previous: BookChapter | undefined = readable[current - offset];
    if (previous !== undefined && (!previous.isVip || previous.isPay)) result.push(previous);
  }
  return result;
}
