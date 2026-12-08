import { common } from '@kit.AbilityKit';
import { preferences } from '@kit.ArkData';
import { applyResponseCookie, copySourceAuth, emptySourceAuth, mergeCookies, mergeSessionCookies,
  parseLoginHeader, parseSourceAuth, removeCookieJarNames, SourceAuthSnapshot, SourceCookieSeparation,
  SourceCookieUpdate, splitSessionCookies, mergeWebCookie } from './BookSourceAuth';
import { getSourceAndroidId } from './BookSourceIdentity';

const STORE_NAME: string = 'legado_source_auth';
const KEY_PREFIX: string = 'source_auth_v1_';

/**
 * 每个书源使用独立 Preferences key，重要数据等待 flush 后才算成功。
 * 当前仅依赖应用沙盒保护，尚未实现与安卓 AES 密钥兼容；不得把本记录导入、导出或写入日志。
 */
export class BookSourceAuthStore {
  /** 仅进程内保存无 Expires／Max-Age 的响应 Cookie；进程重建后该静态表自然为空。 */
  private static sessionCookieJars: Map<string, string> = new Map<string, string>();
  private static pendingUpdates: Map<string, Promise<void>> = new Map<string, Promise<void>>();
  private static loginGenerations: Map<string, number> = new Map<string, number>();
  private readonly context: common.UIAbilityContext;

  constructor(context: common.UIAbilityContext) {
    this.context = context;
  }

  getAndroidId(sourceKey: string) {
    return getSourceAndroidId(this.context, sourceKey);
  }

  private storageKey(sourceKey: string): string {
    if (sourceKey.trim().length === 0) {
      throw new Error('书源地址不能为空，无法隔离登录状态');
    }
    return KEY_PREFIX + encodeURIComponent(sourceKey);
  }

  private async preferences(): Promise<preferences.Preferences> {
    return preferences.getPreferences(this.context, STORE_NAME);
  }

  /** 同源读改写和旧记录迁移共用队列，不阻塞其他书源的操作。 */
  private async lock(sourceKey: string): Promise<() => void> {
    const key: string = this.storageKey(sourceKey);
    const previous: Promise<void> = BookSourceAuthStore.pendingUpdates.get(key) || Promise.resolve();
    let unlock: () => void = () => {};
    const finished: Promise<void> = new Promise<void>((resolve: () => void) => {
      unlock = resolve;
    });
    BookSourceAuthStore.pendingUpdates.set(key, finished);
    await previous;
    return () => {
      if (BookSourceAuthStore.pendingUpdates.get(key) === finished) {
        BookSourceAuthStore.pendingUpdates.delete(key);
      }
      unlock();
    };
  }

  getLoginGeneration(sourceKey: string): number {
    return BookSourceAuthStore.loginGenerations.get(this.storageKey(sourceKey)) || 0;
  }

  async load(sourceKey: string): Promise<SourceAuthSnapshot> {
    const unlock = await this.lock(sourceKey);
    try {
      return await this.read(sourceKey);
    } finally {
      unlock();
    }
  }

  private async read(sourceKey: string): Promise<SourceAuthSnapshot> {
    const store: preferences.Preferences = await this.preferences();
    const key: string = this.storageKey(sourceKey);
    const json: string = store.getSync(key, '') as string;
    let auth: SourceAuthSnapshot = json.length === 0 ? emptySourceAuth() : parseSourceAuth(json);
    // 2M-23 及更早版本曾把会话项落盘；升级后的首次读取直接丢弃这些旧会话项并修复记录。
    const migrated: SourceCookieSeparation = splitSessionCookies(auth.cookie, auth.cookieJar);
    if (migrated.sessionCookieJar !== '[]') {
      auth.cookie = migrated.persistentCookie;
      auth.cookieJar = migrated.persistentCookieJar;
      store.putSync(key, JSON.stringify(auth));
      try {
        await store.flush();
      } catch (error) {
        store.putSync(key, json);
        throw error instanceof Error ? error : new Error('书源认证记录迁移失败');
      }
    }
    const sessionJar: string = BookSourceAuthStore.sessionCookieJars.get(key) || '[]';
    if (sessionJar === '[]') return auth;
    const merged: SourceCookieUpdate = mergeSessionCookies(auth.cookie, auth.cookieJar, sessionJar);
    auth.cookie = merged.cookie;
    auth.cookieJar = merged.cookieJar;
    return auth;
  }

  private async save(sourceKey: string, auth: SourceAuthSnapshot): Promise<void> {
    const store: preferences.Preferences = await this.preferences();
    const key: string = this.storageKey(sourceKey);
    const separated: SourceCookieSeparation = splitSessionCookies(auth.cookie, auth.cookieJar);
    const persistent: SourceAuthSnapshot = copySourceAuth(auth);
    persistent.cookie = separated.persistentCookie;
    persistent.cookieJar = separated.persistentCookieJar;
    const previous: string = store.getSync(key, '') as string;
    store.putSync(key, JSON.stringify(persistent));
    try {
      await store.flush();
    } catch (error) {
      // Preferences 写入缓存先于 flush，失败后恢复本进程可见的旧快照。
      if (previous.length > 0) {
        store.putSync(key, previous);
      } else {
        store.deleteSync(key);
      }
      throw error instanceof Error ? error : new Error('书源认证状态写入失败');
    }
    if (separated.sessionCookieJar === '[]') {
      BookSourceAuthStore.sessionCookieJars.delete(key);
    } else {
      BookSourceAuthStore.sessionCookieJars.set(key, separated.sessionCookieJar);
    }
  }

