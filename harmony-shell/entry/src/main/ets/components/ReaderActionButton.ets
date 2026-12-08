import { AppSymbol, appActionSymbol } from './AppSymbol';
import { ThemeColors } from '../core/book/ReaderConfigStore';
import { colorOn, colorWithAlpha } from '../core/book/AppAppearance';
export const READER_CONTROL_BLUR = 32;

export class ReaderToolbarGlass<T extends CommonMethod<T>> implements AttributeModifier<T> {
  private readonly dark: boolean;

  private readonly surface: string;

  constructor(dark: boolean, surface: string = '') {
    this.dark = dark;
    this.surface = surface;
  }

  applyNormalAttribute(instance: T): void {
    instance.backgroundEffect({ radius: READER_CONTROL_BLUR, saturation: 0.8,
      color: this.surface ? colorWithAlpha(this.surface, 0.9) : this.dark ? '#E31C1E22' : '#E8FAFAFC',
      policy: BlurStyleActivePolicy.FOLLOWS_WINDOW_ACTIVE_STATE,
      inactiveColor: this.surface || (this.dark ? '#FF1C1E22' : '#FFFAFAFC') });
    instance.borderRadius(24);
    instance.clip(true);
  }
}

export function readerControlInk(dark: boolean, enabled: boolean): string {
  if (dark) return enabled ? '#FFF5F5F7' : '#FF92959D';
  return enabled ? '#FF202124' : '#FF62656D';
}

@Component
export struct ReaderActionButton {
  @Prop icon: string = 'search';
  @Prop label: string = '';
  @Prop available: boolean = true;
  @Prop dark: boolean = false;
  @Prop palette: ThemeColors | null = null;
  @Prop selected: boolean = false;
  @Prop showLabel: boolean = false;
  @State private pressed: boolean = false;
  action: () => void = () => {};
  longAction: (() => void) | null = null;

  private labelInk(): string {
    if (this.palette === null) return readerControlInk(this.dark, this.available);
    if (!this.available) return this.palette.secondary;
    return this.selected ? colorOn(this.palette.accent) : this.palette.text;
  }

  private iconInk(): string {
    return this.available && !this.selected ? this.palette?.icon ?? this.labelInk() : this.labelInk();
  }

  private faceTint(): ResourceColor {
    if (this.selected && this.palette !== null) return this.palette.accent;
    if (this.available && this.pressed) return this.dark ? '#58FFFFFF' : '#280C2A67';
    if (this.selected) return this.dark ? '#30FFFFFF' : '#18000000';
    return Color.Transparent;
  }

  build() {
    Stack() {
      Column({ space: 1 }) {
        AppSymbol({ icon: appActionSymbol(this.icon), glyphSize: 26,
          color: this.iconInk() })
        if (this.showLabel) {
          Text(this.label).fontSize(12).fontWeight(this.selected ? FontWeight.Bold : FontWeight.Medium)
            .fontColor(this.labelInk()).maxLines(2).textAlign(TextAlign.Center)
            .textOverflow({ overflow: TextOverflow.Ellipsis }).accessibilityLevel('no')
        }
      }.width('100%').padding({ left: 1, right: 1, top: 4, bottom: 4 })
        .hitTestBehavior(HitTestMode.None).accessibilityLevel('no')

      // A transparent native target sits above the glyph, so its disabled alpha only affects the target.
      Button({ type: ButtonType.Normal, buttonStyle: ButtonStyleMode.TEXTUAL }) {
        Text('').accessibilityLevel('no')
      }
      .width('100%').constraintSize({ minHeight: this.showLabel ? 48 : 44 })
      .borderRadius(16).clip(true).backgroundColor(Color.Transparent).stateEffect(false)
      .accessibilityText(this.label).accessibilitySelected(this.selected).enabled(this.available)
      .onTouch((event: TouchEvent) => {
        if (event.type === TouchType.Down) this.pressed = this.available;
        if (event.type === TouchType.Up || event.type === TouchType.Cancel) this.pressed = false;
      })
      .onClick(() => { if (this.available) this.action(); })
      .gesture(LongPressGesture({ repeat: false }).onAction(() => {
        if (this.available && this.longAction !== null) this.longAction();
      }))
    }.width(this.showLabel ? '100%' : 44).constraintSize({ minHeight: this.showLabel ? 48 : 44 })
      .borderRadius(16).clip(true).backgroundColor(this.faceTint())
      .linearGradient({ direction: GradientDirection.Bottom, colors: [
        [this.available && this.pressed ? (this.dark ? '#36FFFFFF' : '#33FFFFFF') : Color.Transparent, 0],
        [Color.Transparent, 1]
      ] })
      .borderWidth(0)
  }
}
