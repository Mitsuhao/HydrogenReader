import { window } from '@kit.ArkUI';
import { common } from '@kit.AbilityKit';

export const READER_SYSTEM_BAR_OWNER: string = 'legadoReaderSystemBarOwner';

function systemBarInk(background: string): string {
  const rgb: string = background.slice(-6);
  const red: number = Number.parseInt(rgb.slice(0, 2), 16);
  const green: number = Number.parseInt(rgb.slice(2, 4), 16);
  const blue: number = Number.parseInt(rgb.slice(4, 6), 16);
  return red * 0.299 + green * 0.587 + blue * 0.114 < 145 ? '#FFFFFFFF' : '#FF000000';
}

/** Applies reader-only window preferences in route order, including on quick exits. */
export class ReaderWindowSettings {
  private pending: Promise<void> = Promise.resolve();
  private activeWindow: window.Window | null = null;
  private originalOrientation: window.Orientation = window.Orientation.UNSPECIFIED;
  private originalKeepAwake: boolean = false;
  private orientationChanged: boolean = false;
  private keepAwakeChanged: boolean = false;
  private originalBrightness: number = -1;
  private appliedBrightness: number = -1;
  private statusHidden: boolean = false;
  private navigationHidden: boolean = false;
  private fullscreenVideo: boolean = false;
  private originalBarProperties: window.SystemBarProperties | null = null;
  private barInk: string = '';

  update(context: common.UIAbilityContext, reading: boolean, orientation: number,
    keepAwake: boolean, hideStatus: boolean, hideNavigation: boolean, background: string = '',
    fullscreenVideo: boolean = false,
    reapplyFullscreen: boolean = false, brightness: number = -1): Promise<void> {
    const work = this.pending.then(async (): Promise<void> => {
      if (reading && this.activeWindow === null && (background || orientation !== 0 || keepAwake || hideStatus || hideNavigation || brightness !== -1)) {
        const mainWindow = await window.getLastWindow(context);
        this.originalOrientation = mainWindow.getPreferredOrientation();
        const properties = mainWindow.getWindowProperties();
        this.originalKeepAwake = properties.isKeepScreenOn;
        this.originalBrightness = properties.brightness ?? -1;
        this.appliedBrightness = this.originalBrightness;
        this.activeWindow = mainWindow;
      }
      const mainWindow = this.activeWindow;
      if (mainWindow === null) return;

      const forceOrientation = reading && orientation !== 0;
      if (forceOrientation || this.orientationChanged) {
        const next = forceOrientation ? (orientation === 3 ? window.Orientation.AUTO_ROTATION :
          orientation === 2 ? window.Orientation.LANDSCAPE : window.Orientation.PORTRAIT) :
          this.originalOrientation;
        if (mainWindow.getPreferredOrientation() !== next) await mainWindow.setPreferredOrientation(next);
        this.orientationChanged = forceOrientation;
      }
      const keep = reading && keepAwake;
      if (keep !== this.keepAwakeChanged) {
        await mainWindow.setWindowKeepScreenOn(keep || this.originalKeepAwake);
        this.keepAwakeChanged = keep;
      }
      const status = reading && (hideStatus || fullscreenVideo);
      const navigation = reading && (hideNavigation || fullscreenVideo);
      const video = reading && fullscreenVideo;
      if (reading && background) {
        const ink: string = systemBarInk(background);
        if (ink !== this.barInk) {
          if (this.originalBarProperties === null) {
            this.originalBarProperties = mainWindow.getWindowSystemBarProperties();
            AppStorage.setOrCreate(READER_SYSTEM_BAR_OWNER, true);
          }
          await mainWindow.setWindowSystemBarProperties({
            statusBarColor: '#00000000', navigationBarColor: '#00000000',
            statusBarContentColor: ink, navigationBarContentColor: ink
          });
          this.barInk = ink;
        }
      }
      let visibilityFailed = false;
      if (status !== this.statusHidden || navigation !== this.navigationHidden || video !== this.fullscreenVideo ||
        (video && reapplyFullscreen)) {
        const visible: Array<'status' | 'navigation'> = [];
        if (!status) visible.push('status');
        if (!navigation) visible.push('navigation');
        try {
          await mainWindow.setWindowSystemBarEnable(visible);
          this.statusHidden = status;
          this.navigationHidden = navigation;
        } catch (_) {
          const statusApplied = await mainWindow.setSpecificSystemBarEnabled('status', !status, false)
            .then(() => true, () => false);
          const navigationApplied = await mainWindow.setSpecificSystemBarEnabled('navigation', !navigation, false)
            .then(() => true, () => false);
          if (statusApplied) this.statusHidden = status;
          if (navigationApplied) this.navigationHidden = navigation;
          visibilityFailed = !statusApplied || !navigationApplied;
        }
        // The three-button bar and gesture indicator have separate WindowManager APIs.
        await mainWindow.setSpecificSystemBarEnabled('navigationIndicator', !navigation, false).catch(() => {});
        if (!visibilityFailed) this.fullscreenVideo = video;
      }
      const nextBrightness = reading ? brightness : this.originalBrightness;
      let brightnessFailed = false;
      if (nextBrightness !== this.appliedBrightness) {
        brightnessFailed = await mainWindow.setWindowBrightness(nextBrightness).then(() => false, () => true);
        if (!brightnessFailed) this.appliedBrightness = nextBrightness;
      }
      if (!reading) {
        try {
          if (this.originalBarProperties !== null) {
            await mainWindow.setWindowSystemBarProperties(this.originalBarProperties);
          }
        } finally {
          if (this.originalBarProperties !== null) AppStorage.setOrCreate(READER_SYSTEM_BAR_OWNER, false);
          this.originalBarProperties = null;
          this.barInk = '';
          if (!visibilityFailed && !brightnessFailed) this.activeWindow = null;
        }
      }
      if (visibilityFailed) throw new Error('无法设置系统栏可见性');
      if (brightnessFailed) throw new Error('无法设置屏幕亮度');
    });
    this.pending = work.catch(() => {});
    return work;
  }
}
