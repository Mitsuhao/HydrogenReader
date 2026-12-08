import { AppSymbol } from './AppSymbol';
import { GlassButtonStyle } from './ImmersiveControls';
import { IMMERSIVE_LEVEL_KEY } from '../core/book/AppAppearance';
import { ThemeColors } from '../core/book/ReaderConfigStore';
import { AudioState, emptyAudioState, NativeAudioService } from '../core/media/NativeAudioService';
import { ReaderPalette, mediaPalette } from '../core/book/ReaderPalette';

@Component
export struct PlaybackBar {
  @StorageProp(IMMERSIVE_LEVEL_KEY) private immersiveLevel: number = 0;
  @Prop appColors: ThemeColors | null = null;
  @Prop playback: AudioState = emptyAudioState();
  @Prop themeIndex: number = -1;
  @Prop paletteOverride: ReaderPalette | null = null;
  @Prop episodes: boolean = false;

  private playbackTime(milliseconds: number): string {
    const seconds: number = Math.floor(milliseconds / 1000);
    return Math.floor(seconds / 60).toString() + ':' + (seconds % 60).toString().padStart(2, '0');
  }

  private qualityLabel(bitrate: number): string {
    if (bitrate <= 0) return '音质';
    return `${Number((bitrate / 1000).toFixed(1))} kbps`;
  }

