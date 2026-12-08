import { common, wantAgent, WantAgent } from '@kit.AbilityKit';
import { preferences } from '@kit.ArkData';
import { audio } from '@kit.AudioKit';
import { avSession } from '@kit.AVSessionKit';
import { textToSpeech } from '@kit.CoreSpeechKit';
import { media } from '@kit.MediaKit';
import { fileIo } from '@kit.CoreFileKit';
import { PlaybackBackground } from './PlaybackBackground';
import { MediaPlaybackCoverage } from './MediaPlaybackCoverage';
import { VideoFileCache } from './VideoFileCache';
import { readerSpeechParts, SpeechPart, splitSpeech } from './AudioParts';
import { SpeechSource, SpeechSourceStore, synthesizeSpeech } from './SpeechSourceStore';
import { SourceRequestCancellation } from '../source/SourceRequestCancellation';

export interface AudioPresentation {
  title: string;
  author: string;
  key: string;
  music?: boolean;
}

export interface AudioStream {
  item: AudioPresentation;
  address: string;
  headers: Record<string, string>;
  navigation: AudioStreamNavigation | null;
  onStarted?: () => void;
  localPath?: string;
  cacheKey?: string;
}

export interface AudioStreamNavigation {
  hasPrevious: boolean;
  hasNext: boolean;
  load: (direction: number) => Promise<AudioStream>;
}

const AUDIO_SKIP_MS: number = 15000;
const AUDIO_RATES: number[] = [1, 1.25, 1.5, 1.75, 2];
const AUDIO_SPEED_MODES: media.PlaybackSpeed[] = [media.PlaybackSpeed.SPEED_FORWARD_1_00_X,
  media.PlaybackSpeed.SPEED_FORWARD_1_25_X, media.PlaybackSpeed.SPEED_FORWARD_1_50_X,
  media.PlaybackSpeed.SPEED_FORWARD_1_75_X, media.PlaybackSpeed.SPEED_FORWARD_2_00_X];

export interface AudioState {
  itemKey?: string;
  title: string;
  phase: string;
  position: number;
  duration: number;
  message: string;
  speech: boolean;
  speed: number;
  streamPrevious?: boolean;
  streamNext?: boolean;
  streamSwitching?: boolean;
  audioBitrates?: number[];
  audioBitrate?: number;
  pendingBitrate?: number;
  speechBook?: string;
  speechChapter?: number;
  speechOffset?: number;
  speechLength?: number;
}

export interface SpeechChapter {
  item: AudioPresentation;
  bookKey: string;
  chapterIndex: number;
  paragraphs: string[];
  offset: number;
}

export type NextSpeechChapter = (chapterIndex: number) => Promise<SpeechChapter | null>;

export function emptyAudioState(): AudioState {
  return { title: '', phase: 'idle', position: 0, duration: 0, message: '', speech: false, speed: 1 };
}

interface AudioBookmark {
  key: string;
  position: number;
}

const POSITION_STORE: string = 'legado_audio_position';
const SPEECH_STORE: string = 'legado_speech_settings';
export const SPEECH_TIMER_OPTIONS: number[] = [0, 1, 10, 20, 30, 60, 90, 120, 180];
export const SPEECH_VOICE_LABELS: string[] = ['自动识别', '聆小珊 · 中文女声', '凌飞哲 · 中文男声', 'Laura · 英语女声'];
export const SPEECH_RATES: number[] = [0.5, 0.75, 1, 1.25, 1.5, 1.75, 2];

export interface SpeechSettings {
  voice: number;
  timerMinutes: number;
  speed?: number;
  continuous?: boolean;
  sourceId?: string;
}

function normalizeSpeechSettings(value: SpeechSettings): SpeechSettings {
  return {
    voice: Number.isInteger(value.voice) && value.voice >= 0 && value.voice < SPEECH_VOICE_LABELS.length ? value.voice : 0,
    timerMinutes: SPEECH_TIMER_OPTIONS.includes(value.timerMinutes) ? value.timerMinutes : 0,
    speed: SPEECH_RATES.includes(value.speed ?? 1) ? value.speed : 1,
    continuous: typeof value.continuous === 'boolean' ? value.continuous : undefined,
    sourceId: typeof value.sourceId === 'string' && value.sourceId.length <= 200 ? value.sourceId : undefined
  };
}
const MAX_BOOKMARKS: number = 100;
let voiceRequestId: number = 0;

/** 用到音色下载时再查询本机可用的普通播报模型。 */
export async function downloadSpeechVoice(voice: number): Promise<boolean> {
  if (voice < 1 || voice > 3) throw new Error('请先选择具体音色');
  const language = voice === 3 ? 'en-US' : 'zh-CN';
  const person = voice === 2 ? 21 : voice === 3 ? 8 : 13;
  const requestId = `legadovoice${Date.now()}${++voiceRequestId}`;
  const voices = await textToSpeech.listVoices({ requestId: requestId, online: 1,
    extraParams: { language: language, person: person } });
  const model = voices.find((entry: textToSpeech.VoiceInfo) => entry.person === person &&
    entry.style === 'interaction-broadcast' && entry.status !== 'EOM');
  if (model === undefined) throw new Error('此设备未提供所选离线音色');
  if (model.status === 'INSTALLED') return true;
  return new Promise<boolean>((resolve, reject) => {
    textToSpeech.downloadVoice({ requestId: requestId + 'model', language: model.language,
      person: model.person, style: model.style }, (error, response) => {
      if (error || !response) {
        if (error?.code === 1002300010) resolve(true);
        else reject(new Error('系统未启动音色下载'));
        return;
      }
      // The system owns the confirmation and progress UI. Do not hold a page callback open.
      resolve(false);
    });
  });
}

