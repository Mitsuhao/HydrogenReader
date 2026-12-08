import { common } from '@kit.AbilityKit';
import { preferences } from '@kit.ArkData';

const STORE_NAME: string = 'legado_reader_config';
const CONFIG_KEY: string = 'reader_config';

export interface ThemeColors {
  background: string;
  panel: string;
  text: string;
  secondary: string;
  accent: string;
  title?: string;
  icon?: string;
}

export const READER_TAP_PREVIOUS: number = 0;
export const READER_TAP_MENU: number = 1;
export const READER_TAP_NEXT: number = 2;
export const READER_TAP_NONE: number = 3;
export const READER_TAP_ACTION_LABELS: string[] = ['上一页', '打开菜单', '下一页', '无操作'];

export function defaultReaderTapZones(): number[] {
  return [0, 1, 2, 0, 1, 2, 0, 1, 2];
}

function normalizeReaderTapZones(actions?: number[]): number[] | undefined {
  if (!Array.isArray(actions) || actions.length !== 9 ||
    !actions.every((action: number): boolean => Number.isInteger(action) && action >= 0 && action <= READER_TAP_NONE) ||
    !actions.includes(READER_TAP_MENU)) return undefined;
  return actions.slice();
}

export function readerGridTapAction(actions: number[], x: number, y: number): number {
  if (actions.length !== 9 || !(x >= 0 && x <= 1 && y >= 0 && y <= 1)) return READER_TAP_NONE;
  const column = Math.min(2, Math.floor(x * 3));
  const row = Math.min(2, Math.floor(y * 3));
  return actions[row * 3 + column];
}

export const READER_NIGHT_THEME_ID: number = 6;

