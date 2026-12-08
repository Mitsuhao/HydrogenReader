import { applyClearGlass, applyLiquidGlass, glassButtonShadow } from './AppNavigationGlass';
import { APP_CLEAR_GLASS, APP_LIQUID_GLASS } from '../core/book/AppAppearance';

/** Localized ArkUI backdrop blur for app controls. The glyph stays a separate foreground. */
export class AppIconGlass implements AttributeModifier<ButtonAttribute> {
  private readonly level: number;
  private readonly surface: ResourceColor;
  private readonly dark: boolean;
  private readonly clear: boolean;
  private readonly liquid: boolean;

  constructor(level: number, surface: ResourceColor, dark: boolean, navigationLevel?: number) {
    this.level = level;
    this.surface = surface;
    this.dark = dark;
    this.clear = navigationLevel === APP_CLEAR_GLASS;
    this.liquid = navigationLevel === APP_LIQUID_GLASS;
  }

  private paintLiquid(button: ButtonAttribute, pressed: boolean): void {
    const rgb = typeof this.surface === 'string' ? this.surface.slice(-6) : this.dark ? '000000' : 'FFFFFF';
    applyLiquidGlass(button, (pressed ? '#EA' : '#CC') + rgb, this.dark, pressed);
  }

  applyPressedAttribute(button: ButtonAttribute): void {
    if (this.liquid) this.paintLiquid(button, true);
  }

  applyNormalAttribute(button: ButtonAttribute): void {
    button.shadow(glassButtonShadow(!this.dark && this.level > 0));
    const blurRadius = this.level === 0 ? 0 : this.level === 1 ? 3 : this.level === 2 ? 6 : 10;
    button.backdropBlur(this.clear || this.liquid ? blurRadius : 0);
    if (this.liquid) {
      button.borderWidth(1);
      this.paintLiquid(button, false);
      return;
    }
    if (this.clear) {
      const tint = typeof this.surface === 'string' ? '#B8' + this.surface.slice(-6) :
        this.dark ? '#B8000000' : '#B8FFFFFF';
      button.borderWidth(1);
      applyClearGlass(button, tint, this.dark);
      return;
    }
    button.backgroundEffect({ radius: 0, color: Color.Transparent });
    button.linearGradient({ direction: GradientDirection.Bottom,
      colors: [[Color.Transparent, 0], [Color.Transparent, 1]] });
    if (this.level === 0) {
      button.backgroundBlurStyle(BlurStyle.NONE);
      button.backgroundColor(this.surface);
      button.border({ width: 0.75, color: this.dark ? '#33FFFFFF' : '#22000000' });
      return;
    }
    const style = this.level === 3 ? BlurStyle.COMPONENT_THICK :
      this.level === 2 ? BlurStyle.COMPONENT_REGULAR : BlurStyle.COMPONENT_THIN;
    button.backgroundColor(this.dark ? '#40000000' : '#40FFFFFF');
    button.backgroundBlurStyle(style, {
      policy: BlurStyleActivePolicy.FOLLOWS_WINDOW_ACTIVE_STATE,
      inactiveColor: this.surface
    });
    button.border({ width: 0.75, color: this.dark ? '#55FFFFFF' : '#26000000' });
  }
}
