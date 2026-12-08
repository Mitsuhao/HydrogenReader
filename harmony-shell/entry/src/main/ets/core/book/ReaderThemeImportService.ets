import { common } from '@kit.AbilityKit';
import { util } from '@kit.ArkTS';
import { fileIo, picker } from '@kit.CoreFileKit';
import { ReaderAssetStore } from './ReaderAssetStore';
import { ImportedReaderColors, ImportedReaderTheme, ReaderConfig, READER_TIP_VALUES, copyReaderConfig, normalizeReaderConfig } from './ReaderConfigStore';
import { MAX_ARCHIVE_BYTES, ReaderThemeArchive } from './ReaderThemeArchive';

interface AndroidReaderTheme {
  name?: string;
  bgStr?: string;
  bgStrNight?: string;
  bgType?: number;
  bgTypeNight?: number;
  bgAlpha?: number;
  textColor?: string;
  textColorNight?: string;
  textAccentColor?: string;
  textAccentColorNight?: string;
  textFont?: string;
  textBold?: number;
  textSize?: number;
  letterSpacing?: number;
  lineSpacingExtra?: number;
  paragraphSpacing?: number;
  paddingTop?: number;
  paddingBottom?: number;
  paddingLeft?: number;
  paddingRight?: number;
  showHeaderLine?: boolean;
  showFooterLine?: boolean;
  tipHeaderLeft?: number;
  tipHeaderMiddle?: number;
  tipHeaderRight?: number;
  tipFooterLeft?: number;
  tipFooterMiddle?: number;
  tipFooterRight?: number;
}

export interface ReaderThemeImport {
  config: ReaderConfig;
  fontAsset: string;
  fontAlias: string;
  dayUri: string;
  nightUri: string;
}

const MAX_CONFIG_BYTES: number = 256 * 1024;

