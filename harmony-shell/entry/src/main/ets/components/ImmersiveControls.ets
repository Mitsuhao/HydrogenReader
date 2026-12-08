import { uiMaterial } from '@kit.ArkUI';
import { deviceInfo } from '@kit.BasicServicesKit';

export function supportsImmersiveMaterial(): boolean {
  if (deviceInfo.sdkApiVersion < 26) return false;
  try {
    return uiMaterial.isImmersiveMaterialSupported();
  } catch (_) {
    return false;
  }
}

/** Tint the backdrop of a reader overlay according to the current material strength. */
export function glassBarColor(panel: string, level: number): string {
  return `${level === 2 ? '#F5' : level === 1 ? '#D9' : '#B8'}${panel.slice(-6)}`;
}

// Tint the surface while keeping the foreground independent of glass strength.
export function glassControlTint(color: string, level: number, accent: boolean = false): string {
  const alpha = accent ? (level === 2 ? '#EC' : level === 1 ? '#E3' : '#DB') :
    (level === 2 ? '#D6' : level === 1 ? '#B8' : '#9E');
  return `${alpha}${color.slice(-6)}`;
}

let immersiveCapability: boolean | undefined = undefined;

function useImmersiveControlMaterial(): boolean {
  if (immersiveCapability === undefined) {
    // The SMOOTH tier of the system material renders a flat fill without light feedback.
    immersiveCapability = supportsImmersiveMaterial();
    if (immersiveCapability) {
      try {
        immersiveCapability = uiMaterial.getGlobalMaterialLevel() !== uiMaterial.MaterialLevel.SMOOTH;
      } catch (_) {
        immersiveCapability = false;
      }
    }
  }
  return immersiveCapability;
}

function applyGlassSurface<T>(instance: CommonMethod<T>, level: number, tint: ResourceColor,
  reduceMotion: boolean): void {
  if (useImmersiveControlMaterial()) {
    try {
      const style = level === 2 ? uiMaterial.ImmersiveStyle.THICK :
        level === 1 ? uiMaterial.ImmersiveStyle.REGULAR : uiMaterial.ImmersiveStyle.THIN;
      instance.systemMaterial(new uiMaterial.ImmersiveMaterial({ style, materialColor: tint, applyShadow: false,
        interactive: !reduceMotion, lightEffect: reduceMotion ? null : { color: '#FFFFFFFF' } }));
      return;
    } catch (_) {
      // Some preview runtimes expose the capability without this component API.
    }
  }
  instance.backgroundColor(Color.Transparent);
  instance.backgroundEffect({ color: tint, radius: level === 2 ? 5 : level === 1 ? 8 : 12,
    saturation: 1.12, brightness: 1.02 });
  instance.border({ width: 0.75, color: level === 2 ? '#26FFFFFF' :
    level === 1 ? '#40FFFFFF' : '#66FFFFFF' });
  const highlight = level === 2 ? '#12FFFFFF' : level === 1 ? '#24FFFFFF' : '#38FFFFFF';
  instance.linearGradient({ direction: GradientDirection.Bottom,
    colors: [[highlight, 0], ['#00FFFFFF', 0.55]] });
}

export class GlassButtonStyle implements AttributeModifier<ButtonAttribute> {
  private readonly level: number;
  private readonly iconOnly: boolean;
  private readonly tint: ResourceColor | null | undefined;
  private readonly reduceMotion: boolean;
  private readonly ink: ResourceColor | undefined;

  constructor(level: number, iconOnly: boolean = false, tint?: ResourceColor | null,
    reduceMotion: boolean = false, ink?: ResourceColor) {
    this.level = level;
    this.iconOnly = iconOnly;
    this.tint = tint;
    this.reduceMotion = reduceMotion;
    this.ink = ink;
  }

  applyPressedAttribute(instance: ButtonAttribute): void {
    if (this.tint !== undefined && this.tint !== null && this.ink === undefined && !this.reduceMotion && !useImmersiveControlMaterial()) {
      instance.linearGradient({ direction: GradientDirection.Bottom,
        colors: [['#70FFFFFF', 0], ['#16FFFFFF', 0.75]] });
    }
  }

  applyNormalAttribute(instance: ButtonAttribute): void {
    if (!this.iconOnly) {
      instance.type(ButtonType.Capsule);
      instance.labelStyle({ maxLines: 3, overflow: TextOverflow.Ellipsis });
      instance.padding({ top: 7, bottom: 7, left: 9, right: 9 });
    }
    instance.clickEffect(this.reduceMotion ? null : { level: ClickEffectLevel.LIGHT, scale: 0.985 });
    if (this.tint === undefined || this.tint === null) {
      instance.buttonStyle(ButtonStyleMode.TEXTUAL);
      if (this.tint === null) instance.backgroundColor(Color.Transparent);
      if (this.ink !== undefined) instance.fontColor(this.ink);
    } else if (this.ink !== undefined) {
      instance.backgroundColor(this.tint);
      instance.fontColor(this.ink);
    } else {
      applyGlassSurface(instance, this.level, this.tint, this.reduceMotion);
    }
  }
}

