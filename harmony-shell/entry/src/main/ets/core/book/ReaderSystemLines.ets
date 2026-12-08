import { text } from '@kit.ArkGraphics2D';

const MAX_CACHED_PARAGRAPHS: number = 192;
const MAX_CACHED_BREAKS: number = 2048;

/** One cache per set of text metrics. The viewport height does not affect line breaks. */
export class ReaderSystemLines {
  private readonly width: number;
  private readonly style: text.ParagraphStyle;
  private readonly breaks = new Map<string, Map<number, number>>();
  private readonly heights = new Map<string, number>();
  private measuredLineHeight: number = 0;
  private source: string = '';
  private active: Map<number, number> = new Map();
  private typeset: text.LineTypeset | null = null;
  private indexKind: number = -1;
  private utf16ToNative: Map<number, number> | null = null;
  private nativeToUtf16: Map<number, number> | null = null;

  constructor(width: number, fontSize: number, family: string, weight: text.FontWeight, spacing: number,
    justify: boolean) {
    this.width = Math.max(1, width);
    this.style = {
      wordBreak: text.WordBreak.BREAK_WORD,
      align: justify ? text.TextAlign.JUSTIFY : text.TextAlign.START,
      textStyle: { fontSize: fontSize, fontFamilies: family.length > 0 ? [family] : [],
        fontWeight: weight, letterSpacing: spacing }
    };
  }

  end(value: string, offset: number): number {
    if (value !== this.source) this.select(value);
    const cached = this.active.get(offset);
    if (cached !== undefined) return cached;

    if (this.typeset === null) {
      this.typeset = this.build(value);
      this.buildIndexMap(value);
    }
    const nativeStart = this.utf16ToNative?.get(offset) ?? offset;
    const count = this.typeset.getLineBreak(nativeStart, this.width);
    const nativeEnd = nativeStart + count;
    const end = this.nativeToUtf16?.get(nativeEnd) ?? nativeEnd;
    const boundary = Math.min(value.length, end);
    if (!Number.isInteger(boundary) || boundary <= offset) return offset;
    if (this.active.size < MAX_CACHED_BREAKS) this.active.set(offset, boundary);
    return boundary;
  }

  measuredHeight(value: string, lineHeight: number, measure: (text: string) => number): number {
    if (lineHeight !== this.measuredLineHeight) {
      this.measuredLineHeight = lineHeight;
      this.heights.clear();
    }
    const cached = this.heights.get(value);
    if (cached !== undefined) return cached;
    const height = measure(value);
    if (this.heights.size >= MAX_CACHED_PARAGRAPHS) {
      for (const oldest of this.heights.keys()) {
        this.heights.delete(oldest);
        break;
      }
    }
    this.heights.set(value, height);
    return height;
  }

  private select(value: string): void {
    const known = this.breaks.get(value);
    this.breaks.delete(value);
    this.active = known ?? new Map<number, number>();
    this.breaks.set(value, this.active);
    if (this.breaks.size > MAX_CACHED_PARAGRAPHS) {
      for (const oldest of this.breaks.keys()) {
        this.breaks.delete(oldest);
        break;
      }
    }
    this.source = value;
    this.typeset = null;
  }

  private build(value: string): text.LineTypeset {
    const builder = new text.ParagraphBuilder(this.style, text.FontCollection.getGlobalInstance());
    builder.addText(value);
    return builder.buildLineTypeset();
  }

  private buildIndexMap(value: string): void {
    // The text APIs use native character indices. Keep page and bookmark offsets in UTF-16.
    if (this.indexKind < 0) this.indexKind = this.build('A🙂B').getLineBreak(0, 1000000);
    this.utf16ToNative = null;
    this.nativeToUtf16 = null;
    if (this.indexKind === 4 || (this.indexKind === 3 && !/[\uD800-\uDBFF]/.test(value))) return;
    const toNative = new Map<number, number>();
    const toUtf16 = new Map<number, number>();
    let index = 0;
    let native = 0;
    while (index < value.length) {
      toNative.set(index, native);
      toUtf16.set(native, index);
      const codePoint = value.codePointAt(index) ?? 0;
      index += codePoint >= 0x10000 ? 2 : 1;
      if (this.indexKind === 6) {
        native += codePoint >= 0x10000 ? 4 : codePoint >= 0x800 ? 3 : codePoint >= 0x80 ? 2 : 1;
      } else {
        native++;
      }
    }
    toNative.set(value.length, native);
    toUtf16.set(native, value.length);
    this.utf16ToNative = toNative;
    this.nativeToUtf16 = toUtf16;
  }
}
