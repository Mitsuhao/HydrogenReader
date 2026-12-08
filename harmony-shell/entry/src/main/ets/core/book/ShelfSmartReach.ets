import { abilityAccessCtrl, common } from '@kit.AbilityKit';
import { deviceInfo } from '@kit.BasicServicesKit';
import { motion } from '@kit.MultimodalAwarenessKit';

export const SHELF_FOREGROUND: string = 'legadoShelfForeground';
const GESTURE_PERMISSION: 'ohos.permission.DETECT_GESTURE' = 'ohos.permission.DETECT_GESTURE';

export function supportsShelfSmartReach(): boolean {
  return deviceInfo.sdkApiVersion >= 20 && canIUse('SystemCapability.MultimodalAwareness.Motion');
}

/** Only invoked after the user enables SmartReach in shelf settings. */
export async function requestShelfSmartReach(context: common.UIAbilityContext): Promise<boolean> {
  if (!supportsShelfSmartReach()) return false;
  try {
    const result = await abilityAccessCtrl.createAtManager().requestPermissionsFromUser(context, [GESTURE_PERMISSION]);
    return result.authResults[0] === 0;
  } catch (_) {
    return false;
  }
}

export class ShelfSmartReach {
  private listening: boolean = false;
  private readonly receive: (left: boolean) => void;
  private readonly onHand = (state: motion.HoldingHandStatus): void => {
    if (!this.listening) return;
    if (state === motion.HoldingHandStatus.LEFT_HAND_HELD) this.receive(true);
    if (state === motion.HoldingHandStatus.RIGHT_HAND_HELD) this.receive(false);
  };

  constructor(receive: (left: boolean) => void) {
    this.receive = receive;
  }

  update(active: boolean): void {
    if (!active) {
      this.stop();
    } else if (!this.listening && supportsShelfSmartReach()) {
      this.listening = true;
      try {
        motion.on('holdingHandChanged', this.onHand);
      } catch (_) {
        this.listening = false;
        this.receive(false);
      }
    }
  }

  stop(): void {
    if (!this.listening) return;
    this.listening = false;
    try { motion.off('holdingHandChanged', this.onHand); } catch (_) {}
    this.receive(false);
  }
}
