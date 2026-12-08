import { HARMONY_BUTTON_BLUE, ImportedReaderColors, ReaderConfig, READER_NIGHT_THEME_ID, ThemeColors } from './ReaderConfigStore';
import { NIGHT_APP_COLORS } from './AppAppearance';

export interface ReaderPalette extends ThemeColors {
  id: number;
  name: string;
}

// ID 对应已经保存的 ReaderConfig.themeIndex。
export const READER_PALETTES: ReaderPalette[] = [
  { id: 0, name: '羊皮纸', background: '#FFF7E9D2', panel: '#FFFFF6E7',
    text: '#FF352F29', secondary: '#FF65584A', accent: HARMONY_BUTTON_BLUE },
  { id: 1, name: '护眼绿', background: '#FFE8F2E5', panel: '#FFF4F9F3',
    text: '#FF352F29', secondary: '#FF516452', accent: HARMONY_BUTTON_BLUE },
  { id: 2, name: '纯白', background: '#FFFFFFFF', panel: '#FFF2F4F2',
    text: '#FF352F29', secondary: '#FF615A52', accent: HARMONY_BUTTON_BLUE },
  { id: 3, name: '经典暗色', background: '#FF000000', panel: '#FF242729',
    text: '#FFC9CDD1', secondary: '#FF969DA3', accent: HARMONY_BUTTON_BLUE },
  { id: READER_NIGHT_THEME_ID, name: '蓝灰夜间', background: NIGHT_APP_COLORS.background, panel: NIGHT_APP_COLORS.panel,
    text: NIGHT_APP_COLORS.text, secondary: '#FFAEB9CB', accent: NIGHT_APP_COLORS.accent,
    title: NIGHT_APP_COLORS.title, icon: NIGHT_APP_COLORS.icon }
];

export const SYSTEM_DARK_MODE_KEY: string = 'legadoSystemDarkMode';

export function readerThemeIndex(config: ReaderConfig, dark: boolean): number {
  const imported = config.importedTheme !== null && config.importedTheme !== undefined;
  const legacy = config.themeIndex;
  if (dark) {
    const index = config.darkThemeIndex ?? (legacy === 3 ? 3 : legacy === 4 || legacy === 5 ? 5 : READER_NIGHT_THEME_ID);
    if (index === 3 || (index === 5 && imported)) return index;
    return READER_NIGHT_THEME_ID;
  }
  const index = config.lightThemeIndex ?? (legacy === 4 || legacy === 5 ? 4 : legacy === 3 ? 0 : legacy);
  return !imported && index === 4 ? 0 : index;
}

export function readerVariantPalette(config: ReaderConfig, dark: boolean): ReaderPalette {
  const index = readerThemeIndex(config, dark);
  const imported = config.importedTheme;
  const colors = imported && (index === 4 || index === 5) ? (dark ? imported.night : imported.day) : null;
  const base = readerPalette(index, colors);
  const custom: ThemeColors | null | undefined = dark ? config.darkColors : config.lightColors;
  return custom ? { id: index, name: base.name, background: custom.background, panel: custom.panel,
    text: custom.text, secondary: custom.secondary, accent: custom.accent, title: custom.title, icon: custom.icon } : base;
}

export function readerPalette(index: number, imported: ImportedReaderColors | null = null): ReaderPalette {
  if (imported !== null) {
    return { id: index, name: index === 4 ? '导入主题 · 日间' : '导入主题 · 夜间',
      background: imported.background, panel: imported.background, text: imported.text,
      secondary: imported.text, accent: imported.accent };
  }
  return READER_PALETTES.find((palette: ReaderPalette) => palette.id === index) ?? READER_PALETTES[0];
}

export interface MediaPalette {
  panel: ResourceColor;
  text: ResourceColor;
  secondary: ResourceColor;
  accent: ResourceColor;
}

export function mediaPalette(index: number, paletteOverride: ThemeColors | null = null): MediaPalette {
  if (paletteOverride !== null) return { panel: paletteOverride.panel, text: paletteOverride.text,
    secondary: paletteOverride.secondary, accent: paletteOverride.accent };
  if (index < 0) {
    return {
      panel: $r('app.color.card_background'), text: $r('app.color.status_text'),
      secondary: $r('app.color.secondary_text'), accent: HARMONY_BUTTON_BLUE
    };
  }
  return readerPalette(index);
}