/** Ability 级单一播放会话。页面只订阅状态，返回书架不会销毁播放。 */
export class NativeAudioService {
  static readonly shared: NativeAudioService = new NativeAudioService();
  private chain: Promise<void> = Promise.resolve();
  private context: common.UIAbilityContext | null = null;
  private readonly listeners: Set<(state: AudioState) => void> = new Set();
  private listener: ((state: AudioState) => void) | null = null;
  private player: media.AVPlayer | null = null;
  private streamFile: fileIo.File | null = null;
  private session: avSession.AVSession | null = null;
  private speaker: textToSpeech.TextToSpeechEngine | null = null;
  private speechSource: SpeechSource | null = null;
  private previewingSpeech: boolean = false;
  private speechRequest: SourceRequestCancellation | null = null;
  private speechFile: fileIo.File | null = null;
  private speechFilePath: string = '';
  private state: AudioState = emptyAudioState();
  private item: AudioPresentation | null = null;
  private streamNavigation: AudioStreamNavigation | null = null;
  private streamRevision: number = 0;
  private streamCoverage: MediaPlaybackCoverage | null = null;
  private streamSwitching: boolean = false;
  private audioBitrates: number[] = [];
  private audioBitrate: number = 0;
  private pendingBitrate: number = 0;
  private bitrateTimer: number = -1;
  private background: boolean = false;
  private speechParts: SpeechPart[] = [];
  private speechChapter: SpeechChapter | null = null;
  private nextSpeechChapter: NextSpeechChapter | null = null;
  private speechLoadRevision: number = 0;
  private speechContinuous: boolean = true;
  private speechIndex: number = 0;
  private speechId: string = '';
  private speechSerial: number = 0;
  private speechTimer: number = -1;
  private speechTimerRevision: number = 0;
  private speechDeadline: number = 0;
  private speechRemaining: number = 0;
  private lastSaved: number = 0;
  private speed: number = 1;
  private openingState: ((state: media.AVPlayerState) => void) | null = null;
  private cancelOpening: (() => void) | null = null;

  configure(context: common.UIAbilityContext): void {
    this.context = context;
  }

  subscribe(listener: ((state: AudioState) => void) | null): void {
    this.listener = listener;
    listener?.(this.state);
  }

  addListener(listener: (state: AudioState) => void): void {
    this.listeners.add(listener);
    listener(this.state);
  }

  removeListener(listener: (state: AudioState) => void): void {
    this.listeners.delete(listener);
  }

  private emit(phase: string, position: number, duration: number, message: string = this.state.message): void {
    this.state = { itemKey: this.item?.key, title: this.item?.title ?? '', phase: phase, position: position,
      duration: duration, message: message, speech: this.isSpeechActive(), speed: this.speed,
      streamPrevious: this.streamNavigation?.hasPrevious,
      streamNext: this.streamNavigation?.hasNext,
      streamSwitching: this.streamSwitching,
      audioBitrates: this.audioBitrates,
      audioBitrate: this.audioBitrate,
      pendingBitrate: this.pendingBitrate,
      speechBook: this.speechChapter?.bookKey, speechChapter: this.speechChapter?.chapterIndex,
      speechOffset: this.speechChapter === null ? undefined : this.speechParts[this.speechIndex]?.offset,
      speechLength: this.speechChapter === null ? undefined : this.speechParts[this.speechIndex]?.length };
    this.listener?.(this.state);
    this.listeners.forEach((listener) => listener(this.state));
  }

  private isSpeechActive(): boolean {
    return this.speaker !== null || this.speechSource !== null;
  }

  /** 串行处理页面操作、系统指令和终止回调，避免旧播放器覆盖新状态。 */
  private enqueue(task: () => Promise<void>): Promise<void> {
    const next: Promise<void> = this.chain.then(task);
    this.chain = next.catch(() => {});
    return next;
  }

  private run(task: () => Promise<void>): void {
    this.enqueue(async () => {
      const revision = this.streamRevision;
      try {
        await task();
      } catch (_) {
        if (revision === this.streamRevision) await this.fail('原生音频操作失败，请重试');
      }
    });
  }

  startStream(item: AudioPresentation, address: string, headers: Record<string, string>,
    navigation: AudioStreamNavigation | null = null, localPath: string = '', cacheKey: string = ''): void {
    const revision = ++this.streamRevision;
    if (this.item?.key !== item.key || this.isSpeechActive()) {
      this.speechId = '';
      this.speechLoadRevision++;
      this.cancelOpening?.();
      this.speechRequest?.cancel();
    }
    this.run(async () => {
      if (revision !== this.streamRevision) return;
      if (this.item?.key === item.key && this.player !== null && !this.isSpeechActive() &&
        ['playing', 'paused', 'prepared'].includes(this.player.state)) {
        this.streamSwitching = false;
        this.emit(this.state.phase, this.state.position, this.state.duration, '');
        await this.resume();
        return;
      }
      await this.openStream({ item: item, address: address, headers: headers, navigation: navigation,
        localPath: localPath, cacheKey: cacheKey }, revision);
    });
  }

