import { AbilityConstant, Configuration, ConfigurationConstant, UIAbility, Want } from '@kit.AbilityKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { display, window } from '@kit.ArkUI';
import { BusinessError } from '@kit.BasicServicesKit';
import { NativeAudioService } from '../core/media/NativeAudioService';
import { SYSTEM_DARK_MODE_KEY } from '../core/book/ReaderPalette';
import { READER_SYSTEM_BAR_OWNER } from '../core/book/ReaderWindowSettings';
import { initialWindowOrientationEvent, WindowOrientationMotion } from '../core/WindowOrientationMotion';
import { SHELF_FOREGROUND } from '../core/book/ShelfSmartReach';
import { ShelfStartup } from '../core/book/ShelfStartup';
import { appSizeClass } from '../core/book/AppResponsive';
import { APP_WINDOW_DISPLAY_ID } from '../core/AdaptiveScrollFrameRate';

const LOG_DOMAIN: number = 0x0000;
const LOG_TAG: string = 'LegadoEEntry';

/** 应用主入口：负责窗口、系统栏和 ArkUI 页面，不承载阅读业务。 */
export default class EntryAbility extends UIAbility {
  private mainWindow: window.Window | null = null;
  private previewReader: boolean = false;
  private windowStageGeneration: number = 0;
  // Matches the 54 vp control position before the first avoid-area sample.
  private lastVisibleTopInset: number = 39;
  private readonly orientationMotion: WindowOrientationMotion = new WindowOrientationMotion();
  private observingRotation: boolean = false;
  private observingFoldStatus: boolean = false;
  private observingDisplay: boolean = false;
  private readonly onDisplayIdChange = (id: number): void => { AppStorage.setOrCreate(APP_WINDOW_DISPLAY_ID, id); };
  private readonly onFoldStatusChange = (status: display.FoldStatus): void => {
    AppStorage.setOrCreate('legadoFoldStatus', status as number);
    this.updatePageInset();
    hilog.info(LOG_DOMAIN, LOG_TAG, `Fold status changed. status=${status}`);
  };
  private readonly onAvoidAreaChange = (): void => { this.updatePageInset(); };
  private readonly onWindowSizeChange = (size: window.Size): void => {
    this.updatePageInset(size);
    this.publishWindowOrientation(size.width, size.height);
  };
  private readonly onRotationChange = (change: window.RotationChangeInfo): void => {
    // Leave WILL_ROTATE untouched. The system owns the main window's geometry and rotation animation.
    if (change.type !== window.RotationChangeType.WINDOW_DID_ROTATE) return;
    const frame = this.mainWindow?.getWindowProperties().windowRect;
    if (frame === undefined) return;
    this.updatePageInset(frame);
    this.publishWindowOrientation(frame.width, frame.height, change.orientation);
  };

  onCreate(want: Want, launchParam: AbilityConstant.LaunchParam): void {
    // 日常入口使用 ArkUI，调试包可以显式打开 React 阅读页。
    this.previewReader = this.context.applicationInfo.debug && want.parameters?.reactPreview === true;
    this.syncAppearance(this.context.config.colorMode);
    NativeAudioService.shared.configure(this.context);
    hilog.info(LOG_DOMAIN, LOG_TAG, 'EntryAbility created.');
  }

  onDestroy(): void {
    NativeAudioService.shared.stop();
    hilog.info(LOG_DOMAIN, LOG_TAG, 'EntryAbility destroyed.');
  }

