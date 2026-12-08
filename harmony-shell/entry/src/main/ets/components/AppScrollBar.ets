export const APP_SCROLL_BAR_GUTTER: number = 9;

export class AppScrollBar<T extends ScrollAttribute | ListAttribute | GridAttribute> implements AttributeModifier<T> {
  private readonly dark: boolean;
  private readonly enabled: boolean;

  constructor(dark: boolean, enabled: boolean = true) {
    this.dark = dark;
    this.enabled = enabled;
  }

  applyNormalAttribute(scrollable: T): void {
    scrollable.scrollBar(this.enabled ? BarState.Auto : BarState.Off);
    scrollable.scrollBarWidth(3);
    scrollable.scrollBarColor(this.dark ? '#96DCE5F1' : '#80525865');
  }
}
