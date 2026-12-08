import { deviceInfo } from '@kit.BasicServicesKit';

/** API 20 adds layout expansion. Older versions draw into the bars via expandSafeArea. */
export function mainPageExtendsBottom(): boolean {
  return deviceInfo.sdkApiVersion >= 20;
}

function verticalEdges(top: boolean, bottom: boolean): LayoutSafeAreaEdge[] {
  const edges: LayoutSafeAreaEdge[] = [];
  if (top) edges.push(LayoutSafeAreaEdge.TOP);
  if (bottom) edges.push(LayoutSafeAreaEdge.BOTTOM);
  return edges;
}

/** Extend the page viewport independently from the insets used by interactive controls. */
export class MainPageEdgeLayout implements AttributeModifier<RowAttribute> {
  private readonly top: boolean;
  private readonly bottom: boolean;

  constructor(top: boolean, bottom: boolean) {
    this.top = top;
    this.bottom = bottom;
  }

  applyNormalAttribute(row: RowAttribute): void {
    if (mainPageExtendsBottom() && (this.top || this.bottom)) {
      row.height(LayoutPolicy.matchParent);
      row.ignoreLayoutSafeArea([LayoutSafeAreaType.SYSTEM], verticalEdges(this.top, this.bottom));
    } else {
      row.height('100%');
      if (mainPageExtendsBottom()) row.ignoreLayoutSafeArea([], []);
    }
  }
}

export class SettingsOverlayEdgeLayout implements AttributeModifier<StackAttribute> {
  private readonly enabled: boolean;

  constructor(enabled: boolean) {
    this.enabled = enabled;
  }

  applyNormalAttribute(stack: StackAttribute): void {
    if (mainPageExtendsBottom() && this.enabled) {
      stack.height(LayoutPolicy.matchParent);
      stack.ignoreLayoutSafeArea([LayoutSafeAreaType.SYSTEM], verticalEdges(true, true));
    } else {
      stack.height('100%');
      if (mainPageExtendsBottom()) stack.ignoreLayoutSafeArea([], []);
    }
  }
}

/** The background uses window coordinates, independently of the controls' insets. */
export class AppBackdropLayout implements AttributeModifier<StackAttribute> {
  private readonly extended: boolean;

  constructor(extended: boolean) {
    this.extended = extended;
  }

  applyNormalAttribute(stack: StackAttribute): void {
    if (mainPageExtendsBottom() && this.extended) {
      stack.width(LayoutPolicy.matchParent);
      stack.height(LayoutPolicy.matchParent);
      stack.ignoreLayoutSafeArea([LayoutSafeAreaType.SYSTEM],
        [LayoutSafeAreaEdge.TOP, LayoutSafeAreaEdge.BOTTOM, LayoutSafeAreaEdge.START, LayoutSafeAreaEdge.END]);
    } else {
      stack.width('100%');
      stack.height('100%');
      if (mainPageExtendsBottom()) stack.ignoreLayoutSafeArea([], []);
      stack.expandSafeArea([SafeAreaType.SYSTEM, SafeAreaType.CUTOUT],
        [SafeAreaEdge.TOP, SafeAreaEdge.BOTTOM, SafeAreaEdge.START, SafeAreaEdge.END]);
    }
  }
}
