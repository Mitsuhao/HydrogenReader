@Component
export struct ReaderChapterHeading {
  @Prop title: string = '';
  @Prop headingSize: number = 24;
  @Prop family: string = 'sans-serif';
  @Prop color: string = '#FF222222';
  @Prop gap: number = 0;

  build() {
    Column() {
      Text(this.title).width('100%').fontSize(`${this.headingSize}vp`).fontFamily(this.family)
        .fontWeight(FontWeight.Medium).lineHeight(Math.ceil(this.headingSize * 1.3))
        .maxLines(2).wordBreak(WordBreak.BREAK_WORD).textOverflow({ overflow: TextOverflow.Ellipsis })
        .fontColor(this.color)
    }.width('100%').padding({ bottom: this.gap })
  }
}
