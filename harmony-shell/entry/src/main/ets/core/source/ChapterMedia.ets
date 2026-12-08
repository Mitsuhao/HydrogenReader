import { parseSourceUrlOptions, resolveSourceRequestUrl, sourceRequestAddress } from './BookSourceNetwork';

export interface ChapterBlock {
  kind: string;
  text?: string;
  url?: string;
}

export interface ChapterMedia {
  kind: string;
  blocks: ChapterBlock[];
}

export function declaredChapterMedia(sourceType: number, chapterUrl: string = ''): string {
  if (sourceType === 1) return 'audio';
  if (sourceType === 2) return 'image';
  if (sourceType === 4) return 'video';
  if (!chapterUrl.trimStart().startsWith('data:')) return '';
  const address: string = sourceRequestAddress(chapterUrl);
  const options: string = chapterUrl.trim().substring(address.length).trimStart();
  if (!options.startsWith(',')) return '';
  try {
    const inlineType = parseSourceUrlOptions(options.substring(1)).type;
    if (inlineType === 'comic' || inlineType === 'image') return 'image';
    if (inlineType === 'audio' || inlineType === 'video') return inlineType;
  } catch (_) {
    // The regular chapter request reports malformed options.
  }
  return '';
}

function mediaExtension(address: string): string {
  const path: string = address.split(/[?#]/)[0];
  if (/\.(?:apng|avif|gif|jpe?g|png|webp)$/i.test(path)) return 'image';
  if (/\.(?:aac|flac|m4a|m4b|mp3|oga|opus|wav)$/i.test(path)) return 'audio';
  if (/\.(?:m4v|ogv)$/i.test(path)) return 'video';
  // 通用容器可只含音频，需要书源声明、HTML 元素或实际轨道才能区分。
  return '';
}

function resolveMediaBlock(candidate: string, base: string, declared: string): ChapterBlock | null {
  const decoded: string = candidate.trim().replace(/&(?:amp|quot|#34|#x22);/gi,
    (entity: string): string => entity.toLowerCase() === '&amp;' ? '&' : '"');
  const address: string = sourceRequestAddress(decoded);
  const container: boolean = /\.(?:mp4|m3u8|mpd|mkv|mov|ogg|webm)(?:[?#]|$)/i.test(address);
  const kind: string = mediaExtension(address) || declared || (container ? 'media' : '');
  if (!kind || !address || /\s|[<>]/.test(address) ||
    (/^[A-Za-z][A-Za-z0-9+.-]*:/.test(address) && !/^https?:\/\//i.test(address))) return null;
  if (!/^(?:https?:\/\/|\/|\.\.?\/)/i.test(address) && !/^[^/]+\/|\.[a-z0-9]+(?:[?#]|$)/i.test(address)) return null;
  try {
    return { kind: kind, url: resolveSourceRequestUrl(decoded, base) };
  } catch (_) {
    return null;
  }
}

function sourceAttribute(attributes: string, name: string): string {
  const pattern: RegExp = new RegExp('(?:^|\\s)' + name + '\\s*=\\s*(?:"([^"]*)"|\'([^\']*)\'|([^\\s"\'=<>`]+))', 'i');
  const match: RegExpExecArray | null = pattern.exec(attributes);
  return match === null ? '' : match[1] ?? match[2] ?? match[3] ?? '';
}

function protectMediaUrlOptions(html: string): string {
  // Legado rules sometimes place literal request-option JSON inside a double-quoted src attribute.
  const pattern = /(<(?:img|audio|video|source)\b(?:"[^"]*"|'[^']*'|[^'"<>])*?\s(?:src|data-src)\s*=\s*"[^"<>\r\n]*?,\s*)(\{(?:"(?:\\.|[^"\\])*"|[^"<>])*?\})(?=\s*")/gi;
  return html.replace(pattern, (whole: string, prefix: string, options: string): string => {
    try {
      parseSourceUrlOptions(options);
      return prefix + options.replace(/"/g, '&quot;');
    } catch (_) {
      return whole;
    }
  });
}

/** 从规则输出提取内容块。此处只解析和解析相对地址，实际请求留给原生组件。 */
export class ChapterMediaCollector {
  private readonly declared: string;
  private readonly blocks: ChapterBlock[] = [];

  constructor(sourceType: number, chapterUrl: string = '') {
    this.declared = declaredChapterMedia(sourceType, chapterUrl);
  }

  addVideoIntent(address: string): void {
    this.blocks.push({ kind: 'video', url: address });
  }

  addPage(raw: string, base: string, formatted: string, format: (value: string) => string): boolean {
    const html: string = protectMediaUrlOptions(raw.replace(/<!--[\s\S]*?-->|<(script|style)\b[^>]*>[\s\S]*?<\/\1\s*>/gi, ''));
    const fragments: ChapterBlock[] = [];
    const tag: RegExp = /<(\/?)(img|audio|video|source)\b((?:"[^"]*"|'[^']*'|[^'">])*)>/gi;
    let cursor: number = 0;
    let owner: string = '';
    let hasSource: boolean = false;
    let match: RegExpExecArray | null = tag.exec(html);
    while (match !== null) {
      if (!owner) this.addText(fragments, format(html.substring(cursor, match.index)));
      cursor = tag.lastIndex;
      const name: string = match[2].toLowerCase();
      if (match[1]) {
        if (owner === name) owner = '';
      } else if (name === 'img' || name === 'audio' || name === 'video') {
        if (name !== 'img') {
          owner = /\/\s*$/.test(match[3]) ? '' : name;
          hasSource = false;
        }
        const src: string = sourceAttribute(match[3], 'src') ||
          (name === 'img' ? sourceAttribute(match[3], 'data-src') : '');
        // 阅读规则可把评论交互伪装成图片。此类控件不属于章节媒体。
        const commentCard: boolean = name === 'img' && !this.declared &&
          /(?:showFanqieComment|showCmt)\s*\(/i.test(match[3]);
        const block: ChapterBlock | null = commentCard ? null : resolveMediaBlock(src, base, name === 'img' ? 'image' : name);
        if (block !== null) {
          fragments.push(block);
          if (owner) hasSource = true;
        }
      } else if (owner && !hasSource) {
        const block: ChapterBlock | null = resolveMediaBlock(sourceAttribute(match[3], 'src'), base, owner);
        if (block !== null) {
          fragments.push(block);
          hasSource = true;
        }
      }
      match = tag.exec(html);
    }
    if (fragments.some((block: ChapterBlock) => block.kind !== 'text')) {
      if (!owner) this.addText(fragments, format(html.substring(cursor)));
      fragments.forEach((block: ChapterBlock) => this.blocks.push(block));
      return true;
    }
    const lines: string[] = html.split(/\r\n|\n\r|\r|\n/).filter((line: string) => line.trim().length > 0);
    const links: ChapterBlock[] = [];
    for (const line of lines) {
      const block: ChapterBlock | null = resolveMediaBlock(line, base, this.declared);
      if (block === null) break;
      links.push(block);
    }
    if (links.length > 0 && links.length === lines.length) {
      links.forEach((block: ChapterBlock) => this.blocks.push(block));
      return true;
    }
    this.addText(this.blocks, formatted);
    return false;
  }

  private addText(blocks: ChapterBlock[], text: string): void {
    const plain: string = text.replace(/<\/?(?:article|section|div|span|body|main)\b[^>]*>/gi, '').trim();
    if (plain) blocks.push({ kind: 'text', text: plain });
  }

  finish(): ChapterMedia | undefined {
    const first: ChapterBlock | undefined = this.blocks.find((block: ChapterBlock) => block.kind !== 'text');
    if (first === undefined) {
      if (this.declared) throw new Error('书源未返回可识别的媒体资源');
      return undefined;
    }
    const homogeneous: boolean = this.blocks.every((block: ChapterBlock) => block.kind === first.kind);
    return { kind: homogeneous ? (first.kind === 'image' ? 'comic' : first.kind) : 'mixed', blocks: this.blocks };
  }
}
