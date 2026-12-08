/** 与 Sigma BookListRule 对齐的列表字段。 */
export interface BookListRule {
  bookList?: string;
  name?: string;
  author?: string;
  intro?: string;
  kind?: string;
  rating?: string;
  score?: string;
  lastChapter?: string;
  updateTime?: string;
  bookUrl?: string;
  coverUrl?: string;
  wordCount?: string;
}

export interface SearchRule extends BookListRule {
  checkKeyWord?: string;
}

export interface ExploreRule extends BookListRule {
}

/** Sigma 详情规则；阶段 2C 由 BookSourceInfoService 执行已支持的 @js: 字段。 */
export interface BookInfoRule {
  init?: string;
  name?: string;
  author?: string;
  intro?: string;
  kind?: string;
  rating?: string;
  score?: string;
  lastChapter?: string;
  updateTime?: string;
  coverUrl?: string;
  tocUrl?: string;
  wordCount?: string;
  canReName?: string;
  downloadUrls?: string;
}

export interface TocRule {
  preUpdateJs?: string;
  chapterList?: string;
  chapterName?: string;
  chapterUrl?: string;
  formatJs?: string;
  isVolume?: string;
  isVip?: string;
  isPay?: string;
  updateTime?: string;
  nextTocUrl?: string;
}

/** Sigma 的副文、图片解密和事件回调字段必须保留。 */
export interface ContentRule {
  content?: string;
  subContent?: string;
  title?: string;
  nextContentUrl?: string;
  webJs?: string;
  sourceRegex?: string;
  replaceRegex?: string;
  imageStyle?: string;
  imageDecode?: string;
  payAction?: string;
  callBackJs?: string;
}

export interface ReviewRule {
  reviewUrl?: string;
  avatarRule?: string;
  contentRule?: string;
  postTimeRule?: string;
  reviewQuoteUrl?: string;
  voteUpUrl?: string;
  voteDownUrl?: string;
  postReviewUrl?: string;
  postQuoteUrl?: string;
  deleteUrl?: string;
  enabled?: boolean;
  reviewSummaryUrl?: string;
  summaryListRule?: string;
  summaryParagraphIndexRule?: string;
  summaryParagraphDataRule?: string;
  summaryCountRule?: string;
  reviewDetailUrl?: string;
  reviewDetailNextPageUrl?: string;
  detailListRule?: string;
  detailIdRule?: string;
  detailNameRule?: string;
  detailContentRule?: string;
}

/**
 * Sigma BookSource 的跨平台数据表示。
 * 不包含 Android Parcelable／Room 注解，但 JSON 字段名保持不变。
 */
export interface BookSource {
  bookSourceUrl: string;
  bookSourceName: string;
  bookSourceGroup?: string;
  bookSourceType: number;
  bookUrlPattern?: string;
  customOrder: number;
  enabled: boolean;
  enabledExplore: boolean;
  jsLib?: string;
  enabledCookieJar?: boolean;
  concurrentRate?: string;
  header?: string;
  loginUrl?: string;
  loginUi?: string;
  loginCheckJs?: string;
  coverDecodeJs?: string;
  bookSourceComment?: string;
  variableComment?: string;
  lastUpdateTime: number;
  respondTime: number;
  weight?: number;
  exploreUrl?: string;
  exploreScreen?: string;
  ruleExplore?: ExploreRule;
  searchUrl?: string;
  ruleSearch?: SearchRule;
  ruleBookInfo?: BookInfoRule;
  ruleToc?: TocRule;
  ruleContent?: ContentRule;
  ruleReview?: ReviewRule;
  eventListener?: boolean;
  customButton?: boolean;
}

export const MAX_BOOK_SOURCE_COUNT = 25000;
export const MAX_BOOK_SOURCE_BYTES = 64 * 1024 * 1024;

export function isValidBookSource(source: BookSource): boolean {
  return !!source && typeof source.bookSourceUrl === 'string' && !!source.bookSourceUrl.trim() &&
    typeof source.bookSourceName === 'string' && !!source.bookSourceName.trim();
}

export function validateBookSources(sources: BookSource[]): BookSource[] {
  if (sources.length > MAX_BOOK_SOURCE_COUNT) throw new Error('书源数量超过上限');
  for (let index = 0; index < sources.length; index++) {
    if (!isValidBookSource(sources[index])) throw new Error(`第 ${index + 1} 个书源缺少有效的 bookSourceUrl 或 bookSourceName`);
  }
  return sources;
}

