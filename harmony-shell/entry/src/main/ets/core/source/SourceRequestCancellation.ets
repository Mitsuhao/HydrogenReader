/** 由当前图片页独占，仅在传输期间持有原生取消函数。 */
export class SourceRequestCancellation {
  private cancelled: boolean = false;
  private abortNative: (() => void) | null = null;

  isCancelled(): boolean {
    return this.cancelled;
  }

  check(): void {
    if (this.cancelled) throw new Error('图片请求已取消');
  }

  bind(abortNative: (() => void) | null): void {
    this.abortNative = abortNative;
    if (this.cancelled) this.abort();
  }

  cancel(): void {
    this.cancelled = true;
    this.abort();
  }

  private abort(): void {
    const abortNative = this.abortNative;
    this.abortNative = null;
    try {
      abortNative?.();
    } catch (_) {
      // 传输可能已结束，后续检查仍会拦截其结果。
    }
  }
}
