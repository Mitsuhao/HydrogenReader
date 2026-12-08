import { common } from '@kit.AbilityKit';
import { preferences } from '@kit.ArkData';
import { cryptoFramework } from '@kit.CryptoArchitectureKit';

const STORE_NAME: string = 'legado_source_identity';
const pending: Map<string, Promise<string>> = new Map<string, Promise<string>>();

/** 每个书源只接收自己的应用标识，同一书源的并发首次读取共享一次写入。 */
export function getSourceAndroidId(context: common.UIAbilityContext, sourceKey: string): Promise<string> {
  const key: string = encodeURIComponent(sourceKey);
  if (key.length === 0) {
    return Promise.reject(new Error('书源标识缺少书源地址'));
  }
  const existing: Promise<string> | undefined = pending.get(key);
  if (existing !== undefined) {
    return existing;
  }
  const operation: Promise<string> = loadOrCreate(context, key).finally(() => {
    pending.delete(key);
  });
  pending.set(key, operation);
  return operation;
}

async function loadOrCreate(context: common.UIAbilityContext, key: string): Promise<string> {
  const store: preferences.Preferences = await preferences.getPreferences(context, STORE_NAME);
  const stored: string = store.getSync(key, '') as string;
  if (/^[0-9a-f]{16}$/.test(stored)) {
    return stored;
  }
  // Android ID 常见为 64 位十六进制字符串。使用应用随机值，不读取硬件标识。
  const bytes: Uint8Array = cryptoFramework.createRandom().generateRandomSync(8).data;
  let id: string = '';
  for (let index: number = 0; index < bytes.length; index++) {
    id += bytes[index].toString(16).padStart(2, '0');
  }
  store.putSync(key, id);
  try {
    await store.flush();
    return id;
  } catch (error) {
    // 清理 Preferences 的未持久化缓存，后续求值可以重试。
    store.deleteSync(key);
    throw error instanceof Error ? error : new Error('书源标识写入失败');
  }
}