  private async openStream(stream: AudioStream, revision: number, keepSession: boolean = false): Promise<void> {
    const preferredSpeed = keepSession ? this.speed : 1;
    await this.close(true, keepSession);
    if (revision !== this.streamRevision) return;
    this.item = stream.item;
    this.streamNavigation = stream.navigation;
    this.emit('loading', 0, 0, '');
    try {
      const player: media.AVPlayer = await media.createAVPlayer();
      this.player = player;
      if (revision !== this.streamRevision) return;
      this.observeAudioOutput(player);
      const coverage = stream.cacheKey && !stream.localPath ? new MediaPlaybackCoverage() : null;
      this.streamCoverage = coverage;
      player.on('stateChange', (state: media.AVPlayerState): void => {
        if (this.player !== player) return;
        this.openingState?.(state);
        if (state === 'playing') coverage?.resume();
        if (state === 'paused' || state === 'completed' || state === 'stopped') {
          this.run(async () => {
            if (this.player !== player || player.state !== state) return;
            if (state === 'completed') {
              if (coverage?.finish(player.duration, player.currentTime)) this.cacheCompletedStream(stream);
              await this.finishStream();
            } else if (state === 'paused') {
              await this.publishPaused();
            } else {
              await this.remember(this.state.position);
              await this.close(false);
              this.emit('idle', 0, 0, '');
            }
          });
        }
      });
      player.on('error', (): void => {
        if (this.player !== player) return;
        this.cancelOpening?.();
        this.run(async () => {
          if (this.player === player) await this.fail('音频加载或解码失败，请检查书源和网络后重试');
        });
      });
      player.on('timeUpdate', (time: number): void => {
        if (this.player !== player || player.state !== 'playing' || !Number.isFinite(time) || time < 0) return;
        coverage?.observe(time);
        const duration = Math.max(0, player.duration);
        const save = Math.abs(time - this.lastSaved) >= 5000;
        if (save || this.state.phase !== 'playing' || this.state.duration !== duration ||
          Math.abs(time - this.state.position) >= 250) {
          this.emit('playing', time, duration);
        }
        if (save) {
          this.lastSaved = time;
          this.run(async () => {
            if (this.player === player && player.state === 'playing') {
              await this.remember(this.state.position);
              await this.publish(avSession.PlaybackState.PLAYBACK_STATE_PLAY);
            }
          });
        }
      });
      player.on('availableBitrates', (bitrates: number[]): void => {
        if (this.player !== player) return;
        this.audioBitrates = Array.from(new Set(bitrates.filter((rate: number): boolean =>
          Number.isSafeInteger(rate) && rate > 0))).sort((a: number, b: number): number => a - b);
        if (!this.audioBitrates.includes(this.audioBitrate)) this.audioBitrate = 0;
        if (this.pendingBitrate > 0 && !this.audioBitrates.includes(this.pendingBitrate)) this.clearBitrateRequest();
        this.emit(this.state.phase, this.state.position, this.state.duration);
      });
      player.on('bitrateDone', (bitrate: number): void => {
        if (this.player !== player || this.pendingBitrate !== bitrate || bitrate <= 0) return;
        this.clearBitrateRequest();
        this.audioBitrate = bitrate;
        this.emit(this.state.phase, this.state.position, this.state.duration,
          this.streamSwitching ? this.state.message : '');
      });
      player.on('seekDone', (position: number): void => {
        if (this.player === player) coverage?.afterSeek(position);
        this.run(async () => {
          if (this.player !== player) return;
          this.emit(this.state.phase, position, this.state.duration);
          this.lastSaved = position;
          await this.remember(position);
          await this.publish(player.state === 'playing' ?
            avSession.PlaybackState.PLAYBACK_STATE_PLAY : avSession.PlaybackState.PLAYBACK_STATE_PAUSE);
        });
      });
      await this.waitForOpeningState('initialized', async () => {
        if (stream.localPath) {
          const file = fileIo.openSync(stream.localPath, fileIo.OpenMode.READ_ONLY);
          this.streamFile = file;
          player.fdSrc = { fd: file.fd, offset: 0, length: fileIo.statSync(file.fd).size };
        } else if (Object.keys(stream.headers).length === 0) player.url = stream.address;
        else await player.setMediaSource(media.createMediaSourceWithUrl(stream.address, stream.headers));
      });
      if (revision !== this.streamRevision) return;
      player.audioRendererInfo = {
        usage: stream.item.music === true ? audio.StreamUsage.STREAM_USAGE_MUSIC : audio.StreamUsage.STREAM_USAGE_AUDIOBOOK,
        rendererFlags: 0
      };
      await this.waitForOpeningState('prepared', () => player.prepare());
      if (revision !== this.streamRevision) return;
      if (preferredSpeed !== 1) {
        try {
          player.setSpeed(AUDIO_SPEED_MODES[AUDIO_RATES.indexOf(preferredSpeed)]);
          this.speed = preferredSpeed;
        } catch (_) {
          // 新的章节可能使用不支持倍速的流。
        }
      }
      const duration: number = Math.max(0, player.duration);
      const position: number = await this.loadPosition(stream.item.key);
      if (revision !== this.streamRevision) return;
      const resumePosition = position > 0 && position < duration - 1000 ? position : 0;
      coverage?.reset(resumePosition);
      if (resumePosition > 0) player.seek(resumePosition, media.SeekMode.SEEK_CLOSEST);
      this.lastSaved = position;
      if (this.session === null) await this.openSession(duration);
      else await this.updateStreamSession(this.session, duration, true).catch(() => {});
      if (revision !== this.streamRevision) return;
      await this.resume();
      if (revision === this.streamRevision) stream.onStarted?.();
    } catch (_) {
      if (revision === this.streamRevision) await this.fail('音频加载或解码失败，请检查书源和网络后重试');
    } finally {
      if (revision !== this.streamRevision) await this.close(false);
    }
  }

  private observeAudioOutput(player: media.AVPlayer): void {
    player.on('audioInterrupt', (event: audio.InterruptEvent): void => {
      if (event.forceType !== audio.InterruptForceType.INTERRUPT_FORCE ||
        event.hintType !== audio.InterruptHint.INTERRUPT_HINT_PAUSE) return;
      this.run(async () => {
        if (this.player === player && player.state === 'paused') await this.publishPaused();
      });
    });
    player.on('audioOutputDeviceChangeWithInfo', (event: audio.AudioStreamDeviceChangeInfo): void => {
      if (event.changeReason !== audio.AudioStreamDeviceChangeReason.REASON_OLD_DEVICE_UNAVAILABLE) return;
      this.run(async () => {
        if (this.player === player && player.state === 'playing') await this.pause();
      });
    });
  }

  private cacheCompletedStream(stream: AudioStream): void {
    const context = this.context;
    if (context === null || !stream.cacheKey) return;
    void new VideoFileCache(context).cacheAfterPlayback(stream.cacheKey,
      { url: stream.address, headers: stream.headers }, 'audio');
  }