export function normalizeThemeColor(value: string): string {
  const hex = typeof value === 'string' ? value.trim().replace(/^#/, '') : '';
  if (!/^[0-9a-f]{6}$/i.test(hex)) throw new Error('请输入六位 RGB 色值，例如 #35644E');
  return `#FF${hex.toUpperCase()}`;
}

export function normalizeThemeColors(colors: ThemeColors | undefined | null): ThemeColors | null {
  if (colors === undefined || colors === null) return null;
  const opaque = (value: string): string => normalizeThemeColor(
    typeof value === 'string' && /^#ff[0-9a-f]{6}$/i.test(value) ? value.slice(3) : value);
  const result: ThemeColors = { background: opaque(colors.background), panel: opaque(colors.panel), text: opaque(colors.text),
    secondary: opaque(colors.secondary), accent: opaque(colors.accent) };
  if (colors.title !== undefined) result.title = opaque(colors.title);
  if (colors.icon !== undefined) result.icon = opaque(colors.icon);
  return result;
}

export interface ImportedReaderColors {
  background: string;
  text: string;
  accent: string;
  image: string;
}

export interface ImportedReaderTheme {
  name: string;
  day: ImportedReaderColors;
  night: ImportedReaderColors;
  opacity: number;
}

/** 全局阅读排版；pageMode 为 0 滚动、1 分页，只保存轻量设置。 */
export interface ReaderConfig {
  fontSize: number;
  lineSpacing: number;
  paragraphSpacing: number;
  themeIndex: number;
  followSystemTheme: boolean;
  lightThemeIndex?: number;
  darkThemeIndex?: number;
  lightColors?: ThemeColors | null;
  darkColors?: ThemeColors | null;
  importedTheme: ImportedReaderTheme | null;
  pageMode: number;
  pageTurnAnimation?: string;
  // 分页触控区使用宽度权重；中间区为 1 减去左右权重，默认 40% / 20% / 40%。
  tapZoneLeft: number;
  tapZoneRight: number;
  tapZoneActions?: number[];
  // 兼容旧备份与安卓主题；新的纵向间距由页眉页脚设置覆盖。
  contentPaddingTop: number;
  contentPaddingBottom: number;
  contentPaddingLeft: number;
  contentPaddingRight: number;
  fontFamily: string;
  fontAsset: string;
  backgroundAsset: string;
  textBold: number;
  letterSpacing: number;
  showChapterTitle?: boolean;
  chapterTitleSize?: number;
  chapterTitleFont?: string;
  chapterTitleColor?: string;
  chapterTitleGapLines?: number;
  headerFontSize?: number;
  headerSubtitleSize?: number;
  footerFontSize?: number;
  headerOffset?: number;
  footerOffset?: number;
  headerBodyGap?: number;
  footerBodyGap?: number;
  headerAlignment?: number;
  headerFontFamily?: string;
  footerFontFamily?: string;
  headerTips: number[];
  footerTips: number[];
  selectText?: boolean;
  showSourceReviews?: boolean;
  showParagraphReviews?: boolean;
  showChapterReviews?: boolean;
  reviewBubbleStyle?: number;
  reviewBubbleSize?: number;
  screenOrientation?: number;
  keepScreenAwake?: boolean;
  screenTimeoutMinutes?: number;
  followSystemBrightness?: boolean;
  screenBrightness?: number;
  hideStatusBar?: boolean;
  hideNavigationBar?: boolean;
  prefetchChapters?: boolean;
  /** 区分用户手动关闭与旧版默认关闭。 */
  prefetchChaptersConfigured?: boolean;
  prefetchChapterCount?: number;
  justifyText?: boolean;
  showHeaderLine: boolean;
  showFooterLine: boolean;
  reduceMotion: boolean;
  edgeGlow: boolean;
}

// Values are the Android ReadTipConfig identifiers. Old HarmonyOS tip 12 is migrated to 4.
export const READER_TIP_VALUES: number[] = [0, 7, 1, 4, 5, 6];
export const READER_TIP_LABELS: string[] = [
  '无', '书名', '章名', '本章页码', '全书章节进度', '页码与全书进度'
];
export const READER_SCREEN_TIMEOUTS: number[] = [0, 5, 10, 30, -1];
export const READER_SCREEN_TIMEOUT_LABELS: string[] = ['跟随系统', '5分钟', '10分钟', '30分钟', '常亮'];
export const DEFAULT_READER_BRIGHTNESS: number = 50;

export function readerScreenTimeout(config: ReaderConfig): number {
  return config.screenTimeoutMinutes ?? (config.keepScreenAwake === true ? -1 : 0);
}

export const READER_PAGE_TURN_MODES: string[] = ['none', 'slide', 'fade', 'flip'];
export const READER_PAGE_TURN_LABELS: string[] = ['无动画', '横向滑动', '淡入', '仿书翻页'];
export const READER_FONT_FAMILIES: string[] = ['sans-serif', 'serif', 'monospace'];

export function isReaderAssetName(name: string, font: boolean): boolean {
  return typeof name === 'string' && (font ? /^font_\d+_\d+\.(ttf|otf)$/ :
    /^background_\d+_\d+\.(jpg|jpeg|png|webp)$/).test(name);
}

function readerAssetOrDefault(name: string | undefined, font: boolean): string {
  if (name === undefined || name === '') return '';
  if (!isReaderAssetName(name, font)) throw new Error('阅读资源字段无效');
  return name;
}

function normalizeImportedColors(colors: ImportedReaderColors): ImportedReaderColors {
  const validColor = (value: string): boolean => typeof value === 'string' && /^#[0-9a-f]{8}$/i.test(value);
  if (!colors || !validColor(colors.background) || !validColor(colors.text) || !validColor(colors.accent)) {
    throw new Error('导入主题颜色无效');
  }
  return { background: colors.background, text: colors.text, accent: colors.accent,
    image: readerAssetOrDefault(colors.image, false) };
}

function normalizeImportedTheme(theme: ImportedReaderTheme | null | undefined): ImportedReaderTheme | null {
  if (theme === undefined || theme === null) return null;
  if (typeof theme.name !== 'string' || theme.name.length > 64 ||
    typeof theme.opacity !== 'number' || !Number.isFinite(theme.opacity)) {
    throw new Error('导入主题设置无效');
  }
  return { name: theme.name, day: normalizeImportedColors(theme.day), night: normalizeImportedColors(theme.night),
    opacity: clamp(theme.opacity, 0, 1) };
}

function normalizeReaderTips(value: number[] | undefined, fallback: number[]): number[] {
  if (value === undefined) {
    return fallback;
  }
  if (!Array.isArray(value) || value.length !== 3 || value.some((tip: number) => tip !== 12 && !READER_TIP_VALUES.includes(tip))) {
    throw new Error('页眉页脚字段无效');
  }
  return value.map((tip: number): number => tip === 12 ? 4 : tip);
}

export const HARMONY_BUTTON_BLUE: string = '#FF0A59F7';
export const READER_TAP_SIDE_DEFAULT: number = 0.4;
export const READER_PREFETCH_COUNTS: number[] = [1, 2, 3, 4, 5, 6, 7, 8, 9, 10];
const DEFAULT_READER_PREFETCH_COUNT: number = 2;
const DEFAULT_READER_PAGE_MODE: number = 1;
const DEFAULT_READER_FOOTER_OFFSET: number = 18;
export const READER_MIN_LINE_SPACING: number = 1;
export const READER_MAX_LINE_SPACING: number = 10;
export const DEFAULT_READER_HEADER_TITLE_SIZE: number = 15;
export const DEFAULT_READER_HEADER_SUBTITLE_SIZE: number = 9;

export function readerPrefetchCount(count?: number): number {
  if (count === undefined || !Number.isFinite(count)) return DEFAULT_READER_PREFETCH_COUNT;
  return Math.max(1, Math.min(READER_PREFETCH_COUNTS.length, Math.round(count)));
}

export function defaultReaderConfig(): ReaderConfig {
  return {
    fontSize: 22,
    lineSpacing: READER_MIN_LINE_SPACING,
    paragraphSpacing: 2,
    themeIndex: 2,
    followSystemTheme: false,
    lightThemeIndex: undefined,
    darkThemeIndex: undefined,
    lightColors: undefined,
    darkColors: undefined,
    importedTheme: null,
    pageMode: DEFAULT_READER_PAGE_MODE,
    pageTurnAnimation: READER_PAGE_TURN_MODES[0],
    tapZoneLeft: READER_TAP_SIDE_DEFAULT,
    tapZoneRight: READER_TAP_SIDE_DEFAULT,
    tapZoneActions: undefined,
    contentPaddingTop: 54,
    contentPaddingBottom: 20,
    contentPaddingLeft: 18,
    contentPaddingRight: 18,
    fontFamily: READER_FONT_FAMILIES[0],
    fontAsset: '',
    backgroundAsset: '',
    textBold: 0,
    letterSpacing: 0,
    showChapterTitle: false,
    chapterTitleSize: undefined,
    chapterTitleFont: undefined,
    chapterTitleColor: undefined,
    chapterTitleGapLines: 5,
    headerFontSize: undefined,
    headerSubtitleSize: undefined,
    footerFontSize: undefined,
    headerOffset: undefined,
    footerOffset: DEFAULT_READER_FOOTER_OFFSET,
    headerBodyGap: undefined,
    footerBodyGap: undefined,
    headerAlignment: undefined,
    headerFontFamily: undefined,
    footerFontFamily: undefined,
    headerTips: [0, 0, 0],
    footerTips: [0, 4, 0],
    selectText: undefined,
    showParagraphReviews: true,
    showChapterReviews: true,
    reviewBubbleStyle: 0,
    reviewBubbleSize: 1,
    screenOrientation: undefined,
    screenTimeoutMinutes: 0,
    followSystemBrightness: true,
    screenBrightness: DEFAULT_READER_BRIGHTNESS,
    hideStatusBar: undefined,
    hideNavigationBar: undefined,
    prefetchChapters: true,
    prefetchChaptersConfigured: undefined,
    prefetchChapterCount: DEFAULT_READER_PREFETCH_COUNT,
    justifyText: true,
    showHeaderLine: false,
    showFooterLine: false,
    reduceMotion: false,
    edgeGlow: true
  };
}

/** 页眉页脚到正文的间距。保留旧备份中自定义的纵向边距。 */
export function readerBandBodyGap(config: ReaderConfig, header: boolean): number {
  const configured = header ? config.headerBodyGap : config.footerBodyGap;
  const previous = header ? config.contentPaddingTop : config.contentPaddingBottom;
  return configured ?? (previous === (header ? 54 : 20) ? (header ? 0 : 8) : previous);
}

/** 以正文的一倍字高为基准，按设置中的行距倍数计算行高。 */
export function readerBodyLineHeight(config: ReaderConfig): number {
  return Math.round(config.fontSize * Math.max(READER_MIN_LINE_SPACING, config.lineSpacing) * 10) / 10;
}

/** 默认章首标题随正文字号变化。正文 18 vp 时，标题为 27 vp。 */
export function readerChapterTitleSize(config: ReaderConfig): number {
  return config.chapterTitleSize ?? (config.fontSize + 9);
}

export function readerFooterOffset(config: ReaderConfig): number {
  return config.footerOffset ?? DEFAULT_READER_FOOTER_OFFSET;
}

export function copyReaderConfig(config: ReaderConfig): ReaderConfig {
  return {
    fontSize: config.fontSize,
    lineSpacing: config.lineSpacing,
    paragraphSpacing: config.paragraphSpacing,
    themeIndex: config.themeIndex,
    followSystemTheme: config.followSystemTheme,
    lightThemeIndex: config.lightThemeIndex,
    darkThemeIndex: config.darkThemeIndex,
    lightColors: config.lightColors === undefined ? undefined : normalizeThemeColors(config.lightColors),
    darkColors: config.darkColors === undefined ? undefined : normalizeThemeColors(config.darkColors),
    importedTheme: normalizeImportedTheme(config.importedTheme),
    pageMode: config.pageMode,
    pageTurnAnimation: config.pageTurnAnimation,
    tapZoneLeft: config.tapZoneLeft,
    tapZoneRight: config.tapZoneRight,
    tapZoneActions: config.tapZoneActions?.slice(),
    contentPaddingTop: config.contentPaddingTop,
    contentPaddingBottom: config.contentPaddingBottom,
    contentPaddingLeft: config.contentPaddingLeft,
    contentPaddingRight: config.contentPaddingRight,
    fontFamily: config.fontFamily,
    fontAsset: config.fontAsset,
    backgroundAsset: config.backgroundAsset,
    textBold: config.textBold,
    letterSpacing: config.letterSpacing,
    showChapterTitle: config.showChapterTitle,
    chapterTitleSize: config.chapterTitleSize,
    chapterTitleFont: config.chapterTitleFont,
    chapterTitleColor: config.chapterTitleColor,
    chapterTitleGapLines: config.chapterTitleGapLines,
    headerFontSize: config.headerFontSize,
    headerSubtitleSize: config.headerSubtitleSize,
    footerFontSize: config.footerFontSize,
    headerOffset: config.headerOffset,
    footerOffset: config.footerOffset,
    headerBodyGap: config.headerBodyGap,
    footerBodyGap: config.footerBodyGap,
    headerAlignment: config.headerAlignment,
    headerFontFamily: config.headerFontFamily,
    footerFontFamily: config.footerFontFamily,
    headerTips: config.headerTips.slice(),
    footerTips: config.footerTips.slice(),
    selectText: config.selectText,
    showParagraphReviews: config.showParagraphReviews ?? config.showSourceReviews ?? true,
    showChapterReviews: config.showChapterReviews ?? config.showSourceReviews ?? true,
    reviewBubbleStyle: config.reviewBubbleStyle ?? 0,
    reviewBubbleSize: config.reviewBubbleSize ?? 1,
    screenOrientation: config.screenOrientation,
    screenTimeoutMinutes: readerScreenTimeout(config),
    followSystemBrightness: config.followSystemBrightness !== false,
    screenBrightness: config.screenBrightness ?? DEFAULT_READER_BRIGHTNESS,
    hideStatusBar: config.hideStatusBar,
    hideNavigationBar: config.hideNavigationBar,
    prefetchChapters: config.prefetchChaptersConfigured !== true || config.prefetchChapters !== false,
    prefetchChaptersConfigured: config.prefetchChaptersConfigured,
    prefetchChapterCount: readerPrefetchCount(config.prefetchChapterCount),
    justifyText: config.justifyText,
    showHeaderLine: config.showHeaderLine,
    showFooterLine: config.showFooterLine,
    reduceMotion: config.reduceMotion,
    edgeGlow: config.edgeGlow
  };
}

function invalidOptionalNumber(value: number | undefined): boolean {
  return value !== undefined && (typeof value !== 'number' || !Number.isFinite(value));
}

/** 将合法数值约束到本阶段支持的档位，损坏字段明确报错而非静默覆盖。 */
export function normalizeReaderConfig(config: ReaderConfig): ReaderConfig {
  if (config === null || typeof config.fontSize !== 'number' || !Number.isFinite(config.fontSize) ||
    typeof config.lineSpacing !== 'number' || !Number.isFinite(config.lineSpacing) ||
    typeof config.paragraphSpacing !== 'number' || !Number.isFinite(config.paragraphSpacing) ||
    typeof config.themeIndex !== 'number' || !Number.isFinite(config.themeIndex) ||
    (config.followSystemTheme !== undefined && typeof config.followSystemTheme !== 'boolean') ||
    (config.lightThemeIndex !== undefined && ![0, 1, 2, 4].includes(config.lightThemeIndex)) ||
    (config.darkThemeIndex !== undefined && ![3, 5, READER_NIGHT_THEME_ID].includes(config.darkThemeIndex)) ||
    invalidOptionalNumber(config.pageMode) || invalidOptionalNumber(config.tapZoneLeft) ||
    invalidOptionalNumber(config.tapZoneRight) || invalidOptionalNumber(config.contentPaddingTop) ||
    invalidOptionalNumber(config.contentPaddingBottom) || invalidOptionalNumber(config.contentPaddingLeft) ||
    invalidOptionalNumber(config.contentPaddingRight) || invalidOptionalNumber(config.textBold) ||
    invalidOptionalNumber(config.letterSpacing) ||
    (config.showChapterTitle !== undefined && typeof config.showChapterTitle !== 'boolean') ||
    invalidOptionalNumber(config.chapterTitleSize) || invalidOptionalNumber(config.chapterTitleGapLines) ||
    (config.chapterTitleFont !== undefined && !READER_FONT_FAMILIES.includes(config.chapterTitleFont)) ||
    invalidOptionalNumber(config.headerFontSize) ||
    invalidOptionalNumber(config.headerSubtitleSize) ||
    invalidOptionalNumber(config.footerFontSize) ||
    invalidOptionalNumber(config.headerOffset) ||
    invalidOptionalNumber(config.footerOffset) || invalidOptionalNumber(config.headerBodyGap) ||
    invalidOptionalNumber(config.footerBodyGap) ||
    invalidOptionalNumber(config.headerAlignment) ||
    (config.headerFontFamily !== undefined && !READER_FONT_FAMILIES.includes(config.headerFontFamily)) ||
    (config.footerFontFamily !== undefined && !READER_FONT_FAMILIES.includes(config.footerFontFamily)) ||
    (config.fontFamily !== undefined && !READER_FONT_FAMILIES.includes(config.fontFamily)) ||
    (config.screenOrientation !== undefined && ![0, 1, 2].includes(config.screenOrientation)) ||
    (config.keepScreenAwake !== undefined && typeof config.keepScreenAwake !== 'boolean') ||
    (config.screenTimeoutMinutes !== undefined && !READER_SCREEN_TIMEOUTS.includes(config.screenTimeoutMinutes)) ||
    (config.followSystemBrightness !== undefined && typeof config.followSystemBrightness !== 'boolean') ||
    invalidOptionalNumber(config.screenBrightness) ||
    (config.hideStatusBar !== undefined && typeof config.hideStatusBar !== 'boolean') ||
    (config.hideNavigationBar !== undefined && typeof config.hideNavigationBar !== 'boolean') ||
    invalidOptionalNumber(config.prefetchChapterCount) ||
    (config.prefetchChapters !== undefined && typeof config.prefetchChapters !== 'boolean') ||
    (config.prefetchChaptersConfigured !== undefined && typeof config.prefetchChaptersConfigured !== 'boolean') ||
    (config.justifyText !== undefined && typeof config.justifyText !== 'boolean') ||
    (config.selectText !== undefined && typeof config.selectText !== 'boolean') ||
    (config.showSourceReviews !== undefined && typeof config.showSourceReviews !== 'boolean') ||
    (config.showParagraphReviews !== undefined && typeof config.showParagraphReviews !== 'boolean') ||
    (config.showChapterReviews !== undefined && typeof config.showChapterReviews !== 'boolean') ||
    (config.reviewBubbleStyle !== undefined && ![0, 1, 2].includes(config.reviewBubbleStyle)) ||
    (config.reviewBubbleSize !== undefined && ![0, 1, 2].includes(config.reviewBubbleSize)) ||
    (config.showHeaderLine !== undefined && typeof config.showHeaderLine !== 'boolean') ||
    (config.showFooterLine !== undefined && typeof config.showFooterLine !== 'boolean') ||
    (config.reduceMotion !== undefined && typeof config.reduceMotion !== 'boolean') ||
    (config.edgeGlow !== undefined && typeof config.edgeGlow !== 'boolean')) {
    throw new Error('阅读设置字段缺失或不是有效数值');
  }
  const importedTheme = normalizeImportedTheme(config.importedTheme);
  const legacyTitle = config.showChapterTitle === undefined;
  const titleColor = config.chapterTitleColor;
  return {
    fontSize: clamp(Math.round(config.fontSize), 14, 36),
    lineSpacing: clamp(Math.round(config.lineSpacing * 10) / 10, READER_MIN_LINE_SPACING, READER_MAX_LINE_SPACING),
    paragraphSpacing: clamp(Math.round(config.paragraphSpacing * 10) / 10, 0, 32),
    themeIndex: clamp(Math.round(config.themeIndex), 0, importedTheme === null ? 3 : 5),
    followSystemTheme: config.followSystemTheme === true,
    lightThemeIndex: config.lightThemeIndex,
    darkThemeIndex: config.darkThemeIndex,
    lightColors: config.lightColors === undefined ? undefined : normalizeThemeColors(config.lightColors),
    darkColors: config.darkColors === undefined ? undefined : normalizeThemeColors(config.darkColors),
    importedTheme: importedTheme,
    // 缺少阅读模式的旧配置采用当前默认值，已保存的选择照常读取。
    pageMode: config.pageMode === undefined ? DEFAULT_READER_PAGE_MODE : clamp(Math.round(config.pageMode), 0, 1),
    pageTurnAnimation: READER_PAGE_TURN_MODES.includes(config.pageTurnAnimation ?? '') ?
      config.pageTurnAnimation : READER_PAGE_TURN_MODES[0],
    tapZoneLeft: config.tapZoneLeft === undefined ? READER_TAP_SIDE_DEFAULT :
      clamp(Math.round(config.tapZoneLeft * 1000) / 1000, 0.1, 0.45),
    tapZoneRight: config.tapZoneRight === undefined ? READER_TAP_SIDE_DEFAULT :
      clamp(Math.round(config.tapZoneRight * 1000) / 1000, 0.1, 0.45),
    tapZoneActions: normalizeReaderTapZones(config.tapZoneActions),
    contentPaddingTop: config.contentPaddingTop === undefined ? 54 :
      clamp(Math.round(config.contentPaddingTop * 10) / 10, 0, 120),
    contentPaddingBottom: config.contentPaddingBottom === undefined ? 20 :
      clamp(Math.round(config.contentPaddingBottom * 10) / 10, 0, 120),
    contentPaddingLeft: config.contentPaddingLeft === undefined ? 18 :
      clamp(Math.round(config.contentPaddingLeft * 10) / 10, 0, 60),
    contentPaddingRight: config.contentPaddingRight === undefined ? 18 :
      clamp(Math.round(config.contentPaddingRight * 10) / 10, 0, 60),
    fontFamily: config.fontFamily === undefined ? READER_FONT_FAMILIES[0] : config.fontFamily,
    fontAsset: readerAssetOrDefault(config.fontAsset, true),
    backgroundAsset: readerAssetOrDefault(config.backgroundAsset, false),
    textBold: config.textBold === undefined ? 0 : clamp(Math.round(config.textBold), 0, 2),
    letterSpacing: config.letterSpacing === undefined ? 0 : clamp(Math.round(config.letterSpacing * 10) / 10, 0, 4),
    showChapterTitle: config.showChapterTitle === true,
    chapterTitleSize: config.chapterTitleSize === undefined || (legacyTitle && config.chapterTitleSize === 24) ?
      undefined : clamp(Math.round(config.chapterTitleSize), 10, 48),
    chapterTitleFont: legacyTitle && config.chapterTitleFont === READER_FONT_FAMILIES[0] ?
      undefined : config.chapterTitleFont,
    chapterTitleColor: titleColor === undefined ? undefined :
      normalizeThemeColor(typeof titleColor === 'string' && /^#ff[0-9a-f]{6}$/i.test(titleColor) ?
        titleColor.slice(3) : titleColor),
    chapterTitleGapLines: clamp(Math.round((config.chapterTitleGapLines ?? 5) * 10) / 10, 0, 20),
    headerFontSize: config.headerFontSize === undefined ? undefined : clamp(Math.round(config.headerFontSize), 10, 40),
    headerSubtitleSize: config.headerSubtitleSize === undefined ? undefined : clamp(Math.round(config.headerSubtitleSize), 8, 28),
    footerFontSize: config.footerFontSize === undefined ? undefined : clamp(Math.round(config.footerFontSize), 8, 28),
    headerOffset: config.headerOffset === undefined ? undefined : clamp(Math.round(config.headerOffset * 10) / 10, 0, 60),
    footerOffset: config.footerOffset === undefined ? DEFAULT_READER_FOOTER_OFFSET :
      clamp(Math.round(config.footerOffset * 10) / 10, 0, 60),
    headerBodyGap: config.headerBodyGap === undefined ? undefined : clamp(Math.round(config.headerBodyGap * 10) / 10, 0, 120),
    footerBodyGap: config.footerBodyGap === undefined ? undefined : clamp(Math.round(config.footerBodyGap * 10) / 10, 0, 120),
    headerAlignment: config.headerAlignment === undefined ? undefined : clamp(Math.round(config.headerAlignment), 0, 2),
    headerFontFamily: config.headerFontFamily,
    footerFontFamily: config.footerFontFamily,
    headerTips: normalizeReaderTips(config.headerTips, [0, 0, 0]),
    footerTips: normalizeReaderTips(config.footerTips, [0, 4, 0]),
    selectText: config.selectText,
    showParagraphReviews: config.showParagraphReviews ?? config.showSourceReviews ?? true,
    showChapterReviews: config.showChapterReviews ?? config.showSourceReviews ?? true,
    reviewBubbleStyle: config.reviewBubbleStyle ?? 0,
    reviewBubbleSize: config.reviewBubbleSize ?? 1,
    screenOrientation: config.screenOrientation,
    screenTimeoutMinutes: readerScreenTimeout(config),
    followSystemBrightness: config.followSystemBrightness !== false,
    screenBrightness: clamp(Math.round(config.screenBrightness ?? DEFAULT_READER_BRIGHTNESS), 1, 100),
    hideStatusBar: config.hideStatusBar,
    hideNavigationBar: config.hideNavigationBar,
    prefetchChapters: config.prefetchChaptersConfigured !== true || config.prefetchChapters !== false,
    prefetchChaptersConfigured: config.prefetchChaptersConfigured,
    prefetchChapterCount: readerPrefetchCount(config.prefetchChapterCount),
    justifyText: config.justifyText,
    showHeaderLine: config.showHeaderLine === true,
    showFooterLine: config.showFooterLine === true,
    reduceMotion: config.reduceMotion === true,
    edgeGlow: config.edgeGlow !== false
  };
}

function clamp(value: number, minimum: number, maximum: number): number {
  return Math.min(maximum, Math.max(minimum, value));
}

/** 原生 Preferences 阅读设置仓库；flush 成功后才向调用方确认保存。 */
export class ReaderConfigStore {
  private readonly context: common.UIAbilityContext;

  constructor(context: common.UIAbilityContext) {
    this.context = context;
  }

  async loadConfig(): Promise<ReaderConfig> {
    const store: preferences.Preferences = await preferences.getPreferences(this.context, STORE_NAME);
    const json: string = store.getSync(CONFIG_KEY, '') as string;
    if (json.trim().length === 0) {
      return defaultReaderConfig();
    }
    try {
      return normalizeReaderConfig(JSON.parse(json) as ReaderConfig);
    } catch (error) {
      const message: string = error instanceof Error ? error.message : String(error);
      throw new Error(`阅读设置读取失败：${message}`);
    }
  }

  async saveConfig(config: ReaderConfig): Promise<void> {
    const normalized: ReaderConfig = normalizeReaderConfig(config);
    const store: preferences.Preferences = await preferences.getPreferences(this.context, STORE_NAME);
    store.putSync(CONFIG_KEY, JSON.stringify(normalized));
    await store.flush();
  }
}