  private async update(sourceKey: string, change: (auth: SourceAuthSnapshot) => void,
    generation: number = -1): Promise<void> {
    const unlock = await this.lock(sourceKey);
    try {
      if (generation >= 0 && generation !== this.getLoginGeneration(sourceKey)) {
        return;
      }
      const auth: SourceAuthSnapshot = await this.read(sourceKey);
      change(auth);
      await this.save(sourceKey, auth);
    } finally {
      unlock();
    }
  }

  async saveSnapshot(sourceKey: string, auth: SourceAuthSnapshot): Promise<void> {
    const snapshot: SourceAuthSnapshot = copySourceAuth(auth);
    const unlock = await this.lock(sourceKey);
    try {
      await this.save(sourceKey, snapshot);
    } finally {
      unlock();
    }
  }

  async saveLoginInfo(sourceKey: string, loginInfo: string): Promise<void> {
    // 保存前验证 JSON，避免表单状态损坏后覆盖上一份可用记录。
    if (loginInfo.length > 0) {
      JSON.parse(loginInfo);
    }
    await this.update(sourceKey, (auth: SourceAuthSnapshot) => {
      auth.loginInfo = loginInfo;
    });
  }

  async saveLoginHeader(sourceKey: string, loginHeader: string): Promise<void> {
    const headers: Record<string, string> = parseLoginHeader(loginHeader);
    await this.update(sourceKey, (auth: SourceAuthSnapshot) => {
      auth.loginHeader = loginHeader;
      const cookie: string = headers['Cookie'] || headers['cookie'] || '';
      if (cookie.length > 0) {
        auth.cookieJar = removeCookieJarNames(auth.cookieJar, cookie);
        auth.cookie = mergeCookies(auth.cookie, cookie);
      }
    });
  }

  async saveVariable(sourceKey: string, variable: string): Promise<void> {
    await this.update(sourceKey, (auth: SourceAuthSnapshot) => {
      auth.sourceVariable = variable;
    });
  }

  /** CookieStore.setCookie 的手工覆盖语义；网页快照必须改用 saveWebCookie，不能清空结构 jar。 */
  async setCookie(sourceKey: string, cookie: string): Promise<void> {
    await this.update(sourceKey, (auth: SourceAuthSnapshot) => {
      auth.cookie = cookie;
      auth.cookieJar = '[]';
    });
  }

  /** 合并当前网页 URL 的扁平 Cookie，保留可确定的 Domain／Path／Secure／过期元数据。 */
  async saveWebCookie(sourceKey: string, cookie: string, requestUrl: string): Promise<void> {
    await this.update(sourceKey, (auth: SourceAuthSnapshot) => {
      const update: SourceCookieUpdate = mergeWebCookie(auth.cookie, auth.cookieJar, requestUrl, cookie);
      if (!update.accepted) throw new Error('网页 Cookie 地址无效');
      auth.cookie = update.cookie;
      auth.cookieJar = update.cookieJar;
    });
  }

  /** CookieJar／replaceCookie 的同名覆盖语义。 */
  async replaceCookie(sourceKey: string, cookie: string): Promise<void> {
    await this.update(sourceKey, (auth: SourceAuthSnapshot) => {
      auth.cookieJar = removeCookieJarNames(auth.cookieJar, cookie);
      auth.cookie = mergeCookies(auth.cookie, cookie);
    });
  }

  async saveResponseCookie(sourceKey: string, setCookie: string, requestUrl: string,
    generation: number = -1): Promise<void> {
    await this.update(sourceKey, (auth: SourceAuthSnapshot) => {
      const update: SourceCookieUpdate = applyResponseCookie(auth.cookie, auth.cookieJar, setCookie, requestUrl);
      auth.cookie = update.cookie;
      auth.cookieJar = update.cookieJar;
    }, generation);
  }

  /** 退出登录只清登录信息、登录头和当前书源 Cookie，保留源变量及 source.put() 数据。 */
  async clearLogin(sourceKey: string): Promise<void> {
    const unlock = await this.lock(sourceKey);
    try {
      const auth: SourceAuthSnapshot = await this.read(sourceKey);
      auth.loginInfo = '';
      auth.loginHeader = '';
      auth.values['__cacheLoginHeader'] = '';
      auth.cookie = '';
      auth.cookieJar = '[]';
      await this.save(sourceKey, auth);
      this.invalidateLogin(sourceKey);
    } finally {
      unlock();
    }
  }

  async clearAll(sourceKey: string): Promise<void> {
    const unlock = await this.lock(sourceKey);
    try {
      const store: preferences.Preferences = await this.preferences();
      const key: string = this.storageKey(sourceKey);
      const previous: string = store.getSync(key, '') as string;
      store.deleteSync(key);
      try {
        await store.flush();
      } catch (error) {
        if (previous.length > 0) {
          store.putSync(key, previous);
        }
        throw error instanceof Error ? error : new Error('清除书源认证状态失败');
      }
      BookSourceAuthStore.sessionCookieJars.delete(key);
      this.invalidateLogin(sourceKey);
    } finally {
      unlock();
    }
  }

  /** 由已确认完成的退出操作调用，旧请求此后只能返回数据。 */
  private invalidateLogin(sourceKey: string): void {
    BookSourceAuthStore.loginGenerations.set(this.storageKey(sourceKey), this.getLoginGeneration(sourceKey) + 1);
  }
}