  changeStreamChapter(direction: number): void {
    this.run(async () => { this.requestStreamChapter(direction); });
  }

  private requestStreamChapter(direction: number): boolean {
    const navigation = this.streamNavigation;
    const player = this.player;
    if (navigation === null || player === null || this.streamSwitching ||
      !['playing', 'paused', 'completed'].includes(player.state) ||
      (direction === -1 ? !navigation.hasPrevious : direction !== 1 || !navigation.hasNext)) return false;
    this.streamSwitching = true;
    this.emit(this.state.phase, this.state.position, this.state.duration, '正在加载音频章节…');
    const revision = this.streamRevision;
    // 网络解析不占用播放队列，停止、换书和系统控制仍可响应。
    navigation.load(direction).then((next: AudioStream): void => {
      this.run(async () => {
        if (revision !== this.streamRevision || player !== this.player) return;
        await this.openStream(next, revision, true);
      });
    }).catch((): void => {
      this.run(async () => {
        if (revision !== this.streamRevision || player !== this.player) return;
        this.streamSwitching = false;
        if (player.state === 'completed') {
          const item = this.item;
          await this.close(false);
          this.item = item;
          this.emit('error', 0, 0, '下一章音频加载失败，请从目录重试');
        } else {
          this.emit(this.state.phase, this.state.position, this.state.duration, '无法切换音频章节，请重试');
        }
      });
    });
    return true;
  }

  private async finishStream(): Promise<void> {
    const revision = this.streamRevision;
    await this.remember(0);
    if (revision !== this.streamRevision) return;
    if (this.streamSwitching || this.requestStreamChapter(1)) return;
    await this.close(false);
    this.emit('idle', 0, 0, '');
  }

  /** 原生接口返回后，媒体服务可能尚未发出对应状态。等待状态事件再执行下一步。 */
  private async waitForOpeningState(expected: media.AVPlayerState, action: () => Promise<void>): Promise<void> {
    let timer: number = -1;
    try {
      const ready: Promise<void> = new Promise<void>((resolve, reject) => {
        this.openingState = (state: media.AVPlayerState): void => {
          if (state === expected || (expected === 'playing' && state === 'paused')) resolve();
          else if (state === 'stopped' || state === 'released') reject(new Error('原生音频已停止'));
        };
        this.cancelOpening = (): void => reject(new Error('原生音频打开失败或已取消'));
        timer = setTimeout(() => reject(new Error('原生音频打开超时')), 20000);
      });
      // 将调用拒绝转成就绪失败，同时防止慢网络卡住停止操作。
      const cancel: (() => void) | null = this.cancelOpening;
      action().catch(() => cancel?.());
      await ready;
    } finally {
      clearTimeout(timer);
      this.openingState = null;
      this.cancelOpening = null;
    }
  }

  async loadSpeechSettings(): Promise<SpeechSettings> {
    if (this.context === null) return { voice: 0, timerMinutes: 0 };
    const store: preferences.Preferences = await preferences.getPreferences(this.context, SPEECH_STORE);
    const stored: string = await store.get('config', '{}') as string;
    try {
      return normalizeSpeechSettings(JSON.parse(stored) as SpeechSettings);
    } catch (_) {
      return { voice: 0, timerMinutes: 0 };
    }
  }

  saveSpeechSettings(value: SpeechSettings): Promise<void> {
    return this.enqueue(async (): Promise<void> => {
      if (this.context === null) throw new Error('朗读服务尚未就绪');
      const previous: SpeechSettings = await this.loadSpeechSettings();
      const next: SpeechSettings = normalizeSpeechSettings(value);
      const store: preferences.Preferences = await preferences.getPreferences(this.context, SPEECH_STORE);
      await store.put('config', JSON.stringify(next));
      try {
        await store.flush();
      } catch (_) {
        await store.put('config', JSON.stringify(previous));
        throw new Error('朗读设置保存失败');
      }
      this.speechContinuous = next.continuous ?? true;
      if (this.isSpeechActive() && (next.speed ?? 1) !== this.speed) {
        this.speed = next.speed ?? 1;
        this.emit(this.state.phase, this.state.position, this.state.duration);
      }
      if (this.isSpeechActive() && !this.previewingSpeech && next.timerMinutes !== previous.timerMinutes) {
        this.clearSpeechTimer();
        this.speechRemaining = next.timerMinutes * 60000;
        if (this.state.phase === 'playing' || this.state.phase === 'loading') this.armSpeechTimer();
      }
    });
  }

  startReaderSpeech(chapter: SpeechChapter, next: NextSpeechChapter): void {
    this.startSpeech(chapter.item, chapter.paragraphs.join('\n'), chapter, next);
  }

  previewSpeechSource(source: SpeechSource): void {
    const sample = '你好，这是氢阅读的朗读音源试听。';
    this.startSpeech({ title: `试听 · ${source.name}`, author: '', key: `speech-preview:${Date.now()}` },
      sample, null, null, source);
  }

