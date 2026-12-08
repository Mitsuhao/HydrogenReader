import { uiMaterial } from '@kit.ArkUI';
import { deviceInfo } from '@kit.BasicServicesKit';
import { accentForeground, APP_CLEAR_GLASS, APP_LIQUID_GLASS, APP_MOTION_DAMPING_KEY, colorOn,
  normalizeAppMotionDamping } from '../core/book/AppAppearance';
import { supportsImmersiveMaterial } from './ImmersiveControls';

export function supportsAppClearGlass(): boolean {
  try {
    return supportsImmersiveMaterial() && uiMaterial.getGlobalMaterialLevel() !== uiMaterial.MaterialLevel.SMOOTH;
  } catch (_) {
    return false;
  }
}

function nativeClearGlass(panel: string, reduceMotion: boolean, allowInteraction: boolean): uiMaterial.Material {
  return new uiMaterial.ImmersiveMaterial({
    style: uiMaterial.ImmersiveStyle.ULTRA_THIN,
    materialColor: '#26' + panel.slice(-6),
    applyShadow: false,
    interactive: allowInteraction && !reduceMotion,
    lightEffect: allowInteraction && !reduceMotion ? { color: '#FFFFFFFF' } : null
  });
}

function nativeLiquidGlass(panel: string, reduceMotion: boolean, interactive: boolean): uiMaterial.Material {
  return new uiMaterial.ImmersiveMaterial({
    style: uiMaterial.ImmersiveStyle.THIN,
    materialColor: '#30' + panel.slice(-6),
    applyShadow: false,
    interactive: interactive && !reduceMotion,
    lightEffect: interactive && !reduceMotion ? { color: '#FFFFFFFF' } : null
  });
}

/** ArkUI applies the native refractive material inside the floating TabBar. */
@Component
export struct AppNavigationMaterial {
  @Prop barHeight: number = 52;
  @Prop panel: string = '#FFFFFFFF';
  @Prop liquid: boolean = false;

  @Builder
  private emptyTab() {
    Row().width('100%').height('100%').hitTestBehavior(HitTestMode.None)
  }

  build() {
    Tabs({ barPosition: BarPosition.End }) {
      TabContent() { Column() }.tabBar(this.emptyTab)
    }.width('100%').height('100%')
      .barOverlap(true).barHeight(this.barHeight, true).scrollable(false)
      .barFloatingStyle({
        barWidth: { smallBarWidth: '100%', mediumBarWidth: '100%', largeBarWidth: '100%' },
        barSideMargin: 0, barBottomMargin: 0, maskHeight: 0, maskColor: '#00000000',
        systemMaterial: this.liquid ? nativeLiquidGlass(this.panel, false, false) : nativeClearGlass(this.panel, false, false)
      })
      .hitTestBehavior(HitTestMode.None).accessibilityLevel('no-hide-descendants')
  }
}

export function glassButtonShadow(visible: boolean): ShadowOptions {
  return { radius: visible ? 10 : 0, color: visible ? '#26000000' : Color.Transparent,
    offsetY: visible ? 3 : 0 };
}

/** Keep the bevel on the perimeter so it does not shade the label or icon. */
export function applyLiquidGlass<T extends CommonMethod<T>>(instance: T, tint: ResourceColor,
  dark: boolean, pressed: boolean = false, shadow: boolean = true): void {
  applyClearGlass(instance, tint, dark, shadow);
  paintLiquidGlassRim(instance, dark, pressed);
}

function paintLiquidGlassRim<T extends CommonMethod<T>>(instance: T, dark: boolean, pressed: boolean): void {
  const top = dark ? '#A6DAEFFF' : '#D9FFFFFF';
  const side = dark ? '#6583A7C7' : '#4A4B627A';
  const bottom = dark ? '#874B749B' : '#5C7790A9';
  instance.borderColor({ top: top, left: side, right: side, bottom: pressed ? side : bottom });
}