  onWindowStageCreate(windowStage: window.WindowStage): void {
    this.orientationMotion.resetGeometry();
    AppStorage.setOrCreate('legadoWindowOrientationEvent', initialWindowOrientationEvent());
    AppStorage.setOrCreate(APP_WINDOW_DISPLAY_ID, -1);
    this.observeFoldStatus();
    // 异步获取窗口，避免同步接口异常直接中断 Ability 启动。
    const geometry = windowStage.getMainWindow()
      .then((mainWindow: window.Window) => {
        this.mainWindow = mainWindow;
        this.updatePageInset();
        // Let the window draw behind system bars. Page controls use a separate, stable inset.
        return mainWindow.setWindowLayoutFullScreen(true);
      })
      .then(() => {
        this.updatePageInset();
        this.mainWindow?.on('avoidAreaChange', this.onAvoidAreaChange);
        this.mainWindow?.on('windowSizeChange', this.onWindowSizeChange);
        this.observeWindowRotation();
        this.observeWindowDisplay();
        this.syncAppearance(this.context.config.colorMode);
        hilog.info(LOG_DOMAIN, LOG_TAG, 'Full-screen layout enabled.');
      })
      .catch((error: BusinessError) => {
        hilog.error(LOG_DOMAIN, LOG_TAG,
          `Failed to enable full-screen layout. code=${error.code}, message=${error.message}`);
      });

    const generation = ++this.windowStageGeneration;
    const launchPage = this.previewReader ? 'pages/ReaderPreview' : 'pages/Index';
    const startup = this.previewReader ? Promise.resolve(null) : ShelfStartup.read(this.context);
    void Promise.all([startup, geometry]).then((results): void => {
      if (this.windowStageGeneration !== generation) return;
      ShelfStartup.stage(results[0]);
      windowStage.loadContent(launchPage, (error) => {
        if (error.code) {
          ShelfStartup.stage(null);
          hilog.error(LOG_DOMAIN, LOG_TAG,
            `Failed to load page. code=${error.code}, message=${error.message}`);
          return;
        }
        hilog.info(LOG_DOMAIN, LOG_TAG, 'Launch page loaded successfully.');
      });
    });
  }

  private observeWindowRotation(): void {
    const mainWindow = this.mainWindow;
    if (mainWindow === null) return;
    const frame = mainWindow.getWindowProperties().windowRect;
    this.publishWindowOrientation(frame.width, frame.height);
    try {
      mainWindow.on('rotationChange', this.onRotationChange);
      this.observingRotation = true;
    } catch (error) {
      const failure = error as BusinessError;
      hilog.info(LOG_DOMAIN, LOG_TAG, `Window rotation event unavailable. code=${failure.code}`);
    }
  }

  private observeWindowDisplay(): void {
    const mainWindow = this.mainWindow;
    if (mainWindow === null) return;
    try {
      this.onDisplayIdChange(mainWindow.getWindowProperties().displayId ?? -1);
      mainWindow.on('displayIdChange', this.onDisplayIdChange);
      this.observingDisplay = true;
    } catch (_) {
      // The initial or default display remains available on devices without this event.
    }
  }

  /** 折叠屏姿态（展开/折叠/悬停）会改变可用面积，窗口宽度本身由 windowSizeChange 兜底。 */
  private observeFoldStatus(): void {
    try {
      AppStorage.setOrCreate('legadoFoldStatus', display.getFoldStatus() as number);
    } catch (error) {
      const failure = error as BusinessError;
      AppStorage.setOrCreate('legadoFoldStatus', 0);
      hilog.info(LOG_DOMAIN, LOG_TAG, `Fold status unavailable. code=${failure.code}`);
    }
    try {
      display.on('foldStatusChange', this.onFoldStatusChange);
      this.observingFoldStatus = true;
    } catch (error) {
      const failure = error as BusinessError;
      hilog.info(LOG_DOMAIN, LOG_TAG, `Fold status event unavailable. code=${failure.code}`);
    }
  }

  private publishWindowOrientation(width: number, height: number, orientation: number = -1): void {
    let fullScreen: boolean = false;
    try {
      fullScreen = this.mainWindow?.getWindowStatus() === window.WindowStatusType.FULL_SCREEN;
    } catch (_) {
      // A window that cannot report its mode still uses native rotation events when supported.
    }
    const event = this.orientationMotion.observe(width, height, fullScreen, orientation);
    if (event !== null) AppStorage.setOrCreate('legadoWindowOrientationEvent', event);
  }

