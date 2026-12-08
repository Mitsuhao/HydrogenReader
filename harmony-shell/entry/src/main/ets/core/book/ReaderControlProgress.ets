import { BookChapter } from './Book';

export function readerProgressPercent(value: number, total: number): number {
  if (!Number.isFinite(value) || !Number.isFinite(total) || total <= 0) return 0;
  return Math.max(0, Math.min(100, 100 * value / total));
}

/** The full-book estimate weighs each readable chapter equally. Volume headings are excluded. */
export function readerBookProgress(chapters: BookChapter[], index: number, chapterPercent: number): number {
  let before = 0;
  let count = 0;
  let found = false;
  for (const chapter of chapters) {
    if (chapter.isVolume) continue;
    count++;
    if (chapter.index === index) found = true;
    if (!found) before++;
  }
  return found ? readerProgressPercent(before + chapterPercent / 100, count) : 0;
}
