import { common, ConfigurationConstant } from '@kit.AbilityKit';
import { preferences } from '@kit.ArkData';
import { HARMONY_BUTTON_BLUE, ThemeColors, normalizeThemeColors } from './ReaderConfigStore';

const STORE = 'legado_app_appearance';
const KEY = 'appearance';
export const APP_CARD_RADIUS: number = 18;
export const APPEARANCE_LABELS: string[] = ['浅色', '暗色', '跟随系统'];
export const APP_ICON_BLUR_LABELS: string[] = ['关闭', '系统默认', '中', '强'];
export const APP_CLEAR_GLASS: number = 4;
export const APP_LIQUID_GLASS: number = 5;
export const APP_NAV_BLUR_LABELS: string[] = ['系统默认', '更通透', '较朦胧', '关闭', '超透玻璃', '液态玻璃'];
export const APP_MOTION_DAMPING_LABELS: string[] = ['关闭', '轻柔', '均衡', '沉稳'];
export const APP_MOTION_DAMPING_KEY: string = 'legadoAppMotionDamping';
export const DEFAULT_APP_MOTION_DAMPING: number = 2;
export const IMMERSIVE_LABELS: string[] = ['强', '均衡', '弱'];
export const IMMERSIVE_LEVEL_KEY: string = 'legadoImmersiveLevel';

export function normalizeImmersiveLevel(level?: number): number {
  return level === 1 || level === 2 ? level : 0;
}

export function normalizeAppIconBlur(level?: number): number {
  return level === 0 || level === 2 || level === 3 ? level : 1;
}

export function normalizeAppNavBlur(level?: number): number {
  return level !== undefined && Number.isInteger(level) && level >= 0 && level < APP_NAV_BLUR_LABELS.length ?
    level : APP_CLEAR_GLASS;
}

export function normalizeAppMotionDamping(level?: number): number {
  return level === 0 || level === 1 || level === 3 ? level : DEFAULT_APP_MOTION_DAMPING;
}

export interface AppAppearance {
  mode: number;
  light: ThemeColors | null;
  dark: ThemeColors | null;
  immersiveLevel?: number;
  iconBlur?: number;
  navBlur?: number;
  navBlurConfigured?: boolean;
  showSelectedNavLabel?: boolean;
  motionDamping?: number;
  classicDark?: boolean;
  savedThemes?: SavedTheme[];
}

export interface SavedTheme {
  name: string;
  dark: boolean;
  reader: boolean;
  colors: ThemeColors;
}

export function normalizeSavedThemes(themes?: SavedTheme[]): SavedTheme[] {
  if (!Array.isArray(themes)) return [];
  const result: SavedTheme[] = [];
  for (const theme of themes.slice(0, 40)) {
    if (!theme || typeof theme.name !== 'string' || typeof theme.dark !== 'boolean' || typeof theme.reader !== 'boolean') continue;
    const name = theme.name.trim().slice(0, 32);
    if (!name || result.some(item => item.name === name && item.dark === theme.dark && item.reader === theme.reader)) continue;
    try {
      const colors = normalizeThemeColors(theme.colors);
      if (colors !== null && theme.dark === (colorOn(colors.background) === '#FFFFFFFF')) {
        result.push({ name, dark: theme.dark, reader: theme.reader, colors });
      }
    } catch (_) { /* An invalid saved theme must not prevent loading appearance settings. */ }
  }
  return result;
}

const LIGHT: ThemeColors = { background: '#FFF1F3F5', panel: '#FFFFFFFF', text: '#FF333333',
  secondary: '#FF666666', accent: HARMONY_BUTTON_BLUE };
const DARK: ThemeColors = { background: '#FF000000', panel: '#FF1E1E1E', text: '#FFF0F0F0',
  secondary: '#FFAAAAAA', accent: HARMONY_BUTTON_BLUE };

export const NIGHT_APP_COLORS: ThemeColors = { background: '#FF222E3C', panel: '#FF293543', text: '#FFFFFFFF',
  secondary: '#FF7D8B98', accent: '#FF2C6BAF', title: '#FF57A9F2', icon: '#FFAEB9CB' };

export function defaultAppAppearance(): AppAppearance {
  return { mode: 2, light: null, dark: null, immersiveLevel: 0, iconBlur: 1, navBlur: APP_CLEAR_GLASS,
    motionDamping: DEFAULT_APP_MOTION_DAMPING, showSelectedNavLabel: true };
}

