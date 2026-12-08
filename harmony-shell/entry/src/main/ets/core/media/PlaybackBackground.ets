import { common, WantAgent } from '@kit.AbilityKit';
import { backgroundTaskManager } from '@kit.BackgroundTasksKit';
import { deviceInfo } from '@kit.BasicServicesKit';

/** Shares one playback task among players without stopping an independent download task. */
export class PlaybackBackground {
  static readonly shared: PlaybackBackground = new PlaybackBackground();
  private readonly owners: Set<Object> = new Set<Object>();
  private pending: Promise<void> = Promise.resolve();
  private context: common.UIAbilityContext | null = null;
  private taskId: number = -1;

  acquire(owner: Object, context: common.UIAbilityContext, makeAgent: () => Promise<WantAgent>): Promise<void> {
    const work = this.pending.then(async (): Promise<void> => {
      if (this.owners.has(owner)) return;
      if (this.context === null) {
        const agent = await makeAgent();
        if (typeof backgroundTaskManager.ContinuousTaskRequest === 'function' && deviceInfo.sdkApiVersion >= 26) {
          const request = new backgroundTaskManager.ContinuousTaskRequest();
          request.backgroundTaskModes = [backgroundTaskManager.BackgroundTaskMode.MODE_AUDIO_PLAYBACK];
          request.backgroundTaskSubmodes = [backgroundTaskManager.BackgroundTaskSubmode.SUBMODE_NORMAL_NOTIFICATION];
          request.wantAgent = agent;
          const notification = await backgroundTaskManager.startBackgroundRunning(context, request);
          this.taskId = notification.continuousTaskId ?? -1;
          if (this.taskId < 0) throw new Error('系统未返回后台播放任务编号');
        } else {
          await backgroundTaskManager.startBackgroundRunning(context, backgroundTaskManager.BackgroundMode.AUDIO_PLAYBACK, agent);
        }
        this.context = context;
      }
      this.owners.add(owner);
    });
    this.pending = work.catch(() => {});
    return work;
  }

  release(owner: Object): Promise<void> {
    const work = this.pending.then(async (): Promise<void> => {
      if (!this.owners.delete(owner) || this.owners.size > 0 || this.context === null) return;
      const context = this.context;
      const id = this.taskId;
      this.context = null;
      this.taskId = -1;
      if (id >= 0) await backgroundTaskManager.stopBackgroundRunning(context, id);
      else await backgroundTaskManager.stopBackgroundRunning(context);
    });
    this.pending = work.catch(() => {});
    return work;
  }
}
