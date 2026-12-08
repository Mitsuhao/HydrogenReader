import { AppSymbol } from './AppSymbol';
import { common, wantAgent, WantAgent } from '@kit.AbilityKit';
import { avSession } from '@kit.AVSessionKit';
import { PiPWindow, window } from '@kit.ArkUI';
import { settings } from '@kit.BasicServicesKit';
import { media } from '@kit.MediaKit';
import { fileIo } from '@kit.CoreFileKit';
import { VideoFileCache } from '../core/media/VideoFileCache';
import { appRevealTransition } from './AppPageMotion';
import { MediaPlaybackCoverage } from '../core/media/MediaPlaybackCoverage';
import { ReaderPalette, mediaPalette } from '../core/book/ReaderPalette';
import { VisualChapter, VisualProgress, VisualStream } from '../core/media/VisualChapter';
import { NativeAudioService } from '../core/media/NativeAudioService';
import { PlaybackBackground } from '../core/media/PlaybackBackground';

@Component
export struct ChapterVideo {
  chapter!: VisualChapter;
  @Prop themeIndex: number = -1;
  @Prop @Watch('fullscreenChanged') fullscreen: boolean = false;
  @Prop followRotation: boolean = true;
  onRotation: () => void = () => {};
  onLockChanged: (locked: boolean) => void = () => {};
  onDownloadManager: (() => void) | null = null;
  onFullscreen: ((enabled: boolean) => void) | null = null;
  cacheId: string = '';
  @State private cached: boolean = false;
  @State private cacheBusy: boolean = false;
  @State private cacheMessage: string = '';
  @State private cacheActionsVisible: boolean = false;
  private cache: VideoFileCache | null = null;
  private readonly playbackCoverage = new MediaPlaybackCoverage();
  private sourceFile: fileIo.File | null = null;
  @Prop paletteOverride: ReaderPalette | null = null;
  @Prop progressAccent: ResourceColor | null = null;
  /** Reader-wide motion preference: controls appear without movement when motion is reduced. */
  @Prop reduceMotion: boolean = false;
  @Prop motionDamping: number = 2;
  @State private phase: string = 'loading';
  @State private error: string = '';
  @State private playbackPosition: number = 0;
  @State private duration: number = 0;
  @State private aspect: number = 16 / 9;
  @State private canFloat: boolean = false;
  @State private pipStage: string = 'inline';
  @State private speedChoice: number = 1;
  @State private buffering: boolean = false;
  @State private bufferPercent: number = 0;
  private readonly speeds: media.PlaybackSpeed[] = [media.PlaybackSpeed.SPEED_FORWARD_0_50_X,
    media.PlaybackSpeed.SPEED_FORWARD_1_00_X, media.PlaybackSpeed.SPEED_FORWARD_1_50_X,
    media.PlaybackSpeed.SPEED_FORWARD_2_00_X];
  private readonly speedValues: number[] = [0.5, 1, 1.5, 2];
  private pendingSpeed: number = -1;
  private speedTimer: number = -1;
  private backgroundNotice: boolean = false;
  private sessionReady: boolean = false;
  private readonly surface: XComponentController = new XComponentController();
  private progress: VisualProgress | null = null;
  private player: media.AVPlayer | null = null;
  private pip: PiPWindow.PiPController | null = null;
  private session: avSession.AVSession | null = null;
  private creatingPiP: boolean = false;
  private pipOperation: Promise<void> = Promise.resolve();
  private disposed: boolean = false;
  private attempt: number = 0;
  private timer: number = -1;
  private lastSaved: number = 0;
  private surfaceId: string = '';
  private opening: boolean = false;
  @State private controlsVisible: boolean = true;
  @State private locked: boolean = false;
  @State private scrubPreview: number = -1;
  @State private seekTarget: number = -1;
  private activeSeek: number = -1;
  private seekTimer: number = -1;
  private waitingForSeekClock: boolean = false;
  @State private gestureKind: string = '';
  @State private gestureLevel: number = 0;
  private controlsTimer: number = -1;
  private feedbackTimer: number = -1;
  private gestureWidth: number = 1;
  private gestureHeight: number = 1;
  private gestureStartX: number = 0;
  private gestureStartValue: number = 0;
  private dragging: boolean = false;
  private playerVolume: number = 1;
  private screenLevel: number = 0.5;
  private originalBrightness: number = -1;
  private brightnessWindow: window.Window | null = null;
  private brightnessWrites: Promise<void> = Promise.resolve();
  private requestedBrightness: number = -1;
  private writingBrightness: boolean = false;
  private changedBrightness: boolean = false;
  private cleanup: Promise<void> = Promise.resolve();

  aboutToAppear(): void {
    const context = this.getUIContext().getHostContext() as common.UIAbilityContext;
    this.progress = new VisualProgress(context);
    if (this.cacheId) {
      this.cache = new VideoFileCache(context);
      this.cached = this.cache.localPath(this.cacheId).length > 0;
    }
    NativeAudioService.shared.stop();
    void this.openBrightnessWindow(context);
    this.showControls();
  }

  aboutToDisappear(): void {
    this.disposed = true;
    clearTimeout(this.controlsTimer);
    clearTimeout(this.feedbackTimer);
    this.restoreBrightness();
    if (this.locked) this.onLockChanged(false);
    this.release(true);
  }

