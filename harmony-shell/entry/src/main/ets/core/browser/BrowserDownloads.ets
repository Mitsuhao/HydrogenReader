import { common } from '@kit.AbilityKit';
import { fileIo, picker } from '@kit.CoreFileKit';
import { webview } from '@kit.ArkWeb';

export interface BrowserDownloadRecord {
  id: string;
  name: string;
  status: string;
  received: number;
  total: number;
}

type DownloadListener = (records: BrowserDownloadRecord[], message: string) => void;

function safeDownloadName(input: string): string {
  const safe = input.replace(/[\u0000-\u001f\u007f\u202a-\u202e\u2066-\u2069/\\:*?"<>|]/g, '_')
    .trim().replace(/^\.+|[. ]+$/g, '');
  if (!safe) return 'download';
  // Keep a short extension when truncating multibyte names for the system picker.
  const chars = Array.from(safe);
  const extension = safe.match(/\.[A-Za-z0-9]{1,12}$/)?.[0] ?? '';
  return chars.length > 60 ? `${chars.slice(0, 60 - extension.length).join('')}${extension}` : safe;
}

function ownedDownloadId(id: string): boolean {
  return /^\d{1,16}-\d{1,12}$/.test(id);
}

/** Tracks downloads created by a specific browser controller, never by the app's rule or login WebViews. */
export class BrowserDownloads {
  private context: common.UIAbilityContext | null = null;
  private directory: string = '';
  private records: BrowserDownloadRecord[] = [];
  private message: string = '';
  private listeners: Set<DownloadListener> = new Set<DownloadListener>();
  private active: Map<string, webview.WebDownloadItem> = new Map<string, webview.WebDownloadItem>();
  private recordIds: Map<string, string> = new Map<string, string>();
  private attached: WeakMap<webview.WebviewController, webview.WebDownloadDelegate> =
    new WeakMap<webview.WebviewController, webview.WebDownloadDelegate>();
  private heldExports: Set<string> = new Set<string>();

  attach(controller: webview.WebviewController, context: common.UIAbilityContext): void {
    this.initialize(context);
    if (this.attached.has(controller)) return;
    const delegate = new webview.WebDownloadDelegate();
    delegate.onBeforeDownload((item: webview.WebDownloadItem): void => this.begin(item));
    delegate.onDownloadUpdated((item: webview.WebDownloadItem): void => this.updated(item));
    delegate.onDownloadFinish((item: webview.WebDownloadItem): void => this.settle(item, 'complete'));
    delegate.onDownloadFailed((item: webview.WebDownloadItem): void => this.settle(item, 'failed'));
    controller.setDownloadDelegate(delegate);
    this.attached.set(controller, delegate);
  }

  load(context: common.UIAbilityContext): void {
    this.initialize(context);
  }

  subscribe(listener: DownloadListener): () => void {
    this.listeners.add(listener);
    listener(this.records.slice(), this.message);
    return (): void => { this.listeners.delete(listener); };
  }

  cancel(id: string): void {
    const item = this.active.get(id);
    if (item === undefined) return;
    try {
      item.cancel();
      this.settle(item, 'cancelled');
    } catch (_) {
      this.publish('无法取消此下载');
    }
  }

  remove(id: string): boolean {
    if (!ownedDownloadId(id) || this.active.has(id) || this.heldExports.has(id)) return false;
    const record = this.records.find((entry: BrowserDownloadRecord): boolean => entry.id === id);
    if (!record) return false;
    try {
      this.removePayload(id);
      this.records = this.records.filter((entry: BrowserDownloadRecord): boolean => entry.id !== id);
      this.saveRecords();
      this.publish('已删除下载记录和应用内文件');
      return true;
    } catch (_) {
      this.publish('无法删除下载文件或保存下载记录');
      return false;
    }
  }

  async exportFile(id: string): Promise<boolean> {
    const record = this.records.find((entry: BrowserDownloadRecord): boolean => entry.id === id);
    const context = this.context;
    if (!record || record.status !== 'complete' || context === null || this.heldExports.has(id)) return false;
    this.heldExports.add(id);
    let input: fileIo.File | null = null;
    let output: fileIo.File | null = null;
    try {
      const options = new picker.DocumentSaveOptions();
      options.newFileNames = [record.name];
      const selected = await new picker.DocumentViewPicker(context).save(options);
      if (selected.length === 0) return false;
      input = await fileIo.open(this.payload(record.id), fileIo.OpenMode.READ_ONLY);
      output = await fileIo.open(selected[0], fileIo.OpenMode.WRITE_ONLY | fileIo.OpenMode.TRUNC);
      await fileIo.copyFile(input.fd, output.fd);
      await fileIo.fsync(output.fd);
      this.publish('文件已保存');
      return true;
    } finally {
      this.heldExports.delete(id);
      if (input !== null) fileIo.closeSync(input);
      if (output !== null) fileIo.closeSync(output);
    }
  }

  private initialize(context: common.UIAbilityContext): void {
    if (this.context !== null) return;
    this.directory = `${context.filesDir}/browser_downloads`;
    if (!fileIo.accessSync(this.directory)) fileIo.mkdirSync(this.directory, true);
    this.context = context;
    const manifest = `${this.directory}/records.json`;
    try {
      if (fileIo.accessSync(manifest)) {
        const saved = JSON.parse(fileIo.readTextSync(manifest)) as BrowserDownloadRecord[];
        if (Array.isArray(saved)) {
          const known = new Set<string>();
          for (const raw of saved) {
            if (!raw || typeof raw.id !== 'string' || !ownedDownloadId(raw.id) || known.has(raw.id) ||
              typeof raw.name !== 'string') continue;
            known.add(raw.id);
            const status = raw.status === 'complete' && fileIo.accessSync(this.payload(raw.id)) ? 'complete' :
              raw.status === 'cancelled' ? 'cancelled' : 'failed';
            const received = this.nonnegative(raw.received);
            const total = this.nonnegative(raw.total);
            this.records.push({ id: raw.id, name: safeDownloadName(raw.name), status: status, received: received, total: total });
            if (status !== 'complete') this.removePayload(raw.id);
          }
          this.saveRecords();
        }
      }
    } catch (_) {
      this.message = '无法完整读取下载记录';
    }
    this.publish(this.message);
  }

  private begin(item: webview.WebDownloadItem): void {
    const guid = item.getGuid();
    if (this.recordIds.has(guid)) return;
    const url = item.getUrl();
    if (!/^(?:https?:\/\/|blob:https?:\/\/)/i.test(url)) {
      item.cancel();
      this.publish('此链接类型暂不支持下载');
      return;
    }
    const id = `${Date.now()}-${Math.floor(Math.random() * 1000000000)}`;
    const record: BrowserDownloadRecord = { id: id, name: safeDownloadName(item.getSuggestedFileName()),
      status: 'active', received: 0, total: this.nonnegative(item.getTotalBytes()) };
    this.records.unshift(record);
    this.active.set(id, item);
    this.recordIds.set(guid, id);
    try {
      this.saveRecords();
      item.start(this.payload(id));
      if (this.active.has(id)) this.publish(`开始下载 ${record.name}`);
    } catch (_) {
      this.settle(item, 'failed');
      try { item.cancel(); } catch (_) { /* The engine may already have stopped this item. */ }
    }
  }

  private updated(item: webview.WebDownloadItem): void {
    const id = this.recordIds.get(item.getGuid());
    if (!id || !this.active.has(id)) return;
    const previous = this.records.find((entry: BrowserDownloadRecord): boolean => entry.id === id);
    if (!previous) return;
    const received = this.nonnegative(item.getReceivedBytes());
    const total = this.nonnegative(item.getTotalBytes());
    const step = total > 0 ? Math.max(1, Math.floor(total / 100)) : 262144;
    if (total === previous.total && received < previous.received + step) return;
    this.replace({ id: id, name: previous.name, status: 'active', received: received, total: total });
    this.publish(this.message);
  }

  private settle(item: webview.WebDownloadItem, status: string): void {
    const guid = item.getGuid();
    const id = this.recordIds.get(guid);
    if (!id) return;
    const previous = this.records.find((entry: BrowserDownloadRecord): boolean => entry.id === id);
    this.active.delete(id);
    this.recordIds.delete(guid);
    if (!previous) return;
    if (status === 'failed' && item.getState() === webview.WebDownloadState.CANCELED) status = 'cancelled';
    try {
      if (status === 'complete' && !fileIo.accessSync(this.payload(id))) status = 'failed';
      const received = status === 'complete' ? fileIo.statSync(this.payload(id)).size : this.nonnegative(item.getReceivedBytes());
      this.replace({ id: id, name: previous.name, status: status, received: received,
        total: status === 'complete' ? received : this.nonnegative(item.getTotalBytes()) });
      this.saveRecords();
      if (status !== 'complete') this.removePayload(id);
      const message = status === 'complete' ? '下载完成' : status === 'cancelled' ? '已取消下载' : '下载失败';
      this.publish(`${message} ${previous.name}`);
    } catch (_) {
      this.publish('无法保存下载状态');
    }
  }

  private replace(record: BrowserDownloadRecord): void {
    this.records = this.records.map((other: BrowserDownloadRecord): BrowserDownloadRecord => other.id === record.id ? record : other);
  }

  private payload(id: string): string {
    return `${this.directory}/download-${id}.bin`;
  }

  private removePayload(id: string): void {
    if (!ownedDownloadId(id)) return;
    const path = this.payload(id);
    for (const owned of [path, `${path}.crdownload`, `${path}.tmp`]) {
      if (fileIo.accessSync(owned)) fileIo.unlinkSync(owned);
    }
  }

  private saveRecords(): void {
    const path = `${this.directory}/records.tmp`;
    const file = fileIo.openSync(path, fileIo.OpenMode.CREATE | fileIo.OpenMode.WRITE_ONLY | fileIo.OpenMode.TRUNC);
    try {
      fileIo.writeSync(file.fd, JSON.stringify(this.records));
    } finally {
      fileIo.closeSync(file);
    }
    fileIo.renameSync(path, `${this.directory}/records.json`);
  }

  private nonnegative(value: number): number {
    return Number.isFinite(value) && value >= 0 ? Math.floor(value) : 0;
  }

  private publish(message: string): void {
    this.message = message;
    const snapshot = this.records.slice();
    this.listeners.forEach((listener: DownloadListener): void => { listener(snapshot, message); });
  }
}

const browserDownloadService = new BrowserDownloads();

export function browserDownloads(): BrowserDownloads {
  return browserDownloadService;
}
