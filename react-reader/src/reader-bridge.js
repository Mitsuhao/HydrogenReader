// Each document has its own request IDs, so replies from before a reload are ignored.
const prefix = Date.now().toString(36) + Math.random().toString(36).slice(2);
let sequence = 0;
const pending = new Map();

export const hasReaderBridge = typeof window.LegadoReaderNative?.dispatch === 'function';

if (hasReaderBridge) {
  window.LegadoReaderReceive = (id, json) => {
    const request = pending.get(id);
    if (!request) return;
    clearTimeout(request.timer);
    pending.delete(id);
    try {
      const result = JSON.parse(json);
      if (result.ok === true) request.resolve(result.value);
      else request.reject(new Error(result.error || '原生阅读请求失败'));
    } catch (error) {
      request.reject(error);
    }
  };
}

export function requestReader(method, params) {
  return new Promise((resolve, reject) => {
    const id = prefix + '_' + (++sequence);
    // 文件选择器由用户控制，等待选择期间不启动网络请求的超时计时。
    const timer = method === 'importLocal' ? undefined : setTimeout(() => {
      pending.delete(id);
      reject(new Error('等待书源响应超时'));
    }, 120000);
    pending.set(id, { resolve, reject, timer });
    try {
      const accepted = window.LegadoReaderNative.dispatch(JSON.stringify({ ...params, id, method }));
      if (!accepted) throw new Error('阅读桥尚未就绪，请重试');
    } catch (error) {
      clearTimeout(timer);
      pending.delete(id);
      reject(error);
    }
  });
}