function androidColor(value: string | undefined, fallback: string): string {
  if (typeof value !== 'string') return fallback;
  if (/^#[0-9a-f]{6}$/i.test(value)) return `#FF${value.slice(1)}`;
  return /^#[0-9a-f]{8}$/i.test(value) ? value : fallback;
}

function themeTip(value: number | undefined, fallback: number): number {
  if (value === undefined) return fallback;
  return value !== 12 && READER_TIP_VALUES.includes(value) ? value : 0;
}

export function applyAndroidReaderTheme(json: string, current: ReaderConfig): ReaderConfig {
  const raw: AndroidReaderTheme = JSON.parse(json) as AndroidReaderTheme;
  if (!raw || typeof raw !== 'object' || Array.isArray(raw) ||
    (typeof raw.bgStr !== 'string' && typeof raw.textSize !== 'number')) {
    throw new Error('需要安卓版导出的单个阅读主题');
  }
  const next: ReaderConfig = copyReaderConfig(current);
  const imported: ImportedReaderTheme = {
    name: typeof raw.name === 'string' ? raw.name.trim().slice(0, 64) || '导入主题' : '导入主题',
    opacity: typeof raw.bgAlpha === 'number' ? raw.bgAlpha / 100 : 1,
    day: { background: androidColor(raw.bgType ? undefined : raw.bgStr, '#FFEEEEEE'),
      text: androidColor(raw.textColor, '#FF3E3D3B'), accent: androidColor(raw.textAccentColor, '#FFB53532'), image: '' },
    night: { background: androidColor(raw.bgTypeNight ? undefined : raw.bgStrNight, '#FF000000'),
      text: androidColor(raw.textColorNight, '#FFADADAD'), accent: androidColor(raw.textAccentColorNight, '#FFFE4D55'), image: '' }
  };
  next.importedTheme = imported;
  next.lightThemeIndex = 4;
  next.darkThemeIndex = 5;
  next.lightColors = null;
  next.darkColors = null;
  next.themeIndex = current.themeIndex === 3 || current.themeIndex === 5 ? 5 : 4;
  next.fontSize = raw.textSize ?? next.fontSize;
  next.textBold = raw.textBold ?? next.textBold;
  if (typeof raw.letterSpacing === 'number') next.letterSpacing = raw.letterSpacing * next.fontSize;
  if (typeof raw.lineSpacingExtra === 'number') next.lineSpacing = 1 + raw.lineSpacingExtra / 10;
  next.paragraphSpacing = raw.paragraphSpacing ?? next.paragraphSpacing;
  next.contentPaddingTop = raw.paddingTop ?? next.contentPaddingTop;
  next.contentPaddingBottom = raw.paddingBottom ?? next.contentPaddingBottom;
  next.contentPaddingLeft = raw.paddingLeft ?? next.contentPaddingLeft;
  next.contentPaddingRight = raw.paddingRight ?? next.contentPaddingRight;
  if (typeof raw.showHeaderLine === 'boolean') next.showHeaderLine = raw.showHeaderLine;
  if (typeof raw.showFooterLine === 'boolean') next.showFooterLine = raw.showFooterLine;
  next.headerTips = [themeTip(raw.tipHeaderLeft, next.headerTips[0]), themeTip(raw.tipHeaderMiddle, next.headerTips[1]),
    themeTip(raw.tipHeaderRight, next.headerTips[2])];
  next.footerTips = [themeTip(raw.tipFooterLeft, next.footerTips[0]), themeTip(raw.tipFooterMiddle, next.footerTips[1]),
    themeTip(raw.tipFooterRight, next.footerTips[2])];
  return normalizeReaderConfig(next);
}

export class ReaderThemeImportService {
  private readonly context: common.UIAbilityContext;
  private readonly assets: ReaderAssetStore;

  constructor(context: common.UIAbilityContext, assets: ReaderAssetStore) {
    this.context = context;
    this.assets = assets;
  }

  async selectTheme(current: ReaderConfig): Promise<ReaderThemeImport | null> {
    const options = new picker.DocumentSelectOptions();
    options.maxSelectNumber = 1;
    options.selectMode = picker.DocumentSelectMode.FILE;
    options.fileSuffixFilters = ['.zip', '.json'];
    const uris: string[] = await new picker.DocumentViewPicker(this.context).select(options);
    if (uris.length === 0) return null;
    const file: fileIo.File = await fileIo.open(uris[0], fileIo.OpenMode.READ_ONLY);
    let bytes: ArrayBuffer;
    try {
      const size: number = (await fileIo.stat(file.fd)).size;
      if (size < 2 || size > MAX_ARCHIVE_BYTES) throw new Error('阅读主题为空或超过 64 MB');
      bytes = new ArrayBuffer(size);
      if (await fileIo.read(file.fd, bytes) !== size) throw new Error('阅读主题读取不完整');
    } finally {
      fileIo.closeSync(file);
    }
    return this.importTheme(bytes, current);
  }

  async importTheme(bytes: ArrayBuffer, current: ReaderConfig): Promise<ReaderThemeImport> {
    const archive: ReaderThemeArchive | null = bytes.byteLength >= 4 && new DataView(bytes).getUint32(0, true) === 0x04034B50 ?
      new ReaderThemeArchive(bytes, this.context.cacheDir) : null;
    const rawBytes: ArrayBuffer | null = archive === null ? bytes : await archive.read('readConfig.json', MAX_CONFIG_BYTES);
    if (rawBytes === null || rawBytes.byteLength > MAX_CONFIG_BYTES) throw new Error('无法读取阅读主题 readConfig.json');
    const json: string = util.TextDecoder.create('utf-8', { fatal: true }).decodeToString(new Uint8Array(rawBytes));
    const next: ReaderConfig = applyAndroidReaderTheme(json, current);
    const imported = next.importedTheme as ImportedReaderTheme;
    const result: ReaderThemeImport = { config: next, fontAsset: '', fontAlias: '', dayUri: '', nightUri: '' };
    if (archive === null) return result;
    const raw: AndroidReaderTheme = JSON.parse(json) as AndroidReaderTheme;
    try {
      result.fontAsset = await this.importAsset(archive, raw.textFont, true);
      if (result.fontAsset.length > 0) {
        result.fontAlias = await this.assets.loadFont(result.fontAsset);
        next.fontAsset = result.fontAsset;
      }
      if (raw.bgType === 1 || raw.bgType === 2) {
        imported.day.image = await this.importAsset(archive, raw.bgStr, false);
        if (imported.day.image.length > 0) result.dayUri = await this.assets.loadBackground(imported.day.image);
      }
      if (raw.bgTypeNight === 1 || raw.bgTypeNight === 2) {
        if (raw.bgStrNight === raw.bgStr && imported.day.image.length > 0) {
          imported.night.image = imported.day.image;
          result.nightUri = result.dayUri;
        } else {
          imported.night.image = await this.importAsset(archive, raw.bgStrNight, false);
          if (imported.night.image.length > 0) result.nightUri = await this.assets.loadBackground(imported.night.image);
        }
      }
      return result;
    } catch (error) {
      await this.removeImportedAssets(result);
      throw new Error(error instanceof Error ? error.message : String(error));
    }
  }

  async removeImportedAssets(result: ReaderThemeImport): Promise<void> {
    await this.assets.removeAsset(result.fontAsset, true);
    await this.removeThemeBackgrounds(result.config.importedTheme);
  }

  async removeThemeBackgrounds(theme: ImportedReaderTheme | null): Promise<void> {
    if (theme === null) return;
    await this.assets.removeAsset(theme.day.image, false);
    if (theme.day.image !== theme.night.image) await this.assets.removeAsset(theme.night.image, false);
  }

  private async importAsset(archive: ReaderThemeArchive, path: string | undefined, font: boolean): Promise<string> {
    if (typeof path !== 'string') return '';
    const name: string = path.split(/[\\/]/).pop() ?? '';
    const supported: RegExp = font ? /\.(ttf|otf)$/i : /\.(png|jpe?g|webp)$/i;
    if (!supported.test(name)) return '';
    const data: ArrayBuffer | null = await archive.read(name, (font ? 24 : 12) * 1024 * 1024);
    return data === null ? '' : this.assets.saveThemeAsset(name, data, font);
  }
}