  private release(save: boolean, pipAlreadyStopped: boolean = false): void {
    this.attempt++;
    this.opening = false;
    clearTimeout(this.timer);
    clearTimeout(this.speedTimer);
    this.pendingSpeed = -1;
    this.clearSeek();
    this.scrubPreview = -1;
    this.waitingForSeekClock = false;
    this.sessionReady = false;
    this.buffering = false;
    const stopBackground = this.stopVideoBackground();
    if (save && this.phase !== 'completed' && this.playbackPosition > 0) {
      this.savePosition(this.playbackPosition);
    }
    const pip: PiPWindow.PiPController | null = this.pip;
    const player: media.AVPlayer | null = this.player;
    const sourceFile = this.sourceFile;
    this.sourceFile = null;
    const session: avSession.AVSession | null = this.session;
    this.pip = null;
    this.session = null;
    this.canFloat = false;
    this.pipStage = 'inline';
    this.creatingPiP = false;
    this.player = null;
    const pipOperation = this.pipOperation;
    this.cleanup = this.cleanup.then(async () => {
      const destroySession: Promise<void> = Promise.resolve().then(async () => {
        await session?.destroy();
      }).catch(() => {});
      if (pip !== null) {
        try { pip.setAutoStartEnabled(false); } catch (_) {}
        try { pip.off('stateChange'); } catch (_) {}
        try { pip.off('controlEvent'); } catch (_) {}
        await pipOperation;
        if (!pipAlreadyStopped) {
          try { await pip.stopPiP(); } catch (_) {}
        }
      }
      await player?.release().catch(() => {});
      if (sourceFile !== null) {
        try { fileIo.closeSync(sourceFile); } catch (_) {}
      }
      await destroySession;
      await stopBackground;
    });
  }

  private fail(message: string): void {
    if (this.disposed || this.phase === 'error') return;
    this.error = message;
    this.phase = 'error';
    this.release(true);
  }

  /** XComponent 持有视频 surface；等待原生状态事件后再 prepare/play。 */
  private async open(): Promise<void> {
    const stream: VisualStream | undefined = this.chapter.stream;
    const local = this.cache?.localPath(this.cacheId) ?? '';
    if (this.surfaceId.length === 0 || this.disposed || this.opening || this.player !== null) return;
    if (!local && stream === undefined) {
      this.fail('此视频的离线缓存已删除，联网后重新打开章节');
      return;
    }
    this.opening = true;
    const attempt: number = ++this.attempt;
    this.phase = 'loading';
    this.error = '';
    this.duration = 0;
    this.bufferPercent = 0;
    this.speedChoice = 1;
    this.canFloat = false;
    try {
      await this.cleanup;
      if (attempt !== this.attempt || this.disposed) return;
      this.timer = setTimeout(() => this.fail('视频加载超时，可重试或返回目录'), 25000);
      const player: media.AVPlayer = await media.createAVPlayer();
      if (this.attempt !== attempt || this.disposed) {
        await player.release();
        return;
      }
      this.player = player;
      player.on('error', (): void => {
        if (this.player === player) this.fail('视频无法加载，检查媒体直链和设备支持的格式后重试');
      });
      player.on('stateChange', (state: media.AVPlayerState): void => {
        if (this.player === player) this.handleState(player, state);
      });
      player.on('videoSizeChange', (width: number, height: number): void => {
        if (this.player === player) this.updateVideoSize(width, height);
      });
      player.on('timeUpdate', (position: number): void => this.updatePlaybackClock(player, position));
      player.on('bufferingUpdate', (type: media.BufferingInfoType, value: number): void => {
        if (this.player !== player) return;
        if (type === media.BufferingInfoType.BUFFERING_START) this.buffering = true;
        else if (type === media.BufferingInfoType.BUFFERING_END) this.buffering = false;
        else if (type === media.BufferingInfoType.BUFFERING_PERCENT && Number.isFinite(value)) {
          this.bufferPercent = Math.max(0, Math.min(100, value));
        }
      });
      player.on('durationUpdate', (duration: number): void => {
        if (this.player === player && Number.isFinite(duration) && duration > 0) this.duration = duration;
      });
      player.on('speedDone', (speed: number): void => {
        if (this.player !== player || this.pendingSpeed < 0 || speed !== this.speeds[this.pendingSpeed]) return;
        clearTimeout(this.speedTimer);
        this.speedChoice = this.pendingSpeed;
        this.pendingSpeed = -1;
        this.publishSession();
      });
      player.on('seekDone', (position: number): void => this.finishSeek(player, position));
      if (local) {
        this.sourceFile = fileIo.openSync(local, fileIo.OpenMode.READ_ONLY);
        player.fdSrc = { fd: this.sourceFile.fd, offset: 0, length: fileIo.statSync(local).size };
      } else if (stream !== undefined) {
        if (Object.keys(stream.headers).length === 0) player.url = stream.url;
        else await player.setMediaSource(media.createMediaSourceWithUrl(stream.url, stream.headers));
      }
    } catch (_) {
      if (attempt === this.attempt) this.fail('视频无法加载，检查媒体直链和网络后重试');
    } finally {
      if (attempt === this.attempt) this.opening = false;
    }
  }

