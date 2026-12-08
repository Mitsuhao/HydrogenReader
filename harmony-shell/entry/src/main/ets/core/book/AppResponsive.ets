/**
 * 多设备屏幕适配的唯一判定入口。
 *
 * 断点与官方「一次开发、多端部署」的响应式布局保持一致：
 * xs [0,320vp)、sm [320,600vp)、md [600,840vp)、lg [840vp,+∞)。
 * 手机取 sm（横屏/分屏会落到 md），阔折叠展开与平板取 md/lg，窄折叠合上取 sm。
 *
 * 折叠屏另外按官方的 FoldStatus 处理悬停态（半折叠）：上半屏看内容、下半屏做交互，
 * 因此弹层高度最多占窗口一半，热区不会压在转轴上。
 */
export const APP_BREAKPOINT_VALUES: string[] = ['320vp', '600vp', '840vp'];
export const APP_BREAKPOINT_PX: number[] = [320, 600, 840];

export class AppSizeClass {
  static readonly XS: number = 0;
  static readonly SM: number = 1;
  static readonly MD: number = 2;
  static readonly LG: number = 3;
}

/** @ohos.display.FoldStatus：0 未知、1 展开、2 折叠、3 半折叠，11–23 为多转轴组合。 */
export class AppFoldPosture {
  static readonly UNKNOWN: number = 0;
  static readonly EXPANDED: number = 1;
  static readonly FOLDED: number = 2;
  static readonly HOVER: number = 3;
}

export function appSizeClass(width: number): AppSizeClass {
  if (width >= 840) return AppSizeClass.LG;
  if (width >= 600) return AppSizeClass.MD;
  return width >= 320 ? AppSizeClass.SM : AppSizeClass.XS;
}

export function appSizeClassName(size: number): string {
  switch (size) {
    case AppSizeClass.LG: return 'lg';
    case AppSizeClass.MD: return 'md';
    case AppSizeClass.XS: return 'xs';
    default: return 'sm';
  }
}

export function appFoldPosture(foldStatus: number): AppFoldPosture {
  switch (foldStatus) {
    // 只要有一块屏幕是展开的，可视区就按大屏处理。
    case 1:
    case 11:
    case 12:
    case 13: return AppFoldPosture.EXPANDED;
    case 2: return AppFoldPosture.FOLDED;
    // 任一屏半折叠即为悬停态：转轴水平，内容与操作要分到上下两半。
    case 3:
    case 21:
    case 22:
    case 23: return AppFoldPosture.HOVER;
    default: return AppFoldPosture.UNKNOWN;
  }
}

/** 悬停态下只允许用一半窗口做内容，避免控件正好压在转轴上。 */
export function appHoverMode(foldStatus: number, width: number, height: number): boolean {
  return appFoldPosture(foldStatus) === AppFoldPosture.HOVER && width >= 480 && height >= 600;
}

export function appSheetMaxHeight(width: number, height: number, foldStatus: number): string {
  if (appHoverMode(foldStatus, width, height)) return '48%';
  return height > 0 && width >= 560 && height <= 540 ? '90%' : '78%';
}

/** 宽屏面板不跟着整块屏幕无限拉宽，平板上的表单和弹层仍保持可读行宽。 */
export function appPanelMaxWidth(width: number): number {
  if (width >= 840) return 780;
  return width >= 600 ? 720 : 620;
}

export function appDialogMaxWidth(width: number): number {
  if (width >= 840) return 680;
  return width >= 600 ? 640 : 580;
}
