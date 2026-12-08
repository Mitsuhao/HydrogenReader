// Measure the app viewport in vp, including when a foldable or split window changes size.
const SHELF_MAX_WIDTH: number = 1280;

export function compactLandscape(width: number, height: number): boolean {
  return width >= 560 && height > 0 && height <= 540 && width >= height * 1.2;
}

export function useMainRail(width: number, height: number): boolean {
  return width >= 720 || (width >= 600 && compactLandscape(width, height));
}

export function mainRailWidth(width: number, height: number): number {
  return compactLandscape(width, height) ? 92 : 116;
}

export function useReaderSidePanel(width: number, height: number): boolean {
  return width >= 720 || (width >= 640 && compactLandscape(width, height));
}

export function readerSidePanelWidth(width: number, height: number): number {
  if (width >= 900) return 288;
  return compactLandscape(width, height) ? 208 : 224;
}

export function appPageMaxWidth(page: string): number {
  switch (page) {
    case 'shelf': return SHELF_MAX_WIDTH;
    case 'explore':
    case 'search':
    case 'subscriptions': return 880;
    case 'settings':
    case 'downloads':
    case 'sources':
    case 'sourceEdit':
    case 'sourceLogin':
    case 'sourceSwitch':
    case 'localBackup':
    case 'replaceRules':
    case 'theme': return 760;
    case 'detail':
    case 'toc': return 720;
    default: return 2000;
  }
}

export function contentInset(width: number): number {
  if (width >= 840) return 32;
  return width >= 600 ? 24 : 16;
}

export function contentGutter(width: number): number {
  if (width >= 840) return 16;
  return width >= 600 ? 12 : 8;
}

export function readerBottomPanelHeight(width: number, height: number): string {
  return compactLandscape(width, height) ? '90%' : '78%';
}

export function shelfContentWidth(width: number, railWidth: number): number {
  return Math.min(width - railWidth, SHELF_MAX_WIDTH) - contentInset(width) * 2;
}

export function shelfCardWidth(usable: number): string {
  if (usable >= 960) return '32%';
  if (usable >= 552) return '48.5%';
  return '100%';
}

export function shelfGridColumns(usable: number, preferred: number): number {
  return Math.min(8, preferred + Math.max(0, Math.floor((usable - 430) / 145)));
}

export const MAIN_NAV_SCALE: number = 0.85;
export const MAIN_NAV_HEIGHT: number = 68 * MAIN_NAV_SCALE;
export const MAIN_NAV_MAX_WIDTH: number = 480 * MAIN_NAV_SCALE;
export const MAIN_NAV_BOTTOM_GAP: number = 8;

export function mainNavHorizontalInset(width: number): number {
  if (width < 300) return 8;
  return width < 400 ? 12 : 16;
}

export function mainScrollTail(floating: boolean, playbackHeight: number): number {
  if (!floating) return 16;
  const playbackClearance = playbackHeight > 0 ? playbackHeight + 8 : 0;
  return MAIN_NAV_HEIGHT + MAIN_NAV_BOTTOM_GAP + playbackClearance + 12;
}