  private async handleState(player: media.AVPlayer, state: media.AVPlayerState): Promise<void> {
    try {
      if (state === 'initialized') {
        player.surfaceId = this.surfaceId;
        try {
          await player.setPlaybackStrategy({ preferredBufferDuration: 12, preferredBufferDurationForPlaying: 1,
            showFirstFrameOnPrepare: true });
        } catch (_) {
          // 不支持自定义缓冲配置的设备继续用系统默认配置。
        }
        if (this.player === player) await player.prepare();
      } else if (state === 'prepared') {
        if (Number.isFinite(player.duration) && player.duration > 0) this.duration = player.duration;
        this.updateVideoSize(player.width, player.height);
        const bookmark: number = await this.progress?.load(this.chapter.key) ?? 0;
        if (this.player !== player) return;
        this.playbackPosition = 0;
        this.lastSaved = 0;
        const resumePosition = bookmark > 0 && bookmark < this.duration - 1000 ? Math.round(bookmark) : 0;
        this.playbackCoverage.reset(resumePosition);
        if (resumePosition > 0) this.seek(resumePosition);
        this.setupSession(player);
        await player.play();
      } else if (state === 'playing') {
        this.playbackCoverage.resume();
        clearTimeout(this.timer);
        this.phase = 'playing';
        try { player.setVolume(this.playerVolume); } catch (_) {}
        this.scheduleControlsHide();
        this.updatePiPStatus();
        this.startVideoBackground(player);
        this.publishSession();
        if (this.pip === null && player.width > 0 && player.height > 0) this.setupPiP(player);
      } else if (state === 'paused' || state === 'completed') {
        this.phase = state;
        if (!this.locked) this.showControls();
        this.stopVideoBackground();
        if (this.activeSeek < 0) {
          if (state === 'completed' && this.duration > 0) this.playbackPosition = this.duration;
          this.savePosition(state === 'completed' ? 0 : this.playbackPosition);
          if (state === 'completed' && this.playbackCoverage.finish(this.duration, player.currentTime)) {
            this.cacheCompletedPlayback();
          }
        }
        this.updatePiPStatus();
        this.publishSession();
      }
    } catch (_) {
      if (this.player === player) this.fail('视频播放失败，请重试');
    }
  }

  /** 系统媒体卡片与应用内控制共同操作当前 AVPlayer。 */
  private async setupSession(player: media.AVPlayer): Promise<void> {
    try {
      const context = this.getUIContext().getHostContext() as common.UIAbilityContext;
      const session: avSession.AVSession = await avSession.createAVSession(context, 'LegadoVideo', 'video');
      if (this.player !== player || this.disposed) {
        await session.destroy();
        return;
      }
      this.session = session;
      session.on('play', () => {
        if (this.player === player && (player.state === 'paused' || player.state === 'completed')) this.toggle();
      });
      session.on('pause', () => {
        if (this.player === player && player.state === 'playing') this.toggle();
      });
      session.on('stop', () => {
        if (this.player === player && player.state === 'playing') this.toggle();
      });
      session.on('seek', (time: number) => { if (this.player === player) this.seek(time); });
      session.on('fastForward', () => { if (this.player === player) this.skipVideo(1); });
      session.on('rewind', () => { if (this.player === player) this.skipVideo(-1); });
      await session.setAVMetadata({ assetId: this.chapter.key, title: this.chapter.title, duration: this.duration });
      if (this.session !== session) return;
      await session.activate();
      if (this.session !== session) return;
      this.sessionReady = true;
      this.publishSession();
      this.startVideoBackground(player);
      const agent = await this.playerWantAgent(context);
      if (this.session === session) await session.setLaunchAbility(agent);
    } catch (_) {
      // 系统媒体卡片不可用时保留应用内播放和画中画。
    }
  }

  private playerWantAgent(context: common.UIAbilityContext): Promise<WantAgent> {
    return wantAgent.getWantAgent({
        wants: [{ bundleName: context.abilityInfo.bundleName, abilityName: context.abilityInfo.name }],
        actionType: wantAgent.OperationType.START_ABILITY, requestCode: 0,
        actionFlags: [wantAgent.WantAgentFlags.UPDATE_PRESENT_FLAG]
    });
  }

  private async startVideoBackground(player: media.AVPlayer): Promise<void> {
    if (this.disposed || this.player !== player || !this.sessionReady || this.phase !== 'playing') return;
    const context = this.getUIContext().getHostContext() as common.UIAbilityContext;
    try {
      await PlaybackBackground.shared.acquire(this, context, (): Promise<WantAgent> => this.playerWantAgent(context));
      this.backgroundNotice = false;
    } catch (_) {
      if (this.player !== player || this.phase !== 'playing' || this.backgroundNotice) return;
      this.backgroundNotice = true;
      this.getUIContext().getPromptAction().showToast({ message: '系统暂未开启后台播放' });
    }
  }

  private stopVideoBackground(): Promise<void> {
    return PlaybackBackground.shared.release(this).catch(() => {});
  }

  private changeSpeed(index: number): void {
    const player = this.player;
    if (player === null || this.pendingSpeed >= 0 || index === this.speedChoice ||
      !Number.isInteger(index) || index < 0 || index >= this.speeds.length ||
      (player.state !== 'playing' && player.state !== 'paused')) return;
    try {
      this.pendingSpeed = index;
      this.speedTimer = setTimeout(() => { this.pendingSpeed = -1; }, 3000);
      player.setSpeed(this.speeds[index]);
    } catch (_) {
      clearTimeout(this.speedTimer);
      this.pendingSpeed = -1;
      this.getUIContext().getPromptAction().showToast({ message: '当前视频无法切换倍速' });
    }
  }

  private skipVideo(direction: number): void {
    this.seek(this.displayedPosition() + direction * 15000);
  }

  private publishSession(): void {
    const state: avSession.PlaybackState = this.phase === 'playing' ? avSession.PlaybackState.PLAYBACK_STATE_PLAY :
      this.phase === 'completed' ? avSession.PlaybackState.PLAYBACK_STATE_COMPLETED :
        avSession.PlaybackState.PLAYBACK_STATE_PAUSE;
    this.session?.setAVPlaybackState({ state: state, speed: this.speedValues[this.speedChoice], position: {
      elapsedTime: this.playbackPosition, updateTime: Date.now()
    } }).catch(() => {});
  }

  private displayedPosition(): number {
    if (this.scrubPreview >= 0) return this.scrubPreview;
    return this.seekTarget >= 0 ? this.seekTarget : this.playbackPosition;
  }

