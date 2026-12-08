/** 将不同来源的统一纯文本拆成 ArkUI 段落；只规范显示缩进，不修改书籍缓存。 */
export function splitReaderParagraphs(text: string): string[] {
  const normalized: string = text.replace(/\r\n|\n\r|\r/g, '\n');
  const lines: string[] = normalized.split('\n');
  const paragraphs: string[] = [];
  for (const line of lines) {
    if (line.trim().length > 0) {
      // 在线源和本地书籍的 trim 可能只清掉首段空白；统一为两个全角空格，避免重复缩进。
      // 缩进进入真实分页文字，段落续页不会被 Text.textIndent 错当成新段落再次缩进。
      const content: string = line.replace(/^[\t \u00A0\u3000]+/, '').trimEnd();
      paragraphs.push(`　　${content}`);
    }
  }
  return paragraphs;
}

/** 章首只显示标题正文，目录继续使用书籍提供的原始标题。 */
export function formatReaderChapterTitle(title: string): string {
  return title.trim().replace(/^第\s*[0-9０-９零〇○一二两兩三四五六七八九十百千万萬亿億廿卅壹贰貳叁參肆伍陆陸柒捌玖拾佰仟]+\s*章[\s:：、.．。\-—–]*/u, '').trim();
}

export function readerChapterGap(lines: number, lineHeight: number, available = Number.POSITIVE_INFINITY): number {
  return Math.max(0, Math.min(lines, Math.floor(available / lineHeight * 10) / 10)) * lineHeight;
}
