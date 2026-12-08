import { common } from '@kit.AbilityKit';
import { preferences } from '@kit.ArkData';

const STORE = 'legado_subscription_display';
const KEY = 'columns';
export const DEFAULT_SUBSCRIPTION_COLUMNS = 3;
export const SUBSCRIPTION_COLUMN_OPTIONS: number[] = [2, 3, 4, 5, 6];

export function normalizeSubscriptionColumns(value: number): number {
  return SUBSCRIPTION_COLUMN_OPTIONS.includes(value) ? value : DEFAULT_SUBSCRIPTION_COLUMNS;
}

export class SubscriptionDisplayStore {
  private readonly context: common.UIAbilityContext;

  constructor(context: common.UIAbilityContext) {
    this.context = context;
  }

  async load(): Promise<number> {
    const store = await preferences.getPreferences(this.context, STORE);
    return normalizeSubscriptionColumns(store.getSync(KEY, DEFAULT_SUBSCRIPTION_COLUMNS) as number);
  }

  async save(columns: number): Promise<void> {
    const store = await preferences.getPreferences(this.context, STORE);
    const previous = store.getSync(KEY, DEFAULT_SUBSCRIPTION_COLUMNS);
    store.putSync(KEY, normalizeSubscriptionColumns(columns));
    try {
      await store.flush();
    } catch (error) {
      store.putSync(KEY, previous);
      throw new Error(error instanceof Error ? error.message : String(error));
    }
  }
}