  private updatePageInset(size?: window.Size): void {
    const mainWindow = this.mainWindow;
    if (mainWindow === null) return;
    const system = mainWindow.getWindowAvoidArea(window.AvoidAreaType.TYPE_SYSTEM);
    const cutout = mainWindow.getWindowAvoidArea(window.AvoidAreaType.TYPE_CUTOUT).topRect.height;
    const ui = mainWindow.getUIContext();
    const frame = size ?? mainWindow.getWindowProperties().windowRect;
    AppStorage.setOrCreate('legadoWindowWidth', ui.px2vp(frame.width));
    AppStorage.setOrCreate('legadoWindowSizeClass', appSizeClass(ui.px2vp(frame.width)));
    AppStorage.setOrCreate('legadoWindowHeight', ui.px2vp(frame.height));
    const inset = Math.max(0, Math.ceil(ui.px2vp(Math.max(system.topRect.height, cutout))));
    if (system.topRect.height > 0 && inset > 0) this.lastVisibleTopInset = inset;
    AppStorage.setOrCreate('legadoReaderTopInset', inset);
    const controlTop = Math.max(54, Math.max(this.lastVisibleTopInset, inset) + 15);
    // ArkUI already starts the page below the active top avoid area.
    AppStorage.setOrCreate('legadoPageTopInset', controlTop - inset);
    AppStorage.setOrCreate('legadoPageBottomInset', Math.ceil(ui.px2vp(system.bottomRect.height)));
    const navigation = mainWindow.getWindowAvoidArea(window.AvoidAreaType.TYPE_NAVIGATION_INDICATOR);
    AppStorage.setOrCreate('legadoReaderNavigationInset', Math.ceil(ui.px2vp(navigation.bottomRect.height)));
    const keyboard = mainWindow.getWindowAvoidArea(window.AvoidAreaType.TYPE_KEYBOARD);
    AppStorage.setOrCreate('legadoKeyboardVisible', keyboard.bottomRect.height > 0);
  }

  onForeground(): void {
    AppStorage.setOrCreate(SHELF_FOREGROUND, true);
    this.syncAppearance(this.context.config.colorMode);
  }

  onBackground(): void {
    AppStorage.setOrCreate(SHELF_FOREGROUND, false);
  }

  onConfigurationUpdate(newConfig: Configuration): void {
    this.syncAppearance(newConfig.colorMode);
  }

  private syncAppearance(colorMode?: ConfigurationConstant.ColorMode): void {
    // Partial configuration updates must not reset an already applied appearance.
    if (colorMode !== ConfigurationConstant.ColorMode.COLOR_MODE_DARK &&
      colorMode !== ConfigurationConstant.ColorMode.COLOR_MODE_LIGHT) return;
    AppStorage.setOrCreate(SYSTEM_DARK_MODE_KEY, colorMode === ConfigurationConstant.ColorMode.COLOR_MODE_DARK);
    this.updateSystemBarColors(colorMode);
  }

  private updateSystemBarColors(colorMode?: ConfigurationConstant.ColorMode): void {
    if (!this.mainWindow || AppStorage.get<boolean>(READER_SYSTEM_BAR_OWNER) === true) {
      return;
    }

    const isDark: boolean = colorMode === ConfigurationConstant.ColorMode.COLOR_MODE_DARK;
    const contentColor: string = isDark ? '#FFFFFFFF' : '#FF000000';
    this.mainWindow.setWindowSystemBarProperties({
      // 系统栏透明，避免全屏 WebView 顶部出现不透明色块。
      statusBarColor: '#00000000',
      navigationBarColor: '#00000000',
      statusBarContentColor: contentColor,
      navigationBarContentColor: contentColor
    }).catch((error: BusinessError) => {
      hilog.error(LOG_DOMAIN, LOG_TAG,
        `Failed to update system bars. code=${error.code}, message=${error.message}`);
    });
  }

  onWindowStageDestroy(): void {
    this.windowStageGeneration++;
    ShelfStartup.stage(null);
    if (this.observingFoldStatus) {
      try {
        display.off('foldStatusChange', this.onFoldStatusChange);
      } catch (error) {
        const failure = error as BusinessError;
        hilog.info(LOG_DOMAIN, LOG_TAG, `Unable to remove fold status listener. code=${failure.code}`);
      }
      this.observingFoldStatus = false;
    }
    this.mainWindow?.off('avoidAreaChange', this.onAvoidAreaChange);
    this.mainWindow?.off('windowSizeChange', this.onWindowSizeChange);
    if (this.observingRotation) {
      try {
        this.mainWindow?.off('rotationChange', this.onRotationChange);
      } catch (error) {
        const failure = error as BusinessError;
        hilog.info(LOG_DOMAIN, LOG_TAG, `Unable to remove window rotation listener. code=${failure.code}`);
      }
      this.observingRotation = false;
    }
    if (this.observingDisplay) {
      try { this.mainWindow?.off('displayIdChange', this.onDisplayIdChange); } catch (_) {}
      this.observingDisplay = false;
    }
    this.mainWindow = null;
    hilog.info(LOG_DOMAIN, LOG_TAG, 'Window stage destroyed.');
  }
}