  private updatePlaybackClock(player: media.AVPlayer, position: number): void {
    if (this.player !== player || player.state !== 'playing' || this.activeSeek >= 0 ||
      !Number.isFinite(position) || position < 0) return;
    // Native time events queued before seekDone may still carry the old position.
    if (this.waitingForSeekClock && Math.abs(player.currentTime - position) > 1000) return;
    this.waitingForSeekClock = false;
    this.playbackCoverage.observe(position);
    const save = Math.abs(position - this.lastSaved) >= 5000;
    if (save || Math.abs(position - this.playbackPosition) >= 250) this.playbackPosition = position;
    if (save) {
      this.lastSaved = position;
      this.savePosition(position);
      this.publishSession();
    }
  }

  private seek(time: number): void {
    const player = this.player;
    if (!Number.isFinite(time) || this.duration <= 0 || player === null ||
      (player.state !== 'playing' && player.state !== 'paused' && player.state !== 'prepared')) return;
    this.seekTarget = Math.min(this.duration, Math.max(0, Math.round(time)));
    if (this.activeSeek < 0) this.submitSeek(player);
  }

  private submitSeek(player: media.AVPlayer): void {
    const target = this.seekTarget;
    this.activeSeek = target;
    this.waitingForSeekClock = false;
    this.playbackCoverage.beforeSeek(target, player.currentTime);
    this.seekTimer = setTimeout(() => {
      if (this.player === player && this.activeSeek === target) this.seekFailed();
    }, 15000);
    try {
      player.seek(target, media.SeekMode.SEEK_CLOSEST);
    } catch (_) {
      this.seekFailed();
    }
  }

  private finishSeek(player: media.AVPlayer, requested: number): void {
    if (this.player !== player || this.activeSeek < 0 || requested !== this.activeSeek) return;
    clearTimeout(this.seekTimer);
    const actual = player.currentTime;
    const position = Number.isFinite(actual) && actual >= 0 ? Math.min(this.duration, actual) : requested;
    this.playbackCoverage.afterSeek(position);
    this.playbackPosition = position;
    if (this.seekTarget !== requested) {
      // While a seek is in flight, only submit the most recent new target.
      this.submitSeek(player);
      return;
    }
    this.clearSeek();
    this.waitingForSeekClock = true;
    this.lastSaved = position;
    this.savePosition(position);
    this.publishSession();
    this.scheduleControlsHide();
  }

  private clearSeek(): void {
    clearTimeout(this.seekTimer);
    this.seekTimer = -1;
    this.activeSeek = -1;
    this.seekTarget = -1;
  }

  private seekFailed(): void {
    this.clearSeek();
    this.playbackCoverage.afterSeek(this.playbackPosition);
    this.scheduleControlsHide();
    this.getUIContext().getPromptAction().showToast({ message: '视频跳转失败，请重试' });
  }

  private updateVideoSize(width: number, height: number): void {
    if (!Number.isFinite(width) || !Number.isFinite(height) || width <= 0 || height <= 0) return;
    this.aspect = width / height;
    try { this.pip?.updateContentSize(width, height); } catch (_) {}
    const player = this.player;
    if (this.phase === 'playing' && player !== null) this.setupPiP(player);
  }

  private async setupPiP(player: media.AVPlayer): Promise<void> {
    if (this.creatingPiP || this.pip !== null || player.width <= 0 || player.height <= 0) return;
    this.creatingPiP = true;
    try {
      if (!PiPWindow.isPiPEnabled()) return;
      const context = this.getUIContext().getHostContext() as common.UIAbilityContext;
      const pip: PiPWindow.PiPController = await PiPWindow.create({
        context: context, componentController: this.surface, templateType: PiPWindow.PiPTemplateType.VIDEO_PLAY,
        contentWidth: player.width, contentHeight: player.height
      });
      if (this.player !== player || this.disposed) return;
      pip.on('controlEvent', (event: PiPWindow.ControlEventParam) => {
        if (this.pip !== pip || this.pipStage !== 'floating' ||
          event.controlType !== PiPWindow.PiPControlType.VIDEO_PLAY_PAUSE) return;
        if (event.status === PiPWindow.PiPControlStatus.PLAY) this.setPlaying(player, true);
        else if (event.status === PiPWindow.PiPControlStatus.PAUSE) this.setPlaying(player, false);
        else this.toggle();
      });
      pip.on('stateChange', (state: PiPWindow.PiPState): void => {
        if (this.pip === pip && this.player === player) this.handlePiPState(state);
      });
      this.pip = pip;
      this.canFloat = true;
      this.updateVideoSize(player.width, player.height);
      this.updatePiPStatus();
    } catch (_) {
      // PiP 不可用时在当前页面继续播放。
    } finally {
      if (this.player === player) this.creatingPiP = false;
    }
  }

  private handlePiPState(state: PiPWindow.PiPState): void {
    switch (state) {
      case PiPWindow.PiPState.ABOUT_TO_START:
        this.pipStage = 'starting';
        break;
      case PiPWindow.PiPState.STARTED:
        this.pipStage = 'floating';
        this.updatePiPStatus();
        break;
      case PiPWindow.PiPState.ABOUT_TO_RESTORE:
        this.pipStage = 'restoring';
        break;
      case PiPWindow.PiPState.ABOUT_TO_STOP:
        if (this.pipStage === 'floating') this.pipStage = 'closing';
        break;
      case PiPWindow.PiPState.STOPPED: {
        const closed = this.pipStage === 'floating' || this.pipStage === 'closing';
        this.pipStage = 'inline';
        if (closed) {
          // 关闭小窗后保留断点，释放视频解码和媒体会话。
          if (this.phase !== 'completed') this.phase = 'paused';
          this.release(true, true);
        } else {
          this.updatePiPStatus();
        }
        break;
      }
      case PiPWindow.PiPState.ERROR:
        this.pipStage = 'inline';
        this.updatePiPStatus();
        break;
      default:
        break;
    }
  }