/** Draw the bevel above the refractive surface without covering the content or hit targets. */
export class LiquidGlassRim<T extends CommonMethod<T>> implements AttributeModifier<T> {
  private readonly dark: boolean;

  constructor(dark: boolean) {
    this.dark = dark;
  }

  applyNormalAttribute(instance: T): void {
    instance.borderWidth(1);
    paintLiquidGlassRim(instance, this.dark, false);
  }
}

/** Use a uniform translucent fill for small controls so the backdrop has no horizontal bands. */
export function applyClearGlass<T extends CommonMethod<T>>(instance: T, tint: ResourceColor,
  dark: boolean, shadow: boolean = true): void {
  instance.backgroundBlurStyle(BlurStyle.NONE);
  instance.backgroundEffect({ radius: 0, color: Color.Transparent, inactiveColor: Color.Transparent });
  instance.linearGradient({ colors: [[Color.Transparent, 0], [Color.Transparent, 1]] });
  instance.backgroundColor(tint);
  instance.borderColor(dark ? '#4DFFFFFF' : '#380E1726');
  instance.shadow(shadow && !dark ? { radius: 5, color: '#23191F29', offsetY: 1.5 } : glassButtonShadow(false));
}

/** The custom floating bar sits outside the system TabBar material scope. */
export class AppNavigationGlass<T extends CommonMethod<T>> implements AttributeModifier<T> {
  private readonly level: number;
  private readonly color: string;
  private readonly dark: boolean;

  constructor(level: number, color: string, dark: boolean) {
    this.level = level;
    this.color = color;
    this.dark = dark;
  }

  applyNormalAttribute(instance: T): void {
    if (this.level === APP_LIQUID_GLASS) {
      instance.borderWidth(1);
      applyLiquidGlass(instance, '#AA' + this.color.slice(-6), this.dark);
      return;
    }
    if (this.level === APP_CLEAR_GLASS) {
      instance.borderWidth(1);
      applyClearGlass(instance, '#80' + this.color.slice(-6), this.dark);
      return;
    }
    instance.backgroundEffect({ radius: 0, color: Color.Transparent });
    const style = this.level === 3 ? BlurStyle.NONE :
      this.level === 2 ? BlurStyle.COMPONENT_REGULAR : BlurStyle.COMPONENT_ULTRA_THIN;
    const alpha = this.level === 1 ? '#20' : '#38';
    instance.backgroundColor(this.level === 3 ? this.color : alpha + this.color.slice(-6));
    instance.backgroundBlurStyle(style, {
      scale: this.level === 1 ? 0.45 : 1,
      policy: BlurStyleActivePolicy.FOLLOWS_WINDOW_ACTIVE_STATE,
      inactiveColor: this.color
    });
    instance.border({ width: 1, color: this.dark ? '#52FFFFFF' : '#D0FFFFFF' });
    const sheen = this.level === 3 ? Color.Transparent : this.dark ? '#18FFFFFF' : '#52FFFFFF';
    instance.linearGradient({ direction: GradientDirection.Bottom,
      colors: [[sheen, 0], [Color.Transparent, 0.62]] });
  }
}

function mixControlColor(color: string, toward: number, weight: number): string {
  let result = '#FF';
  for (let offset = 3; offset < 9; offset += 2) {
    const channel = parseInt(color.slice(offset, offset + 2), 16);
    result += Math.round(channel + (toward - channel) * weight).toString(16).padStart(2, '0');
  }
  return result;
}

/** Keep the foreground legible over either extreme of a wallpaper or underlying panel. */
function controlTint(color: string, opacity: number, ink: string): string {
  const backdrop = ink === '#FFFFFFFF' ? 255 : 0;
  if (colorOn(mixControlColor(color, backdrop, 1 - opacity / 255)) !== ink) return color;
  return `#${opacity.toString(16).padStart(2, '0')}${color.slice(-6)}`;
}