  startSpeech(item: AudioPresentation, text: string, chapter: SpeechChapter | null = null,
    next: NextSpeechChapter | null = null, preview: SpeechSource | null = null): void {
    const revision = ++this.streamRevision;
    if (this.item?.key !== item.key) {
      this.speechId = '';
      this.speechLoadRevision++;
      this.cancelOpening?.();
      this.speechRequest?.cancel();
    }
    this.run(async () => {
      if (revision !== this.streamRevision) return;
      if (this.item?.key === item.key && this.isSpeechActive()) {
        await this.resume();
        return;
      }
      await this.close();
      if (revision !== this.streamRevision) return;
      this.item = item;
      this.emit('loading', 0, 0, '');
      this.speechChapter = chapter;
      this.nextSpeechChapter = next;
      this.previewingSpeech = preview !== null;
      this.speechParts = chapter === null ? splitSpeech(text).map((part: string): SpeechPart =>
        ({ text: part, offset: 0, length: part.length })) : readerSpeechParts(chapter.paragraphs);
      if (this.speechParts.length === 0) {
        await this.fail('本章没有可朗读的正文');
        return;
      }
      try {
        const config: SpeechSettings = await this.loadSpeechSettings().catch((): SpeechSettings =>
          ({ voice: 0, timerMinutes: 0 }));
        if (revision !== this.streamRevision) return;
        const chinese: boolean = config.voice === 1 || config.voice === 2 ||
          (config.voice === 0 && /[\u3400-\u9fff]/.test(text.slice(0, 2000)));
        this.speechRemaining = preview !== null ? 0 : config.timerMinutes * 60000;
        this.speechContinuous = preview === null && (config.continuous ?? true);
        this.speed = config.speed ?? 1;
        if (preview !== null || (config.sourceId && this.context !== null)) {
          try {
            this.speechSource = preview ?? (await new SpeechSourceStore(this.context as common.UIAbilityContext).load())
              .find(source => source.id === config.sourceId) ?? null;
          } catch (_) {
            if (revision === this.streamRevision) await this.fail('无法读取已选择的朗读音源，请在管理音源中重新选择');
            return;
          }
          if (revision !== this.streamRevision) return;
          if (this.speechSource !== null) {
            await this.prepareSpeechPosition(chapter, preview === null ? await this.loadPosition(item.key) : 0,
              revision);
            return;
          }
        }
        const engine: textToSpeech.TextToSpeechEngine = await textToSpeech.createEngine({
          language: chinese ? 'zh-CN' : 'en-US', person: config.voice === 2 ? 21 : (chinese ? 13 : 8), online: 1,
          // 系统在引擎创建时决定退到桌面后是否继续朗读。
          extraParams: { isBackStage: true }
        });
        this.speaker = engine;
        if (revision !== this.streamRevision) return;
        engine.setListener({
          onStart: (id: string): void => {
            this.run(async () => {
              if (this.speaker !== engine || id !== this.speechId) return;
              const wasPlaying = this.state.phase === 'playing';
              this.emit('playing', this.speechIndex, this.speechParts.length);
              if (!wasPlaying) await this.publish(avSession.PlaybackState.PLAYBACK_STATE_PLAY);
            });
          },
          onStop: (id: string): void => {
            this.run(async () => {
              if (this.speaker !== engine || id !== this.speechId) return;
              this.speechId = '';
              await this.publishPaused();
            });
          },
          onComplete: (id: string, response: textToSpeech.CompleteResponse): void => {
            // SDK 同时报合成完成和播完。只在声音播完后开始下一段或释放引擎。
            if (response.type !== 1) return;
            this.run(async () => {
              if (this.speaker !== engine || id !== this.speechId) return;
              this.speechId = '';
              await this.advanceSpeechPart();
            });
          },
          onError: (id: string): void => {
            this.run(async () => {
              if (this.speaker === engine && id === this.speechId) await this.fail('语音合成失败，请检查系统语音包');
            });
          }
        });
        await this.prepareSpeechPosition(chapter, await this.loadPosition(item.key), revision);
      } catch (_) {
        if (revision === this.streamRevision) {
          await this.fail('系统朗读不可用，请检查设备是否安装对应语言的离线语音包');
        }
      } finally {
        if (revision !== this.streamRevision) await this.close(false);
      }
    });
  }

  private async prepareSpeechPosition(chapter: SpeechChapter | null, saved: number, revision: number): Promise<void> {
    if (revision !== this.streamRevision) return;
    if (chapter === null) {
      this.speechIndex = Math.min(saved, this.speechParts.length - 1);
    } else {
      const offset = chapter.offset > 0 ? chapter.offset : saved;
      const index = this.speechParts.findIndex((part: SpeechPart) => part.offset + part.length > offset);
      this.speechIndex = index >= 0 ? index : this.speechParts.length - 1;
    }
    await this.openSession(0);
    if (revision === this.streamRevision) await this.resume();
  }

  private async advanceSpeechPart(): Promise<void> {
    this.speechIndex++;
    if (this.speechIndex >= this.speechParts.length) {
      await this.finishSpeechChapter();
    } else {
      this.speakPart();
      if (this.speechIndex % 3 === 0) await this.remember(this.speechIndex);
    }
  }

  toggle(): void {
    this.run(async () => {
      if (this.state.phase === 'playing' || this.speechId !== '') await this.pause();
      else await this.resume();
    });
  }

  stop(): void {
    this.streamRevision++;
    this.speechId = '';
    this.speechLoadRevision++;
    this.cancelOpening?.();
    this.speechRequest?.cancel();
    this.run(async () => {
      await this.close();
      this.emit('idle', 0, 0, '');
    });
  }

  seek(time: number): void {
    this.run(async () => {
      const player: media.AVPlayer | null = this.player;
      if (player === null || !['playing', 'paused', 'prepared'].includes(player.state) ||
        !Number.isFinite(time) || this.state.duration <= 0) return;
      const target = Math.max(0, Math.min(Math.round(time), this.state.duration));
      this.streamCoverage?.beforeSeek(target, player.currentTime);
      player.seek(target, media.SeekMode.SEEK_CLOSEST);
    });
  }

  skipAudio(direction: number): void {
    this.run(async () => {
      const player = this.player;
      if ((direction !== -1 && direction !== 1) || this.isSpeechActive() || player === null ||
        !['playing', 'paused'].includes(player.state) || this.state.duration <= 0) return;
      const target = Math.max(0, Math.min(player.currentTime + direction * AUDIO_SKIP_MS, this.state.duration));
      this.streamCoverage?.beforeSeek(target, player.currentTime);
      player.seek(target, media.SeekMode.SEEK_CLOSEST);
    });
  }

