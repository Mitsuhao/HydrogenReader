import { common, wantAgent } from '@kit.AbilityKit';
import { deviceInfo } from '@kit.BasicServicesKit';
import { backgroundTaskManager } from '@kit.BackgroundTasksKit';

/** An independent DATA_TRANSFER task, with the system's progress notification. */
export class BookDownloadBackground {
  private taskId: number = -1;
  private starting: boolean = false;
  private attempted: boolean = false;
  private active: boolean = false;
  private context: common.UIAbilityContext | null = null;
  private info: backgroundTaskManager.ProgressInfo = { title: '正在下载书籍', fileName: '', isMute: true };
  private updatedAt: number = 0;
  private listening: boolean = false;

  supported(): boolean {
    return deviceInfo.sdkApiVersion >= 26 && typeof backgroundTaskManager.updateDataTransferProgress === 'function';
  }

  private readonly cancelled = (info: backgroundTaskManager.ContinuousTaskCancelInfo): void => {
    if (info.id !== this.taskId) return;
    this.taskId = -1;
    this.unsubscribe();
  };

  private unsubscribe(): void {
    if (!this.listening) return;
    this.listening = false;
    try { backgroundTaskManager.off('continuousTaskCancel', this.cancelled); } catch (_) {}
  }

  update(context: common.UIAbilityContext, active: boolean, foreground: boolean, label: string, fraction: number): void {
    if (!this.supported()) return;
    this.active = active;
    if (!active) {
      this.attempted = false;
      this.stop();
      return;
    }
    this.context = context;
    this.info = { title: '正在下载书籍', fileName: label, isMute: true,
      progressValue: Math.max(0, Math.min(99, Math.floor(fraction * 100))) };
    if (this.taskId >= 0) {
      const now = Date.now();
      if (now - this.updatedAt >= 2000) {
        this.updatedAt = now;
        try {
          backgroundTaskManager.updateDataTransferProgress(context, { continuousTaskId: this.taskId, progressInfo: this.info });
        } catch (_) {
          this.stop();
        }
      }
      return;
    }
    if (foreground && !this.starting && !this.attempted) void this.start(context);
  }

  private async start(context: common.UIAbilityContext): Promise<void> {
    this.starting = true;
    this.attempted = true;
    try {
      const agent = await wantAgent.getWantAgent({
        wants: [{ bundleName: context.abilityInfo.bundleName, abilityName: context.abilityInfo.name }],
        actionType: wantAgent.OperationType.START_ABILITY,
        requestCode: 26001,
        wantAgentFlags: [wantAgent.WantAgentFlags.UPDATE_PRESENT_FLAG]
      });
      if (!this.active) return;
      const request = new backgroundTaskManager.ContinuousTaskRequest();
      request.backgroundTaskModes = [backgroundTaskManager.BackgroundTaskMode.MODE_DATA_TRANSFER];
      request.backgroundTaskSubmodes = [backgroundTaskManager.BackgroundTaskSubmode.SUBMODE_LIVE_VIEW_NOTIFICATION];
      request.wantAgent = agent;
      request.progressInfo = this.info;
      const result = await backgroundTaskManager.startBackgroundRunning(context, request);
      this.taskId = result.continuousTaskId ?? -1;
      this.updatedAt = Date.now();
      if (!this.active) {
        this.stop();
      } else if (this.taskId >= 0) {
        backgroundTaskManager.on('continuousTaskCancel', this.cancelled);
        this.listening = true;
      }
    } catch (_) {
      this.stop();
    } finally {
      this.starting = false;
    }
  }

  private stop(): void {
    const id = this.taskId;
    const context = this.context;
    this.taskId = -1;
    this.unsubscribe();
    if (id >= 0 && context !== null) {
      void backgroundTaskManager.stopBackgroundRunning(context, id).catch(() => {});
    }
  }
}
