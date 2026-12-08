import { display, SwiperDynamicSyncScene, SwiperDynamicSyncSceneType, UIContext } from '@kit.ArkUI';
import { displaySync } from '@kit.ArkGraphics2D';
import { deviceInfo } from '@kit.BasicServicesKit';

export const APP_WINDOW_DISPLAY_ID: string = 'legadoWindowDisplayId';
const SCROLL_IDLE_MS: number = 180;
const DISPLAY_SAMPLE_MS: number = 400;
const RATE_UPDATE_MS: number = 96;

export function scrollFrameRateRange(rates: number[], speed: number): ExpectedFrameRateRange | undefined {
  const max = rates.reduce((highest: number, rate: number): number => Math.max(highest, rate), 0);
  if (max <= 60) return undefined;
  const target = speed >= 1500 ? max : speed >= 650 ? 90 : 60;
  let expected = Math.min(max, target);
  if (rates.length > 1) {
    expected = rates.reduce((candidate: number, rate: number): number =>
      rate >= target ? Math.min(candidate, rate) : candidate, max);
  }
  return { min: 0, max: max, expected: expected };
}

export class AdaptiveScrollFrameRate {
  private readonly context: () => UIContext;
  private owner: string = '';
  private sync: displaySync.DisplaySync | undefined = undefined;
  private activeRange: ExpectedFrameRateRange | undefined = undefined;
  private rates: number[] = [];
  private deadline: number = 0;
  private timer: number = -1;
  private lastMotion: number = 0;
  private speed: number = 0;
  private nextDisplaySample: number = 0;
  private nextRateUpdate: number = 0;

  constructor(context: () => UIContext) {
    this.context = context;
  }

  track(owner: string, displayId: number, delta: number, state: ScrollState): void {
    if (state === ScrollState.Idle) {
      if (this.owner === owner) this.stop();
      return;
    }
    if (!Number.isFinite(delta) || delta === 0) return;
    if (owner !== this.owner) {
      this.stop();
      this.owner = owner;
    }

    const now = Date.now();
    if (this.lastMotion > 0 && now > this.lastMotion) {
      const speed = Math.abs(delta) * 1000 / (now - this.lastMotion);
      this.speed = this.speed * 0.55 + speed * 0.45;
    }
    this.lastMotion = now;
    this.deadline = now + SCROLL_IDLE_MS;
    if (this.timer < 0) this.scheduleStop(SCROLL_IDLE_MS);
    if (now >= this.nextDisplaySample) {
      this.rates = this.readDisplayRates(displayId);
      // Older releases may report only the current rate. Sample once again after motion has started.
      this.nextDisplaySample = this.nextDisplaySample === 0 && this.rates.length <= 1 ?
        now + DISPLAY_SAMPLE_MS : Number.POSITIVE_INFINITY;
    }
    if (now >= this.nextRateUpdate) {
      this.nextRateUpdate = now + RATE_UPDATE_MS;
      this.applyRange(scrollFrameRateRange(this.rates, this.speed));
    }
  }

  animationRange(displayId: number): ExpectedFrameRateRange | undefined {
    return scrollFrameRateRange(this.readDisplayRates(displayId), 1500);
  }

  configureSwiper(id: string, displayId: number): void {
    const rates = this.readDisplayRates(displayId);
    try {
      const scenes = this.context().requireDynamicSyncScene(id) as SwiperDynamicSyncScene[];
      for (const scene of scenes) {
        const range = scrollFrameRateRange(rates, scene.type === SwiperDynamicSyncSceneType.GESTURE ? 900 : 1500);
        if (range !== undefined) scene.setFrameRateRange(range);
      }
    } catch (_) {
      // The native Swiper keeps its platform scheduling when dynamic scenes are unavailable.
    }
  }

  stop(): void {
    if (this.timer >= 0) clearTimeout(this.timer);
    this.timer = -1;
    this.stopSync();
    this.owner = '';
    this.rates = [];
    this.deadline = 0;
    this.lastMotion = 0;
    this.speed = 0;
    this.nextDisplaySample = 0;
    this.nextRateUpdate = 0;
  }

  private readDisplayRates(displayId: number): number[] {
    try {
      const screen = displayId >= 0 ? display.getDisplayByIdSync(displayId) : display.getDefaultDisplaySync();
      const supported = deviceInfo.sdkApiVersion >= 20 ? screen.supportedRefreshRates : undefined;
      const measured = Number.isFinite(screen.refreshRate) && screen.refreshRate > 0 ? [screen.refreshRate] : [];
      const rates = supported?.filter((rate: number): boolean => Number.isFinite(rate) && rate > 0) ?? [];
      return rates.length > 0 ? rates : measured;
    } catch (_) {
      return [];
    }
  }

  private applyRange(range: ExpectedFrameRateRange | undefined): void {
    if (range === undefined) {
      this.stopSync();
      return;
    }
    if (this.activeRange?.expected === range.expected && this.activeRange?.max === range.max) return;
    const running = this.sync;
    try {
      const sync = running ?? displaySync.create();
      sync.setExpectedFrameRateRange(range);
      if (running === undefined) {
        this.sync = sync;
        // DisplaySync can submit the range without subscribing to per-frame JS callbacks.
        this.context().runScopedTask((): void => sync.start());
      }
      this.activeRange = range;
    } catch (_) {
      this.stopSync();
    }
  }

  private stopSync(): void {
    try { this.sync?.stop(); } catch (_) {}
    this.sync = undefined;
    this.activeRange = undefined;
  }

  private scheduleStop(delay: number): void {
    this.timer = setTimeout(() => {
      this.timer = -1;
      const remaining = this.deadline - Date.now();
      if (remaining > 0) this.scheduleStop(remaining);
      else this.stop();
    }, delay);
  }
}