  changeAudioBitrate(bitrate: number): void {
    this.run(async () => {
      const player = this.player;
      if (player === null || this.isSpeechActive() || this.streamSwitching || this.pendingBitrate !== 0 ||
        !['playing', 'paused'].includes(player.state) || this.audioBitrates.length < 2 ||
        !this.audioBitrates.includes(bitrate) || bitrate === this.audioBitrate) return;
      this.pendingBitrate = bitrate;
      this.bitrateTimer = setTimeout((): void => {
        if (this.player !== player || bitrate !== this.pendingBitrate) return;
        this.clearBitrateRequest();
        this.emit(this.state.phase, this.state.position, this.state.duration,
          this.streamSwitching ? this.state.message : '音质切换未确认，请重试');
      }, 8000);
      try {
        player.setBitrate(bitrate);
      } catch (_) {
        this.clearBitrateRequest();
        this.emit(this.state.phase, this.state.position, this.state.duration, '当前音频无法切换音质');
        return;
      }
      this.emit(this.state.phase, this.state.position, this.state.duration);
    });
  }

  private clearBitrateRequest(): void {
    if (this.bitrateTimer !== -1) clearTimeout(this.bitrateTimer);
    this.bitrateTimer = -1;
    this.pendingBitrate = 0;
  }

  cycleSpeed(): void {
    if (this.isSpeechActive()) {
      this.loadSpeechSettings().then((settings: SpeechSettings) => {
        settings.speed = SPEECH_RATES[(SPEECH_RATES.indexOf(this.speed) + 1) % SPEECH_RATES.length];
        return this.saveSpeechSettings(settings);
      }).catch(() => {});
      return;
    }
    this.run(async () => {
      const player: media.AVPlayer | null = this.player;
      if (player === null || !['playing', 'paused'].includes(player.state)) return;
      const next = (AUDIO_RATES.indexOf(this.speed) + 1) % AUDIO_RATES.length;
      // 倍速不支持时保留当前播放状态。
      try {
        player.setSpeed(AUDIO_SPEED_MODES[next]);
        this.speed = AUDIO_RATES[next];
        this.emit(this.state.phase, this.state.position, this.state.duration);
        await this.publish(player.state === 'playing' ?
          avSession.PlaybackState.PLAYBACK_STATE_PLAY : avSession.PlaybackState.PLAYBACK_STATE_PAUSE);
      } catch (_) {
        this.emit(this.state.phase, this.state.position, this.state.duration, '当前音频无法调整倍速');
      }
    });
  }

  private clearSpeechTimer(): void {
    if (this.speechTimer !== -1) clearTimeout(this.speechTimer);
    this.speechTimer = -1;
    this.speechTimerRevision++;
    this.speechDeadline = 0;
  }

  private armSpeechTimer(): void {
    if (this.speechRemaining <= 0 || this.speechTimer !== -1) return;
    const revision: number = ++this.speechTimerRevision;
    this.speechDeadline = Date.now() + this.speechRemaining;
    this.speechTimer = setTimeout((): void => {
      this.run(async () => {
        if (this.speechTimerRevision !== revision || !this.isSpeechActive()) return;
        await this.close();
        this.emit('idle', 0, 0, '');
      });
    }, this.speechRemaining);
  }

  private speakPart(): void {
    this.speechId = 'speech' + (++this.speechSerial).toString();
    if (this.speechSource !== null) {
      this.requestSpeechPart(this.speechSource, this.speechId);
      return;
    }
    this.speaker?.speak(this.speechParts[this.speechIndex].text, {
      requestId: this.speechId,
      extraParams: { speed: this.speed, soundChannel: audio.StreamUsage.STREAM_USAGE_AUDIOBOOK }
    });
  }

  private requestSpeechPart(source: SpeechSource, requestId: string): void {
    const request = new SourceRequestCancellation();
    this.speechRequest = request;
    this.emit('loading', this.speechIndex, this.speechParts.length, '');
    const part = this.speechParts[this.speechIndex];
    synthesizeSpeech(source, part.text, this.speed, request).then((bytes: Uint8Array): void => {
      this.run(async (): Promise<void> => {
        if (this.speechRequest !== request || this.speechId !== requestId || request.isCancelled()) return;
        try {
          await this.openSpeechAudio(bytes, request);
        } catch (_) {
          if (!request.isCancelled()) await this.fail('音源音频无法播放，请检查返回格式');
        } finally {
          if (this.speechRequest === request) this.speechRequest = null;
        }
      });
    }).catch((error: Error): void => {
      this.run(async (): Promise<void> => {
        if (this.speechRequest !== request || this.speechId !== requestId || request.isCancelled()) return;
        const message = error instanceof Error ? error.message : '音源合成失败';
        await this.fail(message);
      });
    });
  }

  private async openSpeechAudio(bytes: Uint8Array, request: SourceRequestCancellation): Promise<void> {
    const context = this.context;
    if (context === null) throw new Error('朗读服务尚未就绪');
    const path = `${context.cacheDir}/legado-speech-${Date.now()}-${this.speechSerial}`;
    this.speechFilePath = path;
    const file = await fileIo.open(path, fileIo.OpenMode.READ_WRITE | fileIo.OpenMode.CREATE | fileIo.OpenMode.TRUNC);
    this.speechFile = file;
    const count = await fileIo.write(file.fd, bytes.buffer as ArrayBuffer);
    if (count !== bytes.byteLength) throw new Error('朗读音频写入不完整');
    request.check();
    const player = await media.createAVPlayer();
    this.player = player;
    request.check();
    this.observeAudioOutput(player);
    player.on('stateChange', (state: media.AVPlayerState): void => {
      if (this.player !== player) return;
      this.openingState?.(state);
      if (state === 'completed') {
        this.run(async (): Promise<void> => {
          if (this.player !== player || player.state !== 'completed') return;
          this.player = null;
          const revision = this.speechLoadRevision;
          await player.release().catch(() => {});
          await this.closeSpeechFile();
          if (revision !== this.speechLoadRevision) return;
          this.speechId = '';
          await this.advanceSpeechPart();
        });
      } else if (state === 'paused') {
        this.run(async () => {
          if (this.player === player && player.state === 'paused') await this.publishPaused();
        });
      }
    });
    player.on('error', (): void => {
      if (this.player !== player) return;
      this.cancelOpening?.();
      this.run(async (): Promise<void> => {
        if (this.player === player) await this.fail('音源音频无法播放，请检查返回格式');
      });
    });
    await this.waitForOpeningState('initialized', async (): Promise<void> => {
      player.fdSrc = { fd: file.fd, offset: 0, length: count };
    });
    request.check();
    player.audioRendererInfo = { usage: audio.StreamUsage.STREAM_USAGE_AUDIOBOOK, rendererFlags: 0 };
    await this.waitForOpeningState('prepared', () => player.prepare());
    request.check();
    await this.resume();
  }