  private updatePiPStatus(): void {
    if (this.pip === null) return;
    const playing = this.phase === 'playing';
    try { this.pip.setAutoStartEnabled(playing && this.pipStage === 'inline'); } catch (_) {}
    try {
      this.pip.updatePiPControlStatus(PiPWindow.PiPControlType.VIDEO_PLAY_PAUSE,
        playing ? PiPWindow.PiPControlStatus.PLAY : PiPWindow.PiPControlStatus.PAUSE);
    } catch (_) {}
  }

  private changePiPWindow(): void {
    const pip = this.pip;
    if (pip === null || (this.pipStage !== 'inline' && this.pipStage !== 'floating')) return;
    const restoring = this.pipStage === 'floating';
    this.pipStage = restoring ? 'restoring' : 'starting';
    this.pipOperation = Promise.resolve().then(async () => {
      if (this.pip !== pip) return;
      if (restoring) await pip.stopPiP();
      else await pip.startPiP();
    }).catch(() => {
      if (this.pip !== pip) return;
      if (this.pipStage === 'starting' || this.pipStage === 'restoring') {
        this.pipStage = restoring ? 'floating' : 'inline';
      }
      this.updatePiPStatus();
      this.getUIContext().getPromptAction().showToast({ message: restoring ? '暂时无法收回视频小窗' : '暂时无法打开视频小窗' });
    });
  }

  private async setPlaying(player: media.AVPlayer, playing: boolean): Promise<void> {
    if (this.player !== player) return;
    try {
      if (!playing && player.state === 'playing') await player.pause();
      if (playing && (player.state === 'paused' || player.state === 'completed')) {
        if (player.state === 'completed') this.playbackCoverage.reset(0);
        await player.play();
      }
    } catch (_) {
      if (this.player === player) this.updatePiPStatus();
    }
  }

  private toggle(): void {
    const player: media.AVPlayer | null = this.player;
    if (player === null) {
      if (!this.disposed && this.phase !== 'loading') this.open();
      return;
    }
    this.setPlaying(player, player.state !== 'playing');
  }

  private time(milliseconds: number): string {
    const seconds: number = Math.max(0, Math.floor(milliseconds / 1000));
    const minutes = Math.floor(seconds / 60);
    const tail = (seconds % 60).toString().padStart(2, '0');
    return minutes >= 60 ? `${Math.floor(minutes / 60)}:${(minutes % 60).toString().padStart(2, '0')}:${tail}` :
      `${minutes}:${tail}`;
  }

  private savePosition(position: number): void {
    this.progress?.save(this.chapter.key, position);
    if (this.cached && this.cacheId && this.cacheId !== this.chapter.key) this.progress?.save(this.cacheId, position);
  }

  private cacheCompletedPlayback(): void {
    const cache = this.cache;
    const stream = this.chapter.stream;
    const key = this.cacheId;
    if (cache === null || stream === undefined || this.sourceFile !== null || !key) return;
    void cache.cacheAfterPlayback(key, stream, 'video').then((): void => {
      if (!this.disposed && this.cacheId === key) this.cached = cache.localPath(key).length > 0;
    });
  }

  private async cacheAction(action: string): Promise<void> {
    const cache = this.cache;
    if (cache === null || this.cacheBusy || this.locked) return;
    this.cacheActionsVisible = false;
    this.cacheBusy = true;
    try {
      if (action === 'download' && this.chapter.stream !== undefined) {
        this.cacheMessage = '正在缓存视频';
        await cache.download(this.cacheId, this.chapter.stream, (bytes: number) => {
          if (!this.disposed) this.cacheMessage = `正在缓存 ${(bytes / 1048576).toFixed(1)} MB`;
        });
        this.cached = true;
        this.savePosition(this.phase === 'completed' ? 0 : this.playbackPosition);
        this.cacheMessage = '已缓存，再次打开本章可离线播放';
      } else if (action === 'remove') {
        cache.remove(this.cacheId);
        this.cacheMessage = '已删除离线缓存';
      } else {
        const convert = action === 'convert';
        this.cacheMessage = convert ? '正在转码' : '正在导出';
        const saved = await cache.export(this.cacheId, this.chapter.title, convert, (percent: number) => {
          if (!this.disposed) this.cacheMessage = `正在转码 ${Math.round(percent)}%`;
        });
        this.cacheMessage = saved ? '视频已保存' : '已取消保存';
      }
    } catch (error) {
      this.cacheMessage = error instanceof Error ? error.message : '视频缓存或导出失败';
    } finally {
      this.cached = cache.localPath(this.cacheId).length > 0;
      this.cacheBusy = false;
      if (!this.disposed && this.cacheMessage) this.getUIContext().getPromptAction().showToast({ message: this.cacheMessage });
    }
  }

  private fullscreenChanged(): void {
    if (!this.fullscreen) this.restoreBrightness();
    this.cacheActionsVisible = false;
    this.showControls();
  }

  private showControls(): void {
    this.controlsVisible = true;
    this.scheduleControlsHide();
  }

  private scheduleControlsHide(): void {
    clearTimeout(this.controlsTimer);
    if (!this.fullscreen || this.dragging || this.scrubPreview >= 0 || (!this.locked && this.seekTarget >= 0) ||
      this.cacheActionsVisible ||
      (this.phase !== 'playing' && !this.locked)) return;
    this.controlsTimer = setTimeout(() => { this.controlsVisible = false; }, this.locked ? 2300 : 3200);
  }

