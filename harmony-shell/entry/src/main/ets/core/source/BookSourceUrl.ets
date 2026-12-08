import { url } from '@kit.ArkTS';

/** 按标准 URL 语义区分路径、查询和片段；绝对 HTTP 地址不依赖书源标识。 */
export function resolveBookSourceUrl(rawUrl: string, baseUrl: string, validateHttp = false): string {
  const value: string = rawUrl.trim();
  if (validateHttp && (!value || /^https?:\/\/(?:[\/\\?#\s]|$)/i.test(value))) {
    throw new Error('书源请求地址无效');
  }
  if (/^https?:\/\//i.test(value)) {
    // 校验绝对请求地址，但保留原始查询（包括显式字符集编码）。
    if (validateHttp && !url.URL.parseURL(value).hostname) throw new Error('书源请求缺少主机名');
    return value;
  }
  const base: string = baseUrl.trim();
  if (!/^https?:\/\//i.test(base)) {
    throw new Error(`书源基准地址无效：${baseUrl}`);
  }
  const resolved = url.URL.parseURL(value, base);
  if (!/^https?:\/\//i.test(resolved.href) || (validateHttp && !resolved.hostname)) {
    throw new Error('书源地址仅支持 HTTP 或 HTTPS');
  }
  return resolved.href;
}
