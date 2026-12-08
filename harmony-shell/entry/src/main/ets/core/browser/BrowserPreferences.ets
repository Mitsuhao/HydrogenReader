import { common } from '@kit.AbilityKit';
import { preferences } from '@kit.ArkData';

export interface BrowserPreferences {
  followAppDark: boolean;
  safeBrowsing: boolean;
  httpsOnly: boolean;
  javaScript: boolean;
  adBlock: boolean;
}

const STORE = 'qing_browser';
const KEY = 'browser_preferences';

export function defaultBrowserPreferences(): BrowserPreferences {
  return { followAppDark: true, safeBrowsing: true, httpsOnly: false, javaScript: true, adBlock: true };
}

function normalizeBrowserPreferences(value: Partial<BrowserPreferences> | null): BrowserPreferences {
  const defaults = defaultBrowserPreferences();
  return {
    followAppDark: typeof value?.followAppDark === 'boolean' ? value.followAppDark : defaults.followAppDark,
    safeBrowsing: typeof value?.safeBrowsing === 'boolean' ? value.safeBrowsing : defaults.safeBrowsing,
    httpsOnly: typeof value?.httpsOnly === 'boolean' ? value.httpsOnly : defaults.httpsOnly,
    javaScript: typeof value?.javaScript === 'boolean' ? value.javaScript : defaults.javaScript,
    adBlock: typeof value?.adBlock === 'boolean' ? value.adBlock : defaults.adBlock
  };
}

export class BrowserPreferencesStore {
  private readonly context: common.UIAbilityContext;
  private pending: Promise<void> = Promise.resolve();

  constructor(context: common.UIAbilityContext) {
    this.context = context;
  }

  async load(): Promise<BrowserPreferences> {
    await this.pending;
    const store = await preferences.getPreferences(this.context, STORE);
    const raw = await store.get(KEY, '');
    if (typeof raw !== 'string' || !raw) return defaultBrowserPreferences();
    try {
      return normalizeBrowserPreferences(JSON.parse(raw) as Partial<BrowserPreferences> | null);
    } catch (_) {
      return defaultBrowserPreferences();
    }
  }

  save(value: BrowserPreferences): Promise<void> {
    const snapshot = JSON.stringify(normalizeBrowserPreferences(value));
    const task = this.pending.then(async (): Promise<void> => {
      const store = await preferences.getPreferences(this.context, STORE);
      await store.put(KEY, snapshot);
      await store.flush();
    });
    this.pending = task.catch(() => {});
    return task;
  }
}