  private toggleLock(): void {
    this.locked = !this.locked;
    this.cacheActionsVisible = false;
    this.onLockChanged(this.locked);
    if (this.locked) {
      this.controlsVisible = false;
      clearTimeout(this.controlsTimer);
    } else {
      this.showControls();
    }
  }

  private async openBrightnessWindow(context: common.UIAbilityContext): Promise<void> {
    try {
      const mainWindow = await window.getLastWindow(context);
      if (this.disposed) return;
      this.brightnessWindow = mainWindow;
      this.originalBrightness = mainWindow.getWindowProperties().brightness;
      if (this.originalBrightness >= 0) {
        this.screenLevel = this.originalBrightness;
      } else {
        const level = Number(settings.getValueSync(context, settings.display.SCREEN_BRIGHTNESS_STATUS, '128'));
        this.screenLevel = Number.isFinite(level) ? Math.max(0.02, Math.min(1, level / 255)) : 0.5;
      }
    } catch (_) {}
  }

  private applyBrightness(value: number): void {
    const mainWindow = this.brightnessWindow;
    if (mainWindow === null) return;
    this.screenLevel = value;
    this.changedBrightness = true;
    this.requestedBrightness = value;
    if (this.writingBrightness) return;
    this.writingBrightness = true;
    this.brightnessWrites = this.brightnessWrites.then(async () => {
      while (!this.disposed && this.requestedBrightness >= 0) {
        const next = this.requestedBrightness;
        this.requestedBrightness = -1;
        try { await mainWindow.setWindowBrightness(next); } catch (_) {}
      }
      this.writingBrightness = false;
    });
  }

  private restoreBrightness(): void {
    const mainWindow = this.brightnessWindow;
    if (mainWindow === null || !this.changedBrightness) return;
    this.requestedBrightness = -1;
    this.changedBrightness = false;
    const context = this.getUIContext().getHostContext() as common.UIAbilityContext;
    this.brightnessWrites = this.brightnessWrites.then(async () => {
      try { await mainWindow.setWindowBrightness(this.originalBrightness); } catch (_) {}
      if (!this.disposed && !this.changedBrightness) await this.openBrightnessWindow(context);
    });
  }

  private beginGesture(event: GestureEvent): void {
    this.dragging = true;
    this.gestureKind = '';
    const finger = event.fingerList[0];
    this.gestureStartX = finger === undefined ? this.gestureWidth / 2 : finger.localX - event.offsetX;
    clearTimeout(this.controlsTimer);
    clearTimeout(this.feedbackTimer);
  }

  private dampedOffset(offset: number, size: number): number {
    // A small dead zone and gradual acceleration make fine adjustments easier near the start.
    const amount = Math.max(0, (Math.abs(offset) - 8) / Math.max(1, size));
    return Math.sign(offset) * Math.pow(amount, 1.18);
  }

  private updateGesture(event: GestureEvent): void {
    if (!this.dragging) return;
    if (!this.gestureKind) {
      const horizontal = Math.abs(event.offsetX);
      const vertical = Math.abs(event.offsetY);
      if (Math.max(horizontal, vertical) < 10) return;
      if (horizontal >= vertical) {
        if (this.duration <= 0 || (this.player?.state !== 'playing' && this.player?.state !== 'paused')) return;
        this.gestureKind = 'seek';
        this.gestureStartValue = this.seekTarget >= 0 ? this.seekTarget : this.playbackPosition;
      } else if (this.gestureStartX < this.gestureWidth / 2) {
        if (this.brightnessWindow === null) return;
        this.gestureKind = 'brightness';
        this.gestureStartValue = this.screenLevel;
      } else {
        if (this.player?.state !== 'playing' && this.player?.state !== 'paused') return;
        this.gestureKind = 'volume';
        this.gestureStartValue = this.playerVolume;
      }
    }
    if (this.gestureKind === 'seek') {
      const range = Math.min(this.duration, 180000);
      this.scrubPreview = Math.max(0, Math.min(this.duration,
        this.gestureStartValue + this.dampedOffset(event.offsetX, this.gestureWidth) * range));
      return;
    }
    const minimum = this.gestureKind === 'brightness' ? 0.02 : 0;
    this.gestureLevel = Math.max(minimum, Math.min(1, this.gestureStartValue -
      1.5 * this.dampedOffset(event.offsetY, this.gestureHeight)));
    if (this.gestureKind === 'brightness') this.applyBrightness(this.gestureLevel);
    else if (Math.abs(this.playerVolume - this.gestureLevel) >= 0.005) {
      try {
        this.player?.setVolume(this.gestureLevel);
        this.playerVolume = this.gestureLevel;
      } catch (_) {}
    }
  }

  private endGesture(commit: boolean): void {
    if (commit && this.gestureKind === 'seek' && this.scrubPreview >= 0) this.seek(this.scrubPreview);
    this.scrubPreview = -1;
    this.dragging = false;
    this.feedbackTimer = setTimeout(() => { this.gestureKind = ''; }, 700);
    this.scheduleControlsHide();
  }

  private updateScrubber(value: number, mode: SliderChangeMode): void {
    if (this.locked) return;
    if (mode === SliderChangeMode.Begin || mode === SliderChangeMode.Moving) {
      clearTimeout(this.controlsTimer);
      this.scrubPreview = value;
    } else if (mode === SliderChangeMode.End || mode === SliderChangeMode.Click) {
      this.seek(value);
      this.scrubPreview = -1;
      this.showControls();
    }
  }

  private async showCacheActions(): Promise<void> {
    if (this.locked || this.cacheBusy) return;
    if (!this.cached) {
      if (this.chapter.stream !== undefined) await this.cacheAction('download');
      return;
    }
    this.cacheActionsVisible = !this.cacheActionsVisible;
    this.showControls();
  }

