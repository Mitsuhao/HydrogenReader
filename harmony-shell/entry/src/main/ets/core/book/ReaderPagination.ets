/** 一页中保留完整段落或段落切片；拼接全部页面必须与正文逐字一致。 */
export interface ReaderPage {
  paragraphs: string[];
  startOffset: number;
}

/**
 * 根据已排出的行组装页面，字符位置沿用 UTF-16，便于正文搜索和续读。
 */
export interface ReaderPaginationCursor {
  pages: ReaderPage[];
  endOffset: number;
  complete: boolean;
  advance: (maxPages: number) => boolean;
}

function readerPrefixEnd(text: string, end: number): number {
  const lead = text.charCodeAt(end - 1);
  const trail = text.charCodeAt(end);
  return lead >= 0xD800 && lead <= 0xDBFF && trail >= 0xDC00 && trail <= 0xDFFF ? end - 1 : end;
}

export type ReaderLineEnd = (text: string, start: number) => number;

function nextReaderCharacter(text: string, start: number): number {
  return Math.min(text.length, start + ((text.codePointAt(start) ?? 0) >= 0x10000 ? 2 : 1));
}

export function createReaderPagination(
  paragraphs: string[],
  maxHeight: number,
  lineHeight: number,
  paragraphSpacing: number,
  lineEnd: ReaderLineEnd,
  firstPageInset: number = 0,
  endAdornment: (paragraph: number) => string = () => '',
  renderedHeight?: (text: string) => number
): ReaderPaginationCursor {
  const pageHeight = Math.max(1, maxHeight);
  const heightPerLine = Math.max(1, lineHeight);
  let paragraphIndex = 0;
  let paragraphOffset = 0;

  const advance = (maxPages: number): boolean => {
    for (let step = 0; step < maxPages && paragraphIndex < paragraphs.length; step++) {
      let nextParagraph = paragraphIndex;
      let nextOffset = paragraphOffset;
      const fragments: string[] = [];
      let usedHeight = cursor.pages.length === 0 ? firstPageInset : 0;
      while (nextParagraph < paragraphs.length) {
        const paragraph = paragraphs[nextParagraph];
        if (paragraph.length === 0) {
          nextParagraph++;
          continue;
        }
        const spacing = fragments.length > 0 ? paragraphSpacing : 0;
        const available = pageHeight - usedHeight - spacing;
        const capacity = Math.floor((available + 0.5) / heightPerLine);
        if (capacity <= 0 && fragments.length > 0) break;

        const adornment = endAdornment(nextParagraph);
        const decorated = paragraph + adornment;
        const ends: number[] = [];
        let boundary = nextOffset;
        for (let line = 0; line < Math.max(1, capacity) && boundary < decorated.length; line++) {
          const nativeEnd = readerPrefixEnd(decorated, Math.min(decorated.length, lineEnd(decorated, boundary)));
          boundary = nativeEnd > boundary ? nativeEnd : nextReaderCharacter(decorated, boundary);
          if (boundary >= decorated.length) ends.push(paragraph.length);
          else if (boundary < paragraph.length) ends.push(boundary);
        }

        // Check ArkUI's fragment height against the native wrap, including the final comment badge.
        // Any retreat uses a complete native line boundary.
        let shown = false;
        while (ends.length > 0) {
          const end = ends[ends.length - 1];
          const fragment = paragraph.slice(nextOffset, end);
          const height = renderedHeight?.(end === paragraph.length ? fragment + adornment : fragment) ??
            ends.length * heightPerLine;
          if (height <= available + 0.5) {
            fragments.push(fragment);
            usedHeight += spacing + height;
            nextOffset = end;
            shown = true;
            break;
          }
          ends.pop();
        }
        if (!shown) {
          if (fragments.length > 0) break;
          // A very short viewport must still advance by a complete Unicode character.
          let end = nextReaderCharacter(paragraph, nextOffset);
          const oneLine = readerPrefixEnd(paragraph, Math.min(paragraph.length, lineEnd(paragraph, nextOffset)));
          if (oneLine > end) end = oneLine;
          if (adornment.length > 0 && end === paragraph.length && nextReaderCharacter(paragraph, nextOffset) < end) {
            end = readerPrefixEnd(paragraph, end - 1);
          }
          fragments.push(paragraph.slice(nextOffset, end));
          nextOffset = end;
          if (nextOffset >= paragraph.length) {
            nextParagraph++;
            nextOffset = 0;
          }
          break;
        }
        if (nextOffset < paragraph.length) break;
        nextParagraph++;
        nextOffset = 0;
      }

      paragraphIndex = nextParagraph;
      paragraphOffset = nextOffset;
      if (fragments.length > 0) {
        cursor.pages.push({ paragraphs: fragments, startOffset: cursor.endOffset });
        for (const fragment of fragments) cursor.endOffset += fragment.length;
      }
    }
    cursor.complete = paragraphIndex >= paragraphs.length;
    return cursor.complete;
  };
  const cursor: ReaderPaginationCursor = { pages: [], endOffset: 0, complete: paragraphs.length === 0,
    advance: advance };
  return cursor;
}

export function paginateReaderText(
  paragraphs: string[], maxHeight: number, lineHeight: number, paragraphSpacing: number,
  lineEnd: ReaderLineEnd, firstPageInset: number = 0, endAdornment: (paragraph: number) => string = () => '',
  renderedHeight?: (text: string) => number
): ReaderPage[] {
  const cursor = createReaderPagination(paragraphs, maxHeight, lineHeight, paragraphSpacing, lineEnd,
    firstPageInset, endAdornment, renderedHeight);
  cursor.advance(Infinity);
  return cursor.pages;
}

/** Find the page that still contains the first visible character before reflow. */
export function readerPageForOffset(pages: ReaderPage[], offset: number): number {
  let low: number = 0;
  let high: number = pages.length - 1;
  while (low < high) {
    const middle: number = Math.ceil((low + high) / 2);
    if (pages[middle].startOffset <= offset) {
      low = middle;
    } else {
      high = middle - 1;
    }
  }
  return low;
}