function decodeRuleObject(value: Object | undefined, field: string, strict: boolean): Object | undefined {
  if (typeof value !== 'string') return value;
  try {
    const parsed: Object | null = JSON.parse(value);
    if (parsed === null) return undefined;
    if (typeof parsed === 'object' && !Array.isArray(parsed)) return parsed;
  } catch (_) {
    // The parser error can contain source credentials or unredacted rule text.
  }
  if (strict) throw new Error(`书源字段 ${field} 需要有效的 JSON 规则对象`);
  return value;
}

/** Sigma accepts rule objects and JSON-encoded rule objects in the same source. */
export function normalizeBookSourceRules(source: BookSource, strict: boolean = true): BookSource {
  if (typeof source.ruleSearch !== 'string' && typeof source.ruleExplore !== 'string' &&
    typeof source.ruleBookInfo !== 'string' && typeof source.ruleToc !== 'string' &&
    typeof source.ruleContent !== 'string' && typeof source.ruleReview !== 'string') return source;
  const normalized = copyBookSource(source);
  normalized.ruleSearch = decodeRuleObject(normalized.ruleSearch, 'ruleSearch', strict) as SearchRule | undefined;
  normalized.ruleExplore = decodeRuleObject(normalized.ruleExplore, 'ruleExplore', strict) as ExploreRule | undefined;
  normalized.ruleBookInfo = decodeRuleObject(normalized.ruleBookInfo, 'ruleBookInfo', strict) as BookInfoRule | undefined;
  normalized.ruleToc = decodeRuleObject(normalized.ruleToc, 'ruleToc', strict) as TocRule | undefined;
  normalized.ruleContent = decodeRuleObject(normalized.ruleContent, 'ruleContent', strict) as ContentRule | undefined;
  normalized.ruleReview = decodeRuleObject(normalized.ruleReview, 'ruleReview', strict) as ReviewRule | undefined;
  return normalized;
}

/**
 * 支持 Legado 常用的单对象和数组导出格式，直接保留全部 JSON 字段。
 * 任一元素无效都会使本次导入失败，避免静默丢弃或部分导入。
 */
export function parseBookSources(json: string, strictRules: boolean = true): BookSource[] {
  let parsed: BookSource | BookSource[];
  try {
    // 兼容部分 Windows 编辑器写出的 UTF-8 BOM，其余内容不做隐式修改。
    parsed = JSON.parse(json.replace(/^\uFEFF/, '')) as BookSource | BookSource[];
  } catch (error) {
    const message: string = error instanceof Error ? error.message : String(error);
    throw new Error(`书源 JSON 格式错误：${message}`);
  }
  const sources: BookSource[] = Array.isArray(parsed) ? parsed : [parsed];
  if (sources.length === 0) {
    throw new Error('书源数组为空，没有可导入的内容');
  }
  return validateBookSources(sources).map((source: BookSource) => normalizeBookSourceRules(source, strictRules));
}

/** rawfile 内置样本仍要求每个文件只包含一个书源。 */
export function parseBookSource(json: string): BookSource {
  const sources: BookSource[] = parseBookSources(json);
  if (sources.length !== 1) {
    throw new Error(`单个 rawfile 书源文件应包含 1 个书源，实际为 ${sources.length} 个`);
  }
  return sources[0];
}

/** 书源来自纯 JSON，启停时通过 JSON 拷贝避免 ArkTS 接口对象展开限制。 */
export function copyBookSource(source: BookSource): BookSource {
  return JSON.parse(JSON.stringify(source)) as BookSource;
}

/** 与 Sigma SearchBook 对齐的搜索结果；界面只读取其中需要的字段。 */
export interface SearchBook {
  bookUrl: string;
  origin: string;
  originName: string;
  type: number;
  name: string;
  author: string;
  kind?: string;
  rating?: string;
  coverUrl?: string;
  intro?: string;
  wordCount?: string;
  latestChapterTitle?: string;
  tocUrl: string;
  time: number;
  variable?: string;
  originOrder: number;
  chapterWordCount: number;
  respondTime: number;
  /** 此搜索结果直接从详情规则解析，打开时可复用已获得的字段。 */
  detailResolved?: boolean;
  downloadUrls?: string[];
}