  private videoSymbol(icon: string): Resource {
    switch (icon) {
      case 'play': return $r('sys.symbol.play_fill');
      case 'pause': return $r('sys.symbol.pause');
      case 'previous': return $r('sys.symbol.gobackward_15');
      case 'next': return $r('sys.symbol.goforward_15');
      case 'pip': return $r('sys.symbol.smal_window_playback');
      case 'fullscreen': return $r('sys.symbol.arrow_up_left_and_arrow_down_right');
      case 'exit': return $r('sys.symbol.arrow_down_right_and_arrow_up_left');
      case 'cache': return $r('sys.symbol.download');
      case 'export': return $r('sys.symbol.upload');
      case 'convert': return $r('sys.symbol.arrow_left_arrow_right');
      case 'delete': return $r('sys.symbol.trash');
      case 'saved': return $r('sys.symbol.checkmark_circle');
      case 'rotate': return $r('sys.symbol.screen_rotation');
      case 'fixed': return $r('sys.symbol.lock_filled_arrow_counterclockwise');
      case 'locked': return $r('sys.symbol.lock');
      case 'unlocked': return $r('sys.symbol.lock_open');
      case 'brightness': return $r('sys.symbol.sun_max');
      case 'volume': return $r('sys.symbol.speaker_wave_2');
      default: return $r('sys.symbol.arrow_clockwise');
    }
  }

  @Builder
  private glyph(icon: string) {
    AppSymbol({ icon: this.videoSymbol(icon), glyphSize: 19.2, color: Color.White })
  }

  @Builder
  private iconButton(icon: string, label: string, enabled: boolean, action: () => void,
    longAction: (() => void) | null = null) {
    Button({ type: ButtonType.Normal, buttonStyle: ButtonStyleMode.TEXTUAL }) {
      this.glyph(icon)
    }.width(40).height(44).padding(0).backgroundColor(Color.Transparent)
      .accessibilityText(label).enabled(enabled).opacity(enabled ? 1 : 0.45)
      .onClick(action)
      .gesture(LongPressGesture({ repeat: false }).onAction(() => { if (enabled) longAction?.(); }))
  }

  @Builder
  private surfaceGestures() {
    Column().width('100%').height('100%').backgroundColor(Color.Transparent)
      .onSizeChange((_: SizeOptions, size: SizeOptions) => {
        this.gestureWidth = Math.max(1, Number(size.width));
        this.gestureHeight = Math.max(1, Number(size.height));
      })
      .gesture(GestureGroup(GestureMode.Exclusive,
        PanGesture({ direction: PanDirection.All, fingers: 1, distance: 10 })
          .onActionStart((event: GestureEvent) => { this.beginGesture(event); this.updateGesture(event); })
          .onActionUpdate((event: GestureEvent) => this.updateGesture(event))
          .onActionEnd(() => this.endGesture(true))
          .onActionCancel(() => this.endGesture(false)),
        TapGesture().onAction(() => {
          if (!this.fullscreen) return;
          this.cacheActionsVisible = false;
          if (this.controlsVisible) this.controlsVisible = false;
          else this.showControls();
        })))
  }

  /** Same fade-and-rise used by the rest of the app's bottom controls. */
  private controlsTransition(edge: TransitionEdge): TransitionEffect {
    return appRevealTransition(this.motionDamping, this.reduceMotion, edge === TransitionEdge.TOP ? -10 : 10);
  }

  @Builder
  private playbackControls() {
    Column() {
      if (this.cacheActionsVisible && this.cached && !this.cacheBusy) {
        Row() {
          Blank()
          this.iconButton('export', '导出原片', true, () => { void this.cacheAction('export'); })
          if (canIUse('SystemCapability.Multimedia.Media.AVTranscoder')) {
            this.iconButton('convert', '转码并导出', true, () => { void this.cacheAction('convert'); })
          }
          this.iconButton('delete', '删除离线缓存', true, () => { void this.cacheAction('remove'); })
        }.width('100%').hitTestBehavior(HitTestMode.Default)
          .transition(this.controlsTransition(TransitionEdge.BOTTOM))
      }
      Row() {
        Text(this.time(this.displayedPosition())).fontSize(12).fontColor(Color.White)
        Blank()
        Text(this.duration > 0 ? this.time(this.duration) : '--:--').fontSize(12).fontColor(Color.White)
      }.width('100%').padding({ left: 10, right: 10, top: 10 }).hitTestBehavior(HitTestMode.None)
        .accessibilityLevel('no')
      if (this.duration > 0) {
        Slider({ value: this.displayedPosition(), min: 0, max: this.duration, step: 1, style: SliderStyle.OutSet })
          .width('100%').height(34).trackThickness(2).blockSize({ width: 9, height: 9 })
          .trackColor('#66FFFFFF').selectedColor(this.progressAccent ?? mediaPalette(this.themeIndex, this.paletteOverride).accent)
          .blockColor(this.progressAccent ?? mediaPalette(this.themeIndex, this.paletteOverride).accent)
          .sliderInteractionMode(SliderInteraction.SLIDE_AND_CLICK)
          .accessibilityText(`视频进度 ${this.time(this.displayedPosition())} / ${this.time(this.duration)}`)
          .onChange((value: number, mode: SliderChangeMode) => this.updateScrubber(value, mode))
          .onTouch((event: TouchEvent): void => {
            if (event.type === TouchType.Cancel) {
              this.scrubPreview = -1;
              this.scheduleControlsHide();
            }
          })
      }
      Row() {
        if (this.duration > 0) this.iconButton('previous', '后退十五秒', true, () => this.skipVideo(-1))
        this.iconButton(this.phase === 'playing' ? 'pause' : 'play', this.phase === 'playing' ? '暂停' : '播放', true, () => this.toggle())
        if (this.duration > 0) this.iconButton('next', '快进十五秒', true, () => this.skipVideo(1))
        Blank()
        Button(`${this.speedValues[this.speedChoice]}×`, { buttonStyle: ButtonStyleMode.TEXTUAL })
          .constraintSize({ minWidth: 44, minHeight: 44 }).padding({ left: 4, right: 4 }).fontSize(13)
          .fontColor(Color.White).backgroundColor(Color.Transparent).accessibilityText(`视频倍速 ${this.speedValues[this.speedChoice]}×`)
          .enabled(this.phase === 'playing' || this.phase === 'paused')
          .onClick(() => { this.changeSpeed((this.speedChoice + 1) % this.speedValues.length); this.showControls(); })
        if (this.canFloat) this.iconButton('pip', this.pipStage === 'floating' ? '收回小窗' : '画中画',
          this.pipStage === 'inline' || this.pipStage === 'floating', () => this.changePiPWindow())
        if (this.cacheId && (this.cached || this.chapter.stream !== undefined)) {
          if (this.cacheBusy) {
            LoadingProgress().width(19.2).height(19.2).color(Color.White).margin({ left: 10.4, right: 10.4 })
              .accessibilityDescription(this.cacheMessage)
          } else {
            this.iconButton(this.cached ? 'saved' : 'cache', this.cached ? '管理离线缓存' : '离线缓存',
              true, () => { void this.showCacheActions(); }, this.onDownloadManager)
          }
        } else if (this.onDownloadManager !== null) {
          this.iconButton('cache', '下载管理', true, () => this.onDownloadManager?.(), this.onDownloadManager)
        }
        if (this.onFullscreen !== null) this.iconButton(this.fullscreen ? 'exit' : 'fullscreen',
          this.fullscreen ? '退出全屏' : '全屏', true, () => { this.onFullscreen?.(!this.fullscreen); })
      }.width('100%')
    }.width('100%').padding({ left: 8, right: 8 }).hitTestBehavior(HitTestMode.Default)
      .linearGradient({ direction: GradientDirection.Bottom, colors: [['#00000000', 0], ['#99000000', 1]] })
  }