  private async closeSpeechFile(): Promise<void> {
    const file = this.speechFile;
    const path = this.speechFilePath;
    this.speechFile = null;
    this.speechFilePath = '';
    if (file !== null) await fileIo.close(file).catch(() => {});
    if (path.length > 0) await fileIo.unlink(path).catch(() => {});
  }

  private async resume(): Promise<void> {
    const player = this.player;
    if (player !== null && (['prepared', 'paused'].includes(player.state) ||
      (player.state === 'playing' && this.state.phase !== 'playing'))) {
      const revision = this.speechLoadRevision;
      if (player.state !== 'playing') await this.waitForOpeningState('playing', () => player.play());
      if (revision !== this.speechLoadRevision || player.state !== 'playing') return;
      if (this.speechSource !== null) {
        this.emit('playing', this.speechIndex, this.speechParts.length);
        this.armSpeechTimer();
      } else {
        this.emit('playing', player.currentTime, Math.max(0, player.duration), '');
      }
      await this.publish(avSession.PlaybackState.PLAYBACK_STATE_PLAY);
    } else if (player === null && this.isSpeechActive() && this.speechId === '' &&
      this.speechIndex < this.speechParts.length) {
      if (this.speechSource === null) this.emit('loading', this.speechIndex, this.speechParts.length, '');
      this.speakPart();
      this.armSpeechTimer();
    } else {
      return;
    }
    await this.startBackground();
  }

  private async pause(): Promise<void> {
    const player = this.player;
    if (this.speechId === '' && player?.state !== 'playing') return;
    this.speechRequest?.cancel();
    this.speechRequest = null;
    this.speechId = '';
    this.speaker?.stop();
    if (player?.state === 'playing') {
      await this.waitForOpeningState('paused', () => player.pause());
    }
    await this.publishPaused();
  }

  private async publishPaused(): Promise<void> {
    if (this.state.phase === 'paused') return;
    if (this.speechDeadline > 0) {
      this.speechRemaining = this.speechDeadline - Date.now();
      this.clearSpeechTimer();
      if (this.speechRemaining <= 0) {
        await this.close();
        this.emit('idle', 0, 0, '');
        return;
      }
    }
    const position = this.isSpeechActive() ? this.speechIndex : this.player?.currentTime ?? 0;
    this.emit('paused', position, this.state.duration);
    await this.remember(this.state.position);
    await this.publish(avSession.PlaybackState.PLAYBACK_STATE_PAUSE);
    await this.stopBackground();
  }

  private async openSession(duration: number): Promise<void> {
    if (this.context === null || this.item === null) return;
    try {
      const session: avSession.AVSession = await avSession.createAVSession(this.context, 'LegadoAudio', 'audio');
      this.session = session;
      session.on('play', () => this.run(async () => {
        if (this.session === session) await this.resume();
      }));
      session.on('pause', () => this.run(async () => {
        if (this.session === session) await this.pause();
      }));
      session.on('stop', () => {
        if (this.session === session) this.stop();
      });
      if (!this.isSpeechActive() && duration > 0) {
        session.on('seek', (time: number) => {
          if (this.session === session) this.seek(time);
        });
        session.on('rewind', () => { if (this.session === session) this.skipAudio(-1); });
        session.on('fastForward', () => { if (this.session === session) this.skipAudio(1); });
      }
      await this.updateStreamSession(session, duration, false);
      await session.activate();
      try {
        await session.setLaunchAbility(await this.playerWantAgent(this.context));
      } catch (_) {
        // 媒体卡片仍可发送播放指令。
      }
    } catch (_) {
      await this.session?.destroy().catch(() => {});
      this.session = null;
      this.emit(this.state.phase, this.state.position, this.state.duration, '系统媒体控制暂不可用');
    }
  }

  private async updateStreamSession(session: avSession.AVSession, duration: number, refresh: boolean): Promise<void> {
    if (refresh) {
      try { session.off('playPrevious'); } catch (_) {}
      try { session.off('playNext'); } catch (_) {}
    }
    if (this.streamNavigation?.hasPrevious === true) session.on('playPrevious', () => {
      if (this.session === session) this.changeStreamChapter(-1);
    });
    if (this.streamNavigation?.hasNext === true) session.on('playNext', () => {
      if (this.session === session) this.changeStreamChapter(1);
    });
    const item = this.item;
    if (item === null) return;
    await session.setAVMetadata({ assetId: Date.now().toString(), title: item.title, artist: item.author, duration: duration });
  }

  private async publish(state: avSession.PlaybackState): Promise<void> {
    const status: avSession.AVPlaybackState = { state: state, speed: this.speed };
    if (!this.isSpeechActive() && this.state.duration > 0) {
      status.position = { elapsedTime: this.state.position, updateTime: Date.now() };
    }
    await this.session?.setAVPlaybackState(status).catch(() => {});
  }

  private playerWantAgent(context: common.UIAbilityContext): Promise<WantAgent> {
    return wantAgent.getWantAgent({
      wants: [{ bundleName: context.abilityInfo.bundleName, abilityName: context.abilityInfo.name }],
      actionType: wantAgent.OperationType.START_ABILITY, requestCode: 0,
      actionFlags: [wantAgent.WantAgentFlags.UPDATE_PRESENT_FLAG]
    });
  }