/** Fill, rim and press highlight share the same clipped outline as the control. */
export class AppControlGlass<T extends CommonMethod<T>> implements AttributeModifier<T> {
  protected readonly level: number;
  private readonly fill: string;
  private readonly radius: number;
  private readonly dense: boolean;
  protected readonly ink: string;
  private readonly visible: boolean;
  private readonly reduceMotion: boolean;
  private readonly pressFeedback: boolean;
  private readonly backdropBlur: boolean;
  private readonly lightShadow?: boolean;

  constructor(level: number, fill: string, radius: number = 24, dense: boolean = false, visible: boolean = true,
    reduceMotion: boolean = false, pressFeedback: boolean = true, backdropBlur: boolean = true, lightShadow?: boolean) {
    this.level = level;
    this.fill = `#FF${fill.slice(-6)}`;
    this.radius = radius;
    this.dense = dense;
    this.ink = colorOn(this.fill);
    this.visible = visible;
    this.reduceMotion = reduceMotion;
    this.pressFeedback = pressFeedback;
    this.backdropBlur = backdropBlur;
    this.lightShadow = lightShadow;
  }

  private paintFill(instance: T, pressed: boolean): void {
    const lightInk = this.ink === '#FFFFFFFF';
    const base = pressed ? mixControlColor(this.fill, lightInk ? 0 : 255, 0.12) : this.fill;
    if (this.level === APP_CLEAR_GLASS || this.level === APP_LIQUID_GLASS) {
      const dark = this.lightShadow === undefined ? lightInk : !this.lightShadow;
      const tint = controlTint(base, this.dense ? 238 : this.level === APP_LIQUID_GLASS ? 228 : 210, this.ink);
      if (this.level === APP_LIQUID_GLASS) applyLiquidGlass(instance, tint, dark, pressed, this.pressFeedback);
      else applyClearGlass(instance, tint, dark, this.pressFeedback);
      return;
    }
    const opacity = this.dense ? (this.level === 1 ? 243 : 249) : (this.level === 1 ? 222 : 234);
    // A control on an existing glass surface can share the parent's backdrop blur.
    const useBlur = this.backdropBlur && this.level !== 3;
    const blur = useBlur ? (this.level === 1 ? 6 : this.level === 2 ? 16 : 10) : 0;
    instance.backgroundColor(useBlur ? Color.Transparent : base);
    instance.backgroundEffect({ radius: useBlur && this.dense ? blur + 18 : blur,
      color: useBlur ? controlTint(base, opacity, this.ink) : Color.Transparent, inactiveColor: base,
      policy: BlurStyleActivePolicy.FOLLOWS_WINDOW_ACTIVE_STATE });
    // Keep the highlight within the ink's contrast range through the entire gradient.
    const sheen = lightInk ? (pressed ? '#38000000' : '#18000000') : (pressed ? '#72FFFFFF' : '#44FFFFFF');
    instance.linearGradient({ direction: GradientDirection.Bottom,
      colors: lightInk ? [['#00000000', 0], [sheen, 1]] : [[sheen, 0], ['#00FFFFFF', 1]] });
  }

  applyNormalAttribute(instance: T): void {
    if (this.lightShadow !== undefined) {
      instance.shadow(glassButtonShadow(this.lightShadow && this.visible && this.level !== 3));
    }
    if (this.pressFeedback && !this.reduceMotion) {
      const damping = normalizeAppMotionDamping(AppStorage.get<number>(APP_MOTION_DAMPING_KEY));
      const scale = this.level === APP_LIQUID_GLASS ? 0.94 : damping === 1 ? 0.965 : damping === 3 ? 0.985 : 0.975;
      instance.clickEffect({ level: ClickEffectLevel.LIGHT, scale: scale });
    } else {
      instance.clickEffect(null);
    }
    if (!this.visible) {
      // A tab can lose selection without being rebuilt. Clear every material layer.
      instance.border({ radius: this.radius, width: 0, color: Color.Transparent });
      instance.backgroundColor(Color.Transparent);
      instance.backgroundEffect({ radius: 0, color: Color.Transparent, inactiveColor: Color.Transparent });
      instance.linearGradient({ direction: GradientDirection.Bottom,
        colors: [[Color.Transparent, 0], [Color.Transparent, 1]] });
      return;
    }
    instance.border({ radius: this.radius, width: this.dense ? 1.5 : 1,
      color: this.ink === '#FFFFFFFF' ? (this.dense ? '#A0FFFFFF' : '#64FFFFFF') :
        (this.dense ? '#80000000' : '#48000000') });
    instance.clip(true);
    this.paintFill(instance, false);
  }

