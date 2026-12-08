import { common } from '@kit.AbilityKit';
import { fileIo, picker } from '@kit.CoreFileKit';
import { util } from '@kit.ArkTS';
import { parseWebBookUrl } from '../book/WebBook';
import { BrowserEntry } from './BrowserStore';

const MAX_HTML_BYTES: number = 8 * 1024 * 1024;
const HTML_ENTITIES = new Map<string, string>([
  ['amp', '&'], ['lt', '<'], ['gt', '>'], ['quot', '"'], ['apos', "'"], ['nbsp', ' ']
]);

function decodeBookmarkHtml(text: string): string {
  return text.replace(/&(#x[\da-f]+|#\d+|amp|lt|gt|quot|apos|nbsp);/gi, (match: string, entity: string): string => {
    if (!entity.startsWith('#')) return HTML_ENTITIES.get(entity.toLowerCase()) ?? match;
    const hexadecimal = entity.charAt(1).toLowerCase() === 'x';
    const point = Number.parseInt(entity.slice(hexadecimal ? 2 : 1), hexadecimal ? 16 : 10);
    return point > 0 && point <= 0x10ffff && (point < 0xd800 || point > 0xdfff) ? String.fromCodePoint(point) : '\uFFFD';
  });
}

/** Read the standard browser HTML export as text. Folder headings are flattened. */
export function parseBrowserBookmarksHtml(html: string): BrowserEntry[] {
  const entries: BrowserEntry[] = [];
  const tokens = /<!--[\s\S]*?(?:-->|$)|<(script|style|template)\b(?:"[^"]*"|'[^']*'|[^"'<>])*>[\s\S]*?(?:<\/\1\s*>|$)|<a(?=\s|>)((?:"[^"]*"|'[^']*'|[^"'<>])*)>|<\/a\s*>/gi;
  const now = Date.now();
  let token: RegExpExecArray | null;
  let address = '';
  let titleStart = 0;
  while ((token = tokens.exec(html)) !== null) {
    if (token[2] !== undefined) {
      address = bookmarkLink(token[2]);
      titleStart = tokens.lastIndex;
    } else if (address && token[0].startsWith('</')) {
      const body = html.slice(titleStart, token.index).replace(/<!--[\s\S]*?-->|<[^>]*>/g, '');
      const title = decodeBookmarkHtml(body).replace(/\s+/g, ' ').trim().slice(0, 200);
      entries.push({ url: address, title: title || address, time: now, kind: 'visit' });
      address = '';
    }
  }
  return entries;
}

function bookmarkLink(tagAttributes: string): string {
  const attributes = /(?:^|\s)([\w:-]+)(?:\s*=\s*(?:"([^"]*)"|'([^']*)'|([^\s"'=<>`]+)))?/g;
  let attribute: RegExpExecArray | null;
  while ((attribute = attributes.exec(tagAttributes)) !== null) {
    if (attribute[1].toLowerCase() !== 'href') continue;
    const href = decodeBookmarkHtml(attribute[2] ?? attribute[3] ?? attribute[4] ?? '').trim();
    return /[\x00-\x1f\x7f]/.test(href) ? '' : parseWebBookUrl(href);
  }
  return '';
}

export async function selectBrowserBookmarksHtml(context: common.UIAbilityContext): Promise<BrowserEntry[] | null> {
  const options = new picker.DocumentSelectOptions();
  options.maxSelectNumber = 1;
  options.selectMode = picker.DocumentSelectMode.FILE;
  options.fileSuffixFilters = ['.html', '.htm'];
  const selected = await new picker.DocumentViewPicker(context).select(options);
  if (selected.length === 0) return null;
  const file = await fileIo.open(selected[0], fileIo.OpenMode.READ_ONLY);
  let buffer: ArrayBuffer;
  try {
    const size = (await fileIo.stat(file.fd)).size;
    if (size < 1 || size > MAX_HTML_BYTES) throw new Error('书签文件为空或超过 8 MiB');
    buffer = new ArrayBuffer(size);
    if (await fileIo.read(file.fd, buffer) !== size) throw new Error('书签文件读取不完整');
  } finally {
    await fileIo.close(file);
  }
  let html: string;
  try {
    html = util.TextDecoder.create('utf-8', { fatal: true }).decodeToString(new Uint8Array(buffer));
  } catch (_) {
    throw new Error('书签文件需要使用 UTF-8 编码');
  }
  return parseBrowserBookmarksHtml(html);
}