  private async startBackground(): Promise<void> {
    if (this.background || this.context === null) return;
    try {
      const agent: WantAgent = await this.playerWantAgent(this.context);
      await PlaybackBackground.shared.acquire(this, this.context, (): Promise<WantAgent> => Promise.resolve(agent));
      this.background = true;
    } catch (_) {
      this.emit(this.state.phase, this.state.position, this.state.duration, '系统后台播放未开启，可继续前台播放');
    }
  }

  private async stopBackground(): Promise<void> {
    if (!this.background || this.context === null) return;
    try {
      await PlaybackBackground.shared.release(this);
      this.background = false;
    } catch (_) {
      // 系统可能已结束任务，下一次退出时仍会尝试回收。
    }
  }

  private async loadPosition(key: string): Promise<number> {
    try {
      const entries: AudioBookmark[] = await this.loadBookmarks();
      const position: number = entries.find((entry: AudioBookmark) => entry.key === key)?.position ?? 0;
      return Number.isFinite(position) && position >= 0 ? Math.floor(position) : 0;
    } catch (_) {
      return 0;
    }
  }

  private async loadBookmarks(): Promise<AudioBookmark[]> {
    if (this.context === null) return [];
    const store: preferences.Preferences = await preferences.getPreferences(this.context, POSITION_STORE);
    const json: string = await store.get('positions', '[]') as string;
    const entries: AudioBookmark[] = JSON.parse(json) as AudioBookmark[];
    return Array.isArray(entries) ? entries : [];
  }

  private async remember(position: number): Promise<void> {
    const item: AudioPresentation | null = this.item;
    if (this.context === null || item === null || this.previewingSpeech) return;
    try {
      const entries: AudioBookmark[] = (await this.loadBookmarks()).filter(
        (entry: AudioBookmark) => entry !== null && entry.key !== item.key);
      const stored = this.speechChapter !== null && position > 0 ?
        this.speechParts[Math.min(position, this.speechParts.length - 1)]?.offset ?? 0 : position;
      if (stored > 0) entries.unshift({ key: item.key, position: stored });
      const store: preferences.Preferences = await preferences.getPreferences(this.context, POSITION_STORE);
      await store.put('positions', JSON.stringify(entries.slice(0, MAX_BOOKMARKS)));
      await store.flush();
    } catch (_) {
      // 播放功能仍可使用，下一个有效断点会再次尝试持久化。
    }
  }

  private async finishSpeechChapter(): Promise<void> {
    const next = this.nextSpeechChapter;
    const current = this.speechChapter;
    if (next === null || current === null || !this.speechContinuous) {
      await this.finished();
      return;
    }
    const revision = ++this.speechLoadRevision;
    await this.remember(0);
    if (this.speechLoadRevision !== revision) return;
    this.speechId = '';
    this.emit('loading', 0, 0, '正在加载下一章');
    // Loading outside the playback queue keeps Stop and the sleep timer responsive.
    next(current.chapterIndex).then((chapter: SpeechChapter | null): void => {
      this.run(async (): Promise<void> => {
        if (this.speechLoadRevision !== revision || !this.isSpeechActive()) return;
        if (chapter === null || !this.speechContinuous) {
          await this.finished();
          return;
        }
        const parts = readerSpeechParts(chapter.paragraphs);
        if (parts.length === 0) {
          await this.fail('下一章没有可朗读的正文');
          return;
        }
        this.item = chapter.item;
        this.speechChapter = chapter;
        this.speechParts = parts;
        this.speechIndex = 0;
        await this.session?.setAVMetadata({ assetId: Date.now().toString(), title: chapter.item.title,
          artist: chapter.item.author, duration: 0 }).catch(() => {});
        if (this.speechLoadRevision !== revision) return;
        this.emit('loading', 0, 0, '');
        this.speakPart();
      });
    }).catch((): void => {
      this.run(async (): Promise<void> => {
        if (this.speechLoadRevision === revision) {
          await this.fail('无法加载下一章，请打开目录后重试');
        }
      });
    });
  }

  private async finished(): Promise<void> {
    await this.remember(0);
    await this.close(false);
    this.emit('idle', 0, 0, '');
  }

  private async fail(message: string): Promise<void> {
    const title: AudioPresentation | null = this.item;
    await this.close(false);
    this.item = title;
    this.emit('error', 0, 0, message);
  }

  private async close(save: boolean = true, keepSession: boolean = false): Promise<void> {
    this.clearSpeechTimer();
    this.speechRemaining = 0;
    const player: media.AVPlayer | null = this.player;
    const speaker: textToSpeech.TextToSpeechEngine | null = this.speaker;
    const session: avSession.AVSession | null = this.session;
    const speech = this.isSpeechActive();
    this.speechRequest?.cancel();
    this.speechRequest = null;
    this.player = null;
    this.streamCoverage = null;
    this.speaker = null;
    if (!keepSession) this.session = null;
    this.speechId = '';
    this.speechLoadRevision++;
    try {
      speaker?.shutdown();
    } catch (_) {}
    if (save && speech) {
      await this.remember(this.speechIndex);
    } else if (save && player !== null && ['playing', 'paused'].includes(player.state)) {
      await this.remember(player.currentTime);
    }
    await player?.release().catch(() => {});
    if (this.streamFile !== null) {
      try { fileIo.closeSync(this.streamFile); } catch (_) {}
      this.streamFile = null;
    }
    await this.closeSpeechFile();
    this.speechSource = null;
    this.previewingSpeech = false;
    if (!keepSession) {
      await session?.destroy().catch(() => {});
      await this.stopBackground();
    }
    this.item = null;
    this.speechParts = [];
    this.speechChapter = null;
    this.nextSpeechChapter = null;
    this.streamNavigation = null;
    this.streamSwitching = false;
    this.clearBitrateRequest();
    this.audioBitrates = [];
    this.audioBitrate = 0;
    this.speechIndex = 0;
    this.speed = 1;
  }
}