  applyPressedAttribute(instance: T): void {
    if (this.visible && this.pressFeedback) this.paintFill(instance, true);
  }
}

export class AppCapsuleGlass extends AppControlGlass<ButtonAttribute> {
  applyNormalAttribute(instance: ButtonAttribute): void {
    instance.type(ButtonType.Capsule);
    super.applyNormalAttribute(instance);
  }
}

/** Search and filter actions beside a text field share size and accent treatment. */
export class AppQueryButtonGlass extends AppCapsuleGlass {
  constructor(level: number, accent: string, reduceMotion: boolean, lightShadow: boolean) {
    super(level, accent, 23, false, true, reduceMotion, true, true, lightShadow);
  }

  applyNormalAttribute(instance: ButtonAttribute): void {
    instance.buttonStyle(ButtonStyleMode.NORMAL);
    super.applyNormalAttribute(instance);
    instance.height(46);
    instance.constraintSize({ minWidth: 60 });
    instance.padding({ left: 10, right: 10 });
    instance.fontSize(14);
    instance.fontColor(this.ink);
  }
}

/** Standalone actions keep their own visible, blurred surface in every glass preset except Off. */
export class AppActionGlass extends AppCapsuleGlass {
  private readonly actionInk: string;
  private readonly primary: boolean;

  constructor(level: number, fill: string, radius: number = 22, reduceMotion: boolean = false,
    primary: boolean = false, textColor: string = colorOn(fill),
    lightShadow: boolean = colorOn(fill) === '#FF000000') {
    super(level, primary ? fill : mixControlColor(`#FF${fill.slice(-6)}`,
      colorOn(`#FF${fill.slice(-6)}`) === '#FFFFFFFF' ? 255 : 0, 0.05), radius, primary, true, reduceMotion, true, true, lightShadow);
    this.primary = primary;
    this.actionInk = textColor;
  }

  applyNormalAttribute(instance: ButtonAttribute): void {
    instance.buttonStyle(ButtonStyleMode.NORMAL);
    super.applyNormalAttribute(instance);
    if (this.level !== APP_CLEAR_GLASS && this.level !== APP_LIQUID_GLASS) {
      instance.borderWidth(this.primary ? 0 : 1);
      if (!this.primary) instance.borderColor(this.ink === '#FFFFFFFF' ? '#30FFFFFF' : '#1A000000');
    }
    instance.fontColor(this.primary ? this.ink : this.actionInk);
  }
}

/** Embedded navigation rows use their group's surface and highlight on press. */
export class AppActionRow extends AppControlGlass<ButtonAttribute> {
  private readonly pressedTint: string;

  constructor(level: number, fill: string, radius: number = 0, reduceMotion: boolean = false) {
    super(level, fill, radius, false, false, reduceMotion, false);
    this.pressedTint = colorOn(fill) === '#FFFFFFFF' ? '#18FFFFFF' : '#14000000';
  }

  applyNormalAttribute(instance: ButtonAttribute): void {
    super.applyNormalAttribute(instance);
    instance.stateEffect(false);
  }

  applyPressedAttribute(instance: ButtonAttribute): void {
    // Change only the tint. Scaling the row exposes its parent surface along the edges.
    instance.backgroundColor(this.pressedTint);
  }
}

