import { DEFAULT_READER_HEADER_TITLE_SIZE, DEFAULT_READER_HEADER_SUBTITLE_SIZE, ReaderConfig,
  defaultReaderConfig, readerBandBodyGap, readerFooterOffset } from '../core/book/ReaderConfigStore';

@Component
export struct ReaderPageBand {
  @Prop config: ReaderConfig = defaultReaderConfig();
  @Prop header: boolean = false;
  @Prop title: string = '';
  @Prop subtitle: string = '';
  @Prop tips: string[] = [];
  @Prop textColor: string = '#FF222222';
  @Prop secondaryColor: string = '#FF666666';
  @Prop bodyFamily: string = 'sans-serif';

  private family(): string {
    return (this.header ? this.config.headerFontFamily : this.config.footerFontFamily) ?? this.bodyFamily;
  }

  private alignment(): TextAlign {
    return this.config.headerAlignment === 1 ? TextAlign.Center :
      this.config.headerAlignment === 2 ? TextAlign.End : TextAlign.Start;
  }

  build() {
    Column({ space: 4 }) {
      if (!this.header && this.config.showFooterLine) Divider().color(this.secondaryColor)
      if (this.header && this.title) {
        Text(this.title).width('100%').fontSize(`${this.config.headerFontSize ?? DEFAULT_READER_HEADER_TITLE_SIZE}vp`)
          .fontFamily(this.family()).fontWeight(FontWeight.Bold).textAlign(this.alignment())
          .maxLines(2).textOverflow({ overflow: TextOverflow.Ellipsis }).fontColor(this.textColor)
        Text(this.subtitle).width('100%').fontSize(`${this.config.headerSubtitleSize ?? DEFAULT_READER_HEADER_SUBTITLE_SIZE}vp`)
          .fontFamily(this.family()).textAlign(this.alignment()).maxLines(2)
          .textOverflow({ overflow: TextOverflow.Ellipsis }).fontColor(this.secondaryColor)
      }
      if (this.tips.some((tip: string) => tip.length > 0)) {
        if (!this.tips[0] && !this.tips[2]) {
          Text(this.tips[1]).width('100%').textAlign(TextAlign.Center)
            .fontSize(`${this.header ? (this.config.headerSubtitleSize ?? DEFAULT_READER_HEADER_SUBTITLE_SIZE) : (this.config.footerFontSize ?? 11)}vp`)
            .fontFamily(this.family()).maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
            .fontColor(this.secondaryColor)
        } else {
          Row({ space: 6 }) {
            ForEach([0, 1, 2], (position: number) => {
              Text(this.tips[position]).layoutWeight(1)
                .fontSize(`${this.header ? (this.config.headerSubtitleSize ?? DEFAULT_READER_HEADER_SUBTITLE_SIZE) : (this.config.footerFontSize ?? 11)}vp`)
                .fontFamily(this.family()).maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
                .textAlign(position === 0 ? TextAlign.Start : position === 2 ? TextAlign.End : TextAlign.Center)
                .fontColor(this.secondaryColor)
            }, (position: number) => position.toString())
          }.width('100%')
        }
      }
      if (this.header && this.config.showHeaderLine) Divider().color(this.secondaryColor)
    }.width('100%').padding({
      top: this.header ? (this.config.headerOffset ?? 0) : readerBandBodyGap(this.config, false),
      bottom: this.header ? readerBandBodyGap(this.config, true) : readerFooterOffset(this.config)
    })
  }
}