  build() {
    Stack({ alignContent: Alignment.Center }) {
      XComponent({ id: 'legadoChapterVideo', type: XComponentType.SURFACE, controller: this.surface })
        .width('100%').aspectRatio(this.aspect).constraintSize({ maxHeight: '100%' })
        .onLoad(() => {
          this.surfaceId = this.surface.getXComponentSurfaceId();
          this.open();
        })
      this.surfaceGestures()
      if (this.phase === 'loading' || (this.buffering && this.phase === 'playing') || this.seekTarget >= 0) {
        LoadingProgress().width(32).height(32).color(Color.White).hitTestBehavior(HitTestMode.None)
          .accessibilityDescription(this.seekTarget >= 0 ? '正在跳转' :
             this.buffering ? `正在缓冲 ${this.bufferPercent}%` : '正在加载')
      } else if (this.error && !this.locked) {
        Column({ space: 4 }) {
          Text(this.error).fontColor(Color.White).fontSize(12).textAlign(TextAlign.Center)
          this.iconButton('retry', '重试', true, () => { void this.open(); })
        }.padding(12).backgroundColor('#80000000')
      }
      if (this.gestureKind === 'seek' && this.scrubPreview >= 0) {
        Text(this.time(this.scrubPreview)).fontSize(18).fontColor(Color.White)
          .padding(8).backgroundColor('#99000000').hitTestBehavior(HitTestMode.None)
          .transition(this.controlsTransition(TransitionEdge.BOTTOM))
      } else if (this.gestureKind === 'brightness' || this.gestureKind === 'volume') {
        Row({ space: 8 }) {
          this.glyph(this.gestureKind)
          Progress({ value: this.gestureLevel * 100, total: 100, type: ProgressType.Linear })
            .width(72).color(Color.White).backgroundColor('#66FFFFFF')
        }.padding(8).backgroundColor('#99000000').hitTestBehavior(HitTestMode.None)
          .transition(this.controlsTransition(TransitionEdge.BOTTOM))
      }
      if (this.fullscreen && this.controlsVisible) {
        Stack({ alignContent: Alignment.TopEnd }) {
          Row() {
          Blank()
          if (!this.locked) this.iconButton(this.followRotation ? 'rotate' : 'fixed',
            this.followRotation ? '跟随手机方向，点击固定横屏' : '固定横屏，点击跟随手机方向',
            true, () => { this.onRotation(); this.showControls(); })
          this.iconButton(this.locked ? 'locked' : 'unlocked', this.locked ? '解锁播放器' : '锁定播放器',
            true, () => this.toggleLock())
          }.width('100%').padding({ left: 8, right: 8 }).hitTestBehavior(HitTestMode.Default)
        }.width('100%').height('100%').hitTestBehavior(HitTestMode.Transparent)
          .transition(this.controlsTransition(TransitionEdge.TOP))
      }
      if (!this.locked && (this.controlsVisible || !this.fullscreen)) {
        if (this.phase !== 'loading' && this.phase !== 'error') {
          Stack({ alignContent: Alignment.Bottom }) { this.playbackControls() }
            .width('100%').height('100%').hitTestBehavior(HitTestMode.Transparent)
            .transition(this.controlsTransition(TransitionEdge.BOTTOM))
        } else if (this.fullscreen) {
          Stack({ alignContent: Alignment.BottomEnd }) {
            this.iconButton('exit', '退出全屏', true, () => this.onFullscreen?.(false))
          }.width('100%').height('100%').hitTestBehavior(HitTestMode.Transparent)
        }
      }
    }.width('100%').height('100%').backgroundColor(Color.Black).clip(true)
  }
}