/** Menu and popup material is eligible throughout the page on supported devices. */
export function appPopupMaterial(level: number, panel: string, reduceMotion: boolean): uiMaterial.Material | undefined {
  if (deviceInfo.sdkApiVersion < 26) return undefined;
  try {
    if (level === 3 || level === APP_CLEAR_GLASS || level === APP_LIQUID_GLASS || !supportsAppClearGlass()) {
      return uiMaterial.Material.empty;
    }
    return new uiMaterial.ImmersiveMaterial({
      style: level === 1 ? uiMaterial.ImmersiveStyle.ULTRA_THIN :
        level === 2 ? uiMaterial.ImmersiveStyle.REGULAR : uiMaterial.ImmersiveStyle.THIN,
      materialColor: '#B8' + panel.slice(-6),
      applyShadow: true,
      interactive: !reduceMotion,
      lightEffect: reduceMotion ? null : { color: '#FFFFFFFF' }
    });
  } catch (_) {
    return undefined;
  }
}

export function appMenuOptions(level: number, panel: string, reduceMotion: boolean): MenuOptions {
  const options: MenuOptions = { backgroundColor: panel };
  const material = appPopupMaterial(level, panel, reduceMotion);
  if (material !== undefined) options.systemMaterial = material;
  return options;
}

export class AppOptionGlass extends AppControlGlass<SelectAttribute> {
  private readonly menuLevel: number;
  private readonly panel: string;
  private readonly accent: string;
  private readonly menuReduceMotion: boolean;
  private readonly highlightValue: boolean;

  constructor(level: number, panel: string, accent: string, reduceMotion: boolean = false, highlightValue: boolean = false) {
    super(level, panel, 14, false, colorOn(panel) !== '#FFFFFFFF', reduceMotion, false, false);
    this.menuLevel = level;
    this.panel = panel;
    this.accent = accent;
    this.menuReduceMotion = reduceMotion;
    this.highlightValue = highlightValue;
  }

  applyNormalAttribute(instance: SelectAttribute): void {
    super.applyNormalAttribute(instance);
    if (colorOn(this.panel) !== '#FFFFFFFF') {
      if (this.menuLevel !== APP_LIQUID_GLASS) instance.border({ width: 1, radius: 14, color: '#380E1726' });
      instance.shadow({ radius: 5, color: '#23191F29', offsetY: 1.5 });
    } else if (this.menuLevel === APP_CLEAR_GLASS || this.menuLevel === APP_LIQUID_GLASS) {
      instance.border({ width: 1, radius: 14, color: '#4DFFFFFF' });
      const tint = '#C4' + this.panel.slice(-6);
      if (this.menuLevel === APP_LIQUID_GLASS) applyLiquidGlass(instance, tint, true);
      else applyClearGlass(instance, tint, true);
    }
    instance.fontColor(this.highlightValue ? accentForeground(this.accent) : this.ink);
    instance.menuBackgroundColor(this.panel);
    instance.optionBgColor(Color.Transparent);
    instance.optionFontColor(colorOn(this.panel));
    instance.selectedOptionBgColor(this.accent);
    instance.selectedOptionFontColor(colorOn(this.accent));
    const material = appPopupMaterial(this.menuLevel, this.panel, this.menuReduceMotion);
    if (material !== undefined) instance.menuSystemMaterial(material);
    if (deviceInfo.sdkApiVersion >= 26) {
      instance.systemMaterial(uiMaterial.Material.empty);
    }
  }
}

/** The same primary capsule is used for resuming a book and returning to the shelf. */
export class ShelfPrimaryButtonStyle extends AppControlGlass<ButtonAttribute> {
  constructor(level: number, fill: string, reduceMotion: boolean = false) {
    super(level, fill, 23, true, true, reduceMotion);
  }

  applyNormalAttribute(instance: ButtonAttribute): void {
    super.applyNormalAttribute(instance);
    instance.type(ButtonType.Capsule);
    instance.fontColor(this.ink);
  }
}
