import { AppSymbol } from './AppSymbol';
import { AppIconGlass } from './AppIconGlass';
import { GlassButtonStyle, glassControlTint } from './ImmersiveControls';
import { IMMERSIVE_LEVEL_KEY } from '../core/book/AppAppearance';

@Component
export struct RoundBackButton {
  @StorageProp(IMMERSIVE_LEVEL_KEY) private immersiveLevel: number = 0;
  @Prop arrowColor: ResourceColor = $r('app.color.status_text');
  @Prop circleColor: ResourceColor = $r('app.color.card_background');
  @Prop appIconBlur: number = -1;
  @Prop appIconDark: boolean = false;
  @Prop navigationGlassLevel: number = 0;
  @Prop reduceMotion: boolean = false;
  @Prop description: string = '返回';
  @Prop icon: Resource = $r('sys.symbol.arrow_left');
  @Prop available: boolean = true;
  action: () => void = (): void => {};

  build() {
    Button({ type: ButtonType.Circle, buttonStyle: ButtonStyleMode.NORMAL }) {
      AppSymbol({ icon: this.icon, glyphSize: 20, color: this.arrowColor })
    }
    .attributeModifier(this.appIconBlur >= 0 ?
      new AppIconGlass(this.appIconBlur, this.circleColor, this.appIconDark, this.navigationGlassLevel) :
      new GlassButtonStyle(this.immersiveLevel, true,
      typeof this.circleColor === 'string' ? glassControlTint(this.circleColor, this.immersiveLevel) :
        this.circleColor, this.reduceMotion))
    .width(36).height(36).padding(0)
    .responseRegion({ x: -4, y: -4, width: 44, height: 44 })
    .accessibilityText(this.description)
    .enabled(this.available)
    .onClick(() => this.action())
  }
}
