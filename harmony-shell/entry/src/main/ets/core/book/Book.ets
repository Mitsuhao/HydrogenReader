import { SearchBook } from '../source/BookSource';

export interface MixedChapterPosition {
  blockIndex: number;
  fraction: number;
}

export function normalizeMixedChapterPosition(position?: MixedChapterPosition): MixedChapterPosition | undefined {
  if (!position || !Number.isSafeInteger(position.blockIndex) || position.blockIndex < 0 ||
    !Number.isFinite(position.fraction) || position.fraction < 0 || position.fraction > 1) return undefined;
  return { blockIndex: position.blockIndex, fraction: position.fraction };
}

/**
 * 与 Sigma Book 对齐的跨平台字段。
 * Android Room、Parcelable 和阅读配置方法不属于 ArkTS 数据模型，后续由原生存储与阅读模块实现。
 */
export interface Book {
  bookUrl: string;
  tocUrl: string;
  origin: string;
  originName: string;
  name: string;
  author: string;
  kind?: string;
  rating?: string;
  customTag?: string;
  coverUrl?: string;
  customCoverUrl?: string;
  intro?: string;
  customIntro?: string;
  charset?: string;
  type: number;
  group: number;
  latestChapterTitle?: string;
  latestChapterTime: number;
  lastCheckTime: number;
  lastCheckCount: number;
  totalChapterNum: number;
  durChapterTitle?: string;
  /** 续读匹配目录时使用的章名，正文规则和替换规则可以另设显示标题。 */
  durChapterTocTitle?: string;
  durChapterIndex: number;
  durVolumeIndex: number;
  chapterInVolumeIndex: number;
  durChapterPos: number;
  /** UTF-16 anchor shared by the scrolling and paged text reader. */
  durChapterTextOffset?: number;
  durChapterPageMode?: number;
  durChapterMixedPosition?: MixedChapterPosition;
  durChapterTime: number;
  wordCount?: string;
  canUpdate: boolean;
  order: number;
  originOrder: number;
  variable?: string;
  syncTime: number;
  infoHtml?: string;
  tocHtml?: string;
  downloadUrls?: string[];
  /** 网络正文沙盒缓存路径与正式章节文件数量，不包含目录或正文本身。 */
  cacheDir?: string;
  cachedChapterCount?: number;
  /** React 使用 0 到 1 的相对位置，ArkUI 的页码／像素仍使用 durChapterPos。 */
  webChapterIndex?: number;
  webChapterPosition?: number;
  /** EPUB native reader: chapter resource and DOM locator, independent of ArkUI page/pixel offsets. */
  epubChapterResource?: string;
  epubLocation?: string;
  useReplaceRule?: boolean;
}

/**
 * ArkTS 不支持接口对象展开，书架更新时通过显式拷贝生成新对象。
 * 新数组和新对象能保证 @State 与 @Builder 正确刷新。
 */
export function copyBook(book: Book): Book {
  return {
    bookUrl: book.bookUrl,
    tocUrl: book.tocUrl,
    origin: book.origin,
    originName: book.originName,
    name: book.name,
    author: book.author,
    kind: book.kind,
    rating: book.rating,
    customTag: book.customTag,
    coverUrl: book.coverUrl,
    customCoverUrl: book.customCoverUrl,
    intro: book.intro,
    customIntro: book.customIntro,
    charset: book.charset,
    type: book.type,
    group: book.group,
    latestChapterTitle: book.latestChapterTitle,
    latestChapterTime: book.latestChapterTime,
    lastCheckTime: book.lastCheckTime,
    lastCheckCount: book.lastCheckCount,
    totalChapterNum: book.totalChapterNum,
    durChapterTitle: book.durChapterTitle,
    durChapterTocTitle: book.durChapterTocTitle,
    durChapterIndex: book.durChapterIndex,
    durVolumeIndex: book.durVolumeIndex,
    chapterInVolumeIndex: book.chapterInVolumeIndex,
    durChapterPos: book.durChapterPos,
    durChapterTextOffset: book.durChapterTextOffset,
    durChapterPageMode: book.durChapterPageMode,
    durChapterMixedPosition: normalizeMixedChapterPosition(book.durChapterMixedPosition),
    durChapterTime: book.durChapterTime,
    wordCount: book.wordCount,
    canUpdate: book.canUpdate,
    order: book.order,
    originOrder: book.originOrder,
    variable: book.variable,
    syncTime: book.syncTime,
    infoHtml: book.infoHtml,
    tocHtml: book.tocHtml,
    downloadUrls: book.downloadUrls,
    cacheDir: book.cacheDir,
    cachedChapterCount: book.cachedChapterCount,
    webChapterIndex: book.webChapterIndex,
    webChapterPosition: book.webChapterPosition,
    epubChapterResource: book.epubChapterResource,
    epubLocation: book.epubLocation,
    useReplaceRule: book.useReplaceRule
  };
}

/** 搜索结果进入详情流程时，保留书源身份与搜索阶段已经获得的字段。 */
export function createBookFromSearch(searchBook: SearchBook): Book {
  const now: number = Date.now();
  return {
    bookUrl: searchBook.bookUrl,
    tocUrl: searchBook.tocUrl,
    origin: searchBook.origin,
    originName: searchBook.originName,
    name: searchBook.name,
    author: searchBook.author,
    kind: searchBook.kind,
    rating: searchBook.rating,
    coverUrl: searchBook.coverUrl,
    intro: searchBook.intro,
    type: searchBook.type,
    group: 0,
    latestChapterTitle: searchBook.latestChapterTitle,
    latestChapterTime: now,
    lastCheckTime: 0,
    lastCheckCount: 0,
    totalChapterNum: 0,
    durChapterIndex: 0,
    durVolumeIndex: 0,
    chapterInVolumeIndex: 0,
    durChapterPos: 0,
    durChapterTime: 0,
    wordCount: searchBook.wordCount,
    canUpdate: true,
    order: 0,
    downloadUrls: searchBook.downloadUrls?.slice(),
    originOrder: searchBook.originOrder,
    variable: searchBook.variable,
    syncTime: 0
  };
}

/** 与 Sigma BookChapter 对齐；index 由目录服务在解析、去重后统一生成。 */
export interface BookChapter {
  url: string;
  title: string;
  isVolume: boolean;
  baseUrl: string;
  bookUrl: string;
  index: number;
  isVip: boolean;
  isPay: boolean;
  resourceUrl?: string;
  tag?: string;
  wordCount?: string;
  start?: number;
  end?: number;
  startFragmentId?: string;
  endFragmentId?: string;
  variable?: string;
  imgUrl?: string;
}