export function normalizeAppAppearance(value: AppAppearance): AppAppearance {
  if (!value || ![0, 1, 2].includes(value.mode)) throw new Error('应用外观模式无效');
  return { mode: value.mode, light: normalizeThemeColors(value.light), dark: normalizeThemeColors(value.dark),
    immersiveLevel: normalizeImmersiveLevel(value.immersiveLevel), iconBlur: normalizeAppIconBlur(value.iconBlur),
    // Older versions saved zero even when the user had never opened the material picker.
    navBlur: normalizeAppNavBlur(value.navBlur === 0 && !value.navBlurConfigured ? undefined : value.navBlur),
    navBlurConfigured: value.navBlurConfigured === true, motionDamping: normalizeAppMotionDamping(value.motionDamping),
    showSelectedNavLabel: value.showSelectedNavLabel !== false,
    classicDark: value.classicDark === true, savedThemes: normalizeSavedThemes(value.savedThemes) };
}

export function appearanceIsDark(mode: number, systemDark: boolean): boolean {
  return mode === 1 || (mode === 2 && systemDark);
}

export function appColors(config: AppAppearance, dark: boolean): ThemeColors {
  return dark ? (config.dark ?? (config.classicDark ? DARK : NIGHT_APP_COLORS)) : (config.light ?? LIGHT);
}

/** 取同一色系的半透明色（ARGB），用于列表选中底色，避免覆盖背后的玻璃材质。 */
export function colorWithAlpha(color: string, alpha: number): string {
  const hex: string = color.startsWith('#') ? color.slice(1) : color;
  const rgb: string = hex.length === 8 ? hex.slice(2) : hex;
  const value: number = Math.max(0, Math.min(255, Math.round(alpha * 255)));
  return `#${value.toString(16).padStart(2, '0').toUpperCase()}${rgb.toUpperCase()}`;
}

export function colorOn(background: string): string {
  const red = parseInt(background.slice(3, 5), 16);
  const green = parseInt(background.slice(5, 7), 16);
  const blue = parseInt(background.slice(7, 9), 16);
  const weight = (value: number): number => {
    const channel = value / 255;
    return channel <= 0.04045 ? channel / 12.92 : Math.pow((channel + 0.055) / 1.055, 2.4);
  };
  return 0.2126 * weight(red) + 0.7152 * weight(green) + 0.0722 * weight(blue) > 0.179 ?
    '#FF000000' : '#FFFFFFFF';
}

/** 蓝灰夜间的蓝色填充配白字，直接落在深色页面上的强调文字仍用亮蓝。 */
export function accentForeground(accent: string): string {
  return accent === NIGHT_APP_COLORS.accent ? (NIGHT_APP_COLORS.title ?? accent) : accent;
}

export function nativeControlTheme(colors: ThemeColors): CustomTheme {
  return { colors: { brand: colors.accent, compBackgroundEmphasize: colors.accent,
    fontOnPrimary: colorOn(colors.accent), fontEmphasize: accentForeground(colors.accent),
    compBackgroundSecondary: colors.panel, fontPrimary: colors.text, fontSecondary: colors.secondary } };
}

export function applyNativeAppearance(context: common.UIAbilityContext, mode: number): void {
  const colorMode = mode === 0 ? ConfigurationConstant.ColorMode.COLOR_MODE_LIGHT :
    mode === 1 ? ConfigurationConstant.ColorMode.COLOR_MODE_DARK : ConfigurationConstant.ColorMode.COLOR_MODE_NOT_SET;
  context.getApplicationContext().setColorMode(colorMode);
}

export class AppAppearanceStore {
  private readonly context: common.UIAbilityContext;

  constructor(context: common.UIAbilityContext) {
    this.context = context;
  }

  async load(): Promise<AppAppearance> {
    const store = await preferences.getPreferences(this.context, STORE);
    const json = store.getSync(KEY, '') as string;
    if (json) return normalizeAppAppearance(JSON.parse(json) as AppAppearance);
    return defaultAppAppearance();
  }

  async save(appearance: AppAppearance): Promise<void> {
    const store = await preferences.getPreferences(this.context, STORE);
    const previous = store.getSync(KEY, '') as string;
    store.putSync(KEY, JSON.stringify(normalizeAppAppearance(appearance)));
    try {
      await store.flush();
    } catch (error) {
      store.putSync(KEY, previous);
      throw new Error(error instanceof Error ? error.message : String(error));
    }
  }
}