  build() {
    Column({ space: 4 }) {
      Row({ space: 8 }) {
        Text(this.playback.title)
          .layoutWeight(1)
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
          .fontColor(mediaPalette(this.themeIndex, this.paletteOverride ?? this.appColors).text)
        if (this.playback.phase === 'loading') {
          LoadingProgress().width(24).height(24).color(mediaPalette(this.themeIndex, this.paletteOverride ?? this.appColors).accent)
        } else if (this.playback.phase !== 'error') {
          Button({ type: ButtonType.Normal, buttonStyle: ButtonStyleMode.NORMAL }) {
              AppSymbol({ icon: this.playback.phase === 'playing' ? $r('sys.symbol.pause') : $r('sys.symbol.play_fill'), glyphSize: 20,
                color: (this.paletteOverride ?? this.appColors)?.icon ??
                   mediaPalette(this.themeIndex, this.paletteOverride ?? this.appColors).text })
            }.constraintSize({ minWidth: 44 }).height(44)
              .attributeModifier(new GlassButtonStyle(this.immersiveLevel)).accessibilityText(this.playback.phase === 'playing' ? '暂停' : '继续播放')
              .onClick(() => NativeAudioService.shared.toggle())
        }
        Button({ type: ButtonType.Normal, buttonStyle: ButtonStyleMode.NORMAL }) {
              AppSymbol({ icon: this.playback.phase === 'error' ? $r('sys.symbol.xmark') : $r('sys.symbol.stop_circle_fill'), glyphSize: 20,
                color: (this.paletteOverride ?? this.appColors)?.icon ??
                   mediaPalette(this.themeIndex, this.paletteOverride ?? this.appColors).text })
            }.constraintSize({ minWidth: 44 }).height(44)
              .attributeModifier(new GlassButtonStyle(this.immersiveLevel)).accessibilityText(this.playback.phase === 'error' ? '关闭' : '停止')
              .onClick(() => NativeAudioService.shared.stop())
      }
      .width('100%')

      if (this.playback.speech && this.playback.duration > 0) {
        Row({ space: 8 }) {
          Text(`朗读片段 ${this.playback.position + 1} / ${this.playback.duration}`).layoutWeight(1)
            .fontColor(mediaPalette(this.themeIndex, this.paletteOverride ?? this.appColors).secondary).fontSize(12)
          Button(`${this.playback.speed}×`).attributeModifier(new GlassButtonStyle(this.immersiveLevel))
            .accessibilityText('调整朗读语速')
            .onClick(() => NativeAudioService.shared.cycleSpeed())
        }.width('100%')
      }
      if (this.playback.duration > 0 && !this.playback.speech) {
        Row({ space: 6 }) {
          if (this.playback.streamPrevious || this.playback.streamNext) {
            Button({ type: ButtonType.Normal, buttonStyle: ButtonStyleMode.NORMAL }) {
              AppSymbol({ icon: $r('sys.symbol.backward_end_fill'), glyphSize: 20,
                color: (this.paletteOverride ?? this.appColors)?.icon ??
                   mediaPalette(this.themeIndex, this.paletteOverride ?? this.appColors).text })
            }.layoutWeight(1).constraintSize({ minHeight: 44 })
              .attributeModifier(new GlassButtonStyle(this.immersiveLevel)).accessibilityText(this.episodes ? '上一集' : '上一章')
              .enabled(this.playback.streamPrevious === true && this.playback.streamSwitching !== true)
              .onClick(() => NativeAudioService.shared.changeStreamChapter(-1))
          }
          Button({ type: ButtonType.Normal, buttonStyle: ButtonStyleMode.NORMAL }) {
              AppSymbol({ icon: $r('sys.symbol.gobackward_15'), glyphSize: 20,
                color: (this.paletteOverride ?? this.appColors)?.icon ??
                   mediaPalette(this.themeIndex, this.paletteOverride ?? this.appColors).text })
            }.layoutWeight(1).constraintSize({ minHeight: 44 })
              .attributeModifier(new GlassButtonStyle(this.immersiveLevel)).accessibilityText('快退 15 秒')
              .onClick(() => NativeAudioService.shared.skipAudio(-1))
          Button({ type: ButtonType.Normal, buttonStyle: ButtonStyleMode.NORMAL }) {
              AppSymbol({ icon: $r('sys.symbol.goforward_15'), glyphSize: 20,
                color: (this.paletteOverride ?? this.appColors)?.icon ??
                   mediaPalette(this.themeIndex, this.paletteOverride ?? this.appColors).text })
            }.layoutWeight(1).constraintSize({ minHeight: 44 })
              .attributeModifier(new GlassButtonStyle(this.immersiveLevel)).accessibilityText('快进 15 秒')
              .onClick(() => NativeAudioService.shared.skipAudio(1))
          if (this.playback.streamPrevious || this.playback.streamNext) {
            Button({ type: ButtonType.Normal, buttonStyle: ButtonStyleMode.NORMAL }) {
              AppSymbol({ icon: $r('sys.symbol.forward_end_fill'), glyphSize: 20,
                color: (this.paletteOverride ?? this.appColors)?.icon ??
                   mediaPalette(this.themeIndex, this.paletteOverride ?? this.appColors).text })
            }.layoutWeight(1).constraintSize({ minHeight: 44 })
              .attributeModifier(new GlassButtonStyle(this.immersiveLevel)).accessibilityText(this.episodes ? '下一集' : '下一章')
              .enabled(this.playback.streamNext === true && this.playback.streamSwitching !== true)
              .onClick(() => NativeAudioService.shared.changeStreamChapter(1))
          }
        }.width('100%')
      }
      if (!this.playback.speech && ['playing', 'paused'].includes(this.playback.phase) &&
        (this.playback.audioBitrates?.length ?? 0) >= 2) {
        Select(this.playback.audioBitrates?.map((rate: number): SelectOption => ({ value: this.qualityLabel(rate) })) ?? [])
          .value((this.playback.pendingBitrate ?? 0) > 0 ? '正在切换音质…' : this.qualityLabel(this.playback.audioBitrate ?? 0))
          .constraintSize({ minHeight: 44 }).accessibilityText('音质')
          .enabled(!this.playback.pendingBitrate && !this.playback.streamSwitching)
          .onSelect((index: number) => {
            const rate = this.playback.audioBitrates?.[index];
            if (rate !== undefined) NativeAudioService.shared.changeAudioBitrate(rate);
          })
      }
      if (this.playback.duration > 0 && !this.playback.speech) {
        Row({ space: 4 }) {
          Text(this.playbackTime(this.playback.position)).fontSize(12).fontColor(mediaPalette(this.themeIndex, this.paletteOverride ?? this.appColors).secondary)
          Slider({ value: this.playback.position, min: 0, max: this.playback.duration, step: 1 })
            .layoutWeight(1)
            .accessibilityText('播放进度')
             .selectedColor(mediaPalette(this.themeIndex, this.paletteOverride ?? this.appColors).accent)
            .onChange((value: number, mode: SliderChangeMode) => {
              if (mode === SliderChangeMode.End || mode === SliderChangeMode.Click) {
                NativeAudioService.shared.seek(value);
              }
            })
          Text(this.playbackTime(this.playback.duration)).fontSize(12).fontColor(mediaPalette(this.themeIndex, this.paletteOverride ?? this.appColors).secondary)
          Button(this.playback.speed.toString() + '×').attributeModifier(new GlassButtonStyle(this.immersiveLevel))
            .accessibilityText('调整播放倍速')
            .onClick(() => NativeAudioService.shared.cycleSpeed())
        }.width('100%')
      }
      if (this.playback.message.length > 0) {
        Text(this.playback.message).fontSize(13).width('100%').fontColor(mediaPalette(this.themeIndex, this.paletteOverride ?? this.appColors).text)
      }
    }
    .width('100%')
    .padding({ left: 12, right: 12, top: 8, bottom: 28 })
    .backgroundColor(mediaPalette(this.themeIndex, this.paletteOverride ?? this.appColors).panel)
  }

}
