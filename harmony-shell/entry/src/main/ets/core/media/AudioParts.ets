import { util } from '@kit.ArkTS';
import { cryptoFramework } from '@kit.CryptoArchitectureKit';

/** 续播只保存摘要和进度，避免重复写入书源地址与请求选项。 */
export function audioBookmarkKey(reference: string): string {
  const digest: cryptoFramework.Md = cryptoFramework.createMd('SHA256');
  digest.updateSync({ data: util.TextEncoder.create('utf-8').encodeInto(reference) });
  let encoded: string = '';
  for (const byte of digest.digestSync().data) {
    encoded += byte.toString(16).padStart(2, '0');
  }
  return encoded;
}

/** 按自然断句拆分朗读任务，保证暂停后的重播范围有限。 */
export function splitSpeech(text: string): string[] {
  const sentences: string[] = text.match(/[^。！？!?；;\n]+[。！？!?；;]*|[。！？!?；;]+/g) ?? [];
  const parts: string[] = [];
  let pending: string = '';
  for (const sentence of sentences) {
    const value: string = sentence.trim();
    if (value.length === 0) continue;
    if (pending.length > 0 && pending.length + value.length > 160) {
      parts.push(pending);
      pending = '';
    }
    // 对没有标点的长段落按 Unicode 字符切分，避免拆开代理对。
    if (value.length > 160) {
      const chars: string[] = Array.from(value);
      for (let index: number = 0; index < chars.length; index += 160) {
        parts.push(chars.slice(index, index + 160).join(''));
      }
    } else {
      pending = pending.length > 0 ? pending + ' ' + value : value;
    }
  }
  if (pending.length > 0) parts.push(pending);
  return parts;
}

export interface SpeechPart {
  text: string;
  offset: number;
  length: number;
}

/** Offsets use the same UTF-16 space as the native reader, without paragraph separators. */
export function readerSpeechParts(paragraphs: string[]): SpeechPart[] {
  const parts: SpeechPart[] = [];
  let base = 0;
  for (const paragraph of paragraphs) {
    const sentence = /[^。！？!?；;.]+[。！？!?；;.] *|[^。！？!?；;.]+|[。！？!?；;.]+/g;
    let match = sentence.exec(paragraph);
    while (match !== null) {
      const trimmed = match[0].trimStart();
      const start = base + match.index + match[0].length - trimmed.length;
      let cursor = start;
      let text = '';
      for (const character of trimmed.trimEnd()) {
        if (text.length + character.length > 96) {
          parts.push({ text: text, offset: cursor, length: text.length });
          cursor += text.length;
          text = '';
        }
        text += character;
      }
      if (text.trim()) parts.push({ text: text, offset: cursor, length: text.length });
      match = sentence.exec(paragraph);
    }
    base += paragraph.length;
  }
  return parts;
}

/** AVPlayer 自行跟随重定向和媒体分片，仅允许可随播放器传播的请求头。 */
export function streamHeaders(headers: Record<string, string>): Record<string, string> {
  const allowed: string[] = ['accept', 'accept-language', 'user-agent', 'referer', 'origin'];
  const output: Record<string, string> = {};
  for (const name of Object.keys(headers)) {
    const raw: string = headers[name];
    if (typeof raw !== 'string') throw new Error('音频请求头必须为字符串');
    const value: string = raw.trim();
    if (value.length === 0) continue;
    const key: string = name.toLowerCase();
    if (!allowed.includes(key) || /[\r\n]/.test(value)) {
      throw new Error('该音频需要专用请求头，当前原生流播放无法使用');
    }
    // Referer 和 Origin 仅传站点来源，避免带出 URL 参数或路径内的令牌。
    if (key === 'referer' || key === 'origin') {
      const origin: RegExpMatchArray | null = value.match(/^https?:\/\/[a-z0-9.\-\[\]:]+(?=\/|$)/i);
      if (origin === null) {
        // Some imported rules use a bare hostname as the Referer value.
        if (key !== 'referer' || value.length > 253 ||
          !/^(?:[a-z0-9](?:[a-z0-9-]{0,61}[a-z0-9])?\.)+[a-z](?:[a-z0-9-]{0,61}[a-z0-9])?$/i.test(value)) {
          throw new Error('音频来源请求头无效');
        }
        output[name] = value;
      } else {
        output[name] = origin[0];
      }
    } else {
      output[name] = value;
    }
  }
  return output;
}
