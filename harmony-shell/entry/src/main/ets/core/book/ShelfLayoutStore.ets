import { common } from '@kit.AbilityKit';
import { preferences } from '@kit.ArkData';
import { emptyShelfLayout, normalizeShelfLayout, ShelfLayoutData } from './ShelfLayoutService';

const STORE_NAME: string = 'legado_shelf_layout';
const LAYOUT_KEY: string = 'layout';

/** 书架排序、分组与加入时间存储；写入失败时回滚并抛出可提示的错误。 */
export class ShelfLayoutStore {
  private readonly context: common.UIAbilityContext;

  constructor(context: common.UIAbilityContext) {
    this.context = context;
  }

  async loadLayout(): Promise<ShelfLayoutData> {
    const store: preferences.Preferences = await preferences.getPreferences(this.context, STORE_NAME);
    const json: string = store.getSync(LAYOUT_KEY, '') as string;
    if (json.length === 0) return emptyShelfLayout();
    const parsed: ShelfLayoutData = JSON.parse(json) as ShelfLayoutData;
    return normalizeShelfLayout(parsed);
  }

  async saveLayout(layout: ShelfLayoutData): Promise<void> {
    const store: preferences.Preferences = await preferences.getPreferences(this.context, STORE_NAME);
    const previous: string = store.getSync(LAYOUT_KEY, '') as string;
    store.putSync(LAYOUT_KEY, JSON.stringify(layout));
    try {
      await store.flush();
    } catch (error) {
      store.putSync(LAYOUT_KEY, previous);
      await store.flush().catch((): void => {});
      throw new Error(`书架布局保存失败：${error instanceof Error ? error.message : '请检查设备存储'}`);
    }
  }
}
