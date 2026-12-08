import { DEFAULT_READER_HEADER_TITLE_SIZE, DEFAULT_READER_HEADER_SUBTITLE_SIZE, READER_FONT_FAMILIES,
  READER_MIN_LINE_SPACING, READER_MAX_LINE_SPACING, READER_TIP_LABELS, READER_TIP_VALUES, ReaderConfig, ThemeColors,
  copyReaderConfig, defaultReaderConfig, normalizeThemeColor, readerBandBodyGap, readerBodyLineHeight,
  readerChapterTitleSize, readerFooterOffset } from '../core/book/ReaderConfigStore';
import { readerChapterGap } from '../core/book/ReaderText';
import { ReaderChapterHeading } from './ReaderChapterHeading';
import { ReaderPageBand } from './ReaderPageBand';
import { RoundBackButton } from './RoundBackButton';
import { AppActionGlass, AppOptionGlass } from './AppNavigationGlass';
import { GlassButtonStyle } from './ImmersiveControls';
import { IMMERSIVE_LEVEL_KEY } from '../core/book/AppAppearance';

const BODY_FONTS: SelectOption[] = [{ value: '系统默认' }, { value: '衬线' }, { value: '等宽' }];
const BAND_FONTS: SelectOption[] = [{ value: '跟随正文' }, ...BODY_FONTS];
const TITLE_STYLE_OPTIONS: SelectOption[] = [{ value: '跟随正文' }, { value: '自定义' }];
const ALIGN_OPTIONS: SelectOption[] = [{ value: '左对齐' }, { value: '居中' }, { value: '右对齐' }];
const WEIGHT_OPTIONS: SelectOption[] = [{ value: '常规' }, { value: '粗体' }, { value: '细体' }];
const BODY_ALIGN_OPTIONS: SelectOption[] = [{ value: '左对齐' }, { value: '两端对齐' }];
const TIP_OPTIONS: SelectOption[] = READER_TIP_LABELS.map((value: string): SelectOption => ({ value }));

@Component
struct LayoutNumberControl {
  @Prop label: string = '';
  @Prop value: number = 0;
  @Prop minimum: number = 0;
  @Prop maximum: number = 60;
  @Prop step: number = 1;
  @Prop unit: string = 'vp';
  change: (value: number) => void = (_: number): void => {};
  validity: (valid: boolean) => void = (_: boolean): void => {};
  @State private typed: string = '';
  @State private editing: boolean = false;
  @State private invalid: boolean = false;

  private readInput(raw: string): void {
    this.editing = true;
    this.typed = raw;
    const number = Number(raw);
    this.invalid = !/^\d+(?:\.\d+)?$/.test(raw.trim()) || !Number.isFinite(number) ||
      number < this.minimum || number > this.maximum || (this.step === 1 && !Number.isInteger(number));
    this.validity(!this.invalid);
    if (!this.invalid) this.change(this.step < 1 ? Math.round(number * 10) / 10 : number);
  }

  build() {
    Column({ space: 4 }) {
      Row({ space: 8 }) {
        Text(this.label).layoutWeight(1).fontSize(14)
        TextInput({ text: this.editing ? this.typed : `${this.value}` }).width(76).height(40)
          .type(this.step < 1 ? InputType.NUMBER_DECIMAL : InputType.Number).maxLength(8)
          .accessibilityText(this.label).onChange((raw: string) => this.readInput(raw))
          .onBlur(() => { if (!this.invalid) this.editing = false; })
        if (this.unit) Text(this.unit).width(24).fontSize(12)
      }.width('100%')
      Slider({ value: this.value, min: this.minimum, max: this.maximum, step: this.step })
        .width('100%').accessibilityText(`${this.label}滑块`)
        .onChange((value: number) => {
          this.editing = false;
          this.invalid = false;
          this.validity(true);
          this.change(this.step < 1 ? Math.round(value * 10) / 10 : value);
        })
      if (this.invalid) Text(`请输入 ${this.minimum}–${this.maximum} 范围内的${this.step === 1 ? '整数' : '数值'}`)
        .width('100%').fontSize(12).fontColor('#FFC23B30')
    }.width('100%')
  }
}

@Component
export struct ReaderLayoutEditor {
  @StorageProp(IMMERSIVE_LEVEL_KEY) private immersiveLevel: number = 0;
  @Prop current: ReaderConfig = defaultReaderConfig();
  @Prop appStyle: ThemeColors | null = null;
  @Prop appGlassLevel: number = 0;
  @Prop reduceMotion: boolean = false;
  @Prop section: string = '';
  @Prop colors: ThemeColors = { background: '#FFF1F3F5', panel: '#FFFFFFFF', text: '#FF222222',
    secondary: '#FF666666', accent: '#FF0A59F7' };
  @Prop topInset: number = 54;
  @Prop bottomInset: number = 0;
  @Prop title: string = '';
  @Prop subtitle: string = '';
  @Prop chapterOpening: string = '';
  @Prop excerpt: string = '';
  @Prop customFont: string = '';
  @Prop saveError: string = '';
  @Prop saving: boolean = false;
  close: () => void = (): void => {};
  confirm: (config: ReaderConfig) => void = (_: ReaderConfig): void => {};
  @State private draft: ReaderConfig = defaultReaderConfig();
  @State private invalidFields: string[] = [];
  @State private titleColorInput: string = '';

  private actionGlass(): AttributeModifier<ButtonAttribute> {
    if (this.appStyle === null) return new GlassButtonStyle(this.immersiveLevel);
    return new AppActionGlass(this.appGlassLevel, this.appStyle.background, 22, this.reduceMotion);
  }

  private optionGlass(): AttributeModifier<SelectAttribute> {
    if (this.appStyle === null) return {};
    return new AppOptionGlass(this.appGlassLevel, this.appStyle.background, this.appStyle.accent, this.reduceMotion, true);
  }

  aboutToAppear(): void {
    this.draft = copyReaderConfig(this.current);
    this.titleColorInput = this.draft.chapterTitleColor === undefined ? '' : `#${this.draft.chapterTitleColor.slice(-6)}`;
  }

  private numberValue(field: string): number {
    switch (field) {
      case 'fontSize': return this.draft.fontSize;
      case 'lineSpacing': return this.draft.lineSpacing;
      case 'paragraphSpacing': return this.draft.paragraphSpacing;
      case 'letterSpacing': return this.draft.letterSpacing;
      case 'headerBodyGap': return readerBandBodyGap(this.draft, true);
      case 'footerBodyGap': return readerBandBodyGap(this.draft, false);
      case 'contentPaddingLeft': return this.draft.contentPaddingLeft;
      case 'contentPaddingRight': return this.draft.contentPaddingRight;
      case 'chapterTitleSize': return readerChapterTitleSize(this.draft);
      case 'chapterTitleGapLines': return this.draft.chapterTitleGapLines ?? 5;
      case 'headerFontSize': return this.draft.headerFontSize ?? DEFAULT_READER_HEADER_TITLE_SIZE;
      case 'headerSubtitleSize': return this.draft.headerSubtitleSize ?? DEFAULT_READER_HEADER_SUBTITLE_SIZE;
      case 'footerFontSize': return this.draft.footerFontSize ?? 11;
      case 'headerOffset': return this.draft.headerOffset ?? 0;
      case 'footerOffset': return readerFooterOffset(this.draft);
      default: return 0;
    }
  }

  private setNumber(field: string, value: number): void {
    const next = copyReaderConfig(this.draft);
    switch (field) {
      case 'fontSize': next.fontSize = value; break;
      case 'lineSpacing': next.lineSpacing = value; break;
      case 'paragraphSpacing': next.paragraphSpacing = value; break;
      case 'letterSpacing': next.letterSpacing = value; break;
      case 'headerBodyGap': next.headerBodyGap = value; break;
      case 'footerBodyGap': next.footerBodyGap = value; break;
      case 'contentPaddingLeft': next.contentPaddingLeft = value; break;
      case 'contentPaddingRight': next.contentPaddingRight = value; break;
      case 'chapterTitleSize': next.chapterTitleSize = value; break;
      case 'chapterTitleGapLines': next.chapterTitleGapLines = value; break;
      case 'headerFontSize': next.headerFontSize = value; break;
      case 'headerSubtitleSize': next.headerSubtitleSize = value; break;
      case 'footerFontSize': next.footerFontSize = value; break;
      case 'headerOffset': next.headerOffset = value; break;
      case 'footerOffset': next.footerOffset = value; break;
    }
    this.draft = next;
  }

  private validate(field: string, valid: boolean): void {
    const fields = this.invalidFields.filter((entry: string) => entry !== field);
    if (!valid) fields.push(field);
    this.invalidFields = fields;
  }

  private fontIndex(header: boolean): number {
    const family = header ? this.draft.headerFontFamily : this.draft.footerFontFamily;
    return family === undefined ? 0 : READER_FONT_FAMILIES.indexOf(family) + 1;
  }

  private setBandFont(header: boolean, index: number): void {
    const next = copyReaderConfig(this.draft);
    const family = index === 0 ? undefined : READER_FONT_FAMILIES[index - 1];
    if (header) next.headerFontFamily = family;
    else next.footerFontFamily = family;
    this.draft = next;
  }

  private setBandTip(header: boolean, position: number, index: number): void {
    const next = copyReaderConfig(this.draft);
    (header ? next.headerTips : next.footerTips)[position] = READER_TIP_VALUES[index];
    this.draft = next;
  }

  private previewTips(header: boolean): string[] {
    return (header ? this.draft.headerTips : this.draft.footerTips).map((tip: number): string => {
      if (tip === 0) return '';
      if (tip === 4) return this.draft.pageMode === 0 ? '' : '第 1 / 8 页';
      if (tip === 5) return '第 1 / 12 章';
      if (tip === 6) return this.draft.pageMode === 0 ? '第 1 / 12 章' : '1 / 8 页 · 1 / 12 章';
      if (tip === 1) return this.title || '第一章 灯火';
      return READER_TIP_LABELS[READER_TIP_VALUES.indexOf(tip)];
    });
  }

  private previewFamily(): string {
    return this.draft.fontAsset && this.customFont ? this.customFont : this.draft.fontFamily;
  }

  @Builder
  private numberControl(label: string, field: string, min: number, max: number, step: number = 1, unit: string = 'vp') {
    LayoutNumberControl({ label: label, value: this.numberValue(field), minimum: min, maximum: max, step: step, unit: unit,
      change: (value: number): void => this.setNumber(field, value),
      validity: (valid: boolean): void => this.validate(field, valid) })
  }

  @Builder
  private preview() {
    Column() {
      ReaderPageBand({ header: true, config: this.draft, title: this.title || '第一章 灯火',
        subtitle: this.subtitle || '第 1 / 12 章 · 示例书源', tips: this.previewTips(true),
        textColor: this.colors.text, secondaryColor: this.colors.secondary, bodyFamily: this.previewFamily() })
      if (this.section === '章首标题' && this.draft.showChapterTitle === true && this.chapterOpening.length > 0) {
        ReaderChapterHeading({ title: this.chapterOpening, headingSize: readerChapterTitleSize(this.draft),
          family: this.draft.chapterTitleFont ?? this.previewFamily(), color: this.draft.chapterTitleColor ?? this.colors.text,
          gap: readerChapterGap(this.draft.chapterTitleGapLines ?? 5, readerBodyLineHeight(this.draft)) })
      }
      Column({ space: this.draft.paragraphSpacing }) {
        Text(this.excerpt || '夜色渐深，窗外的灯光照在纸上。她翻过一页，听见远处的风声。')
          .width('100%').maxLines(2).fontSize(`${this.draft.fontSize}vp`).fontFamily(this.previewFamily())
          .fontWeight(this.draft.textBold === 1 ? FontWeight.Bold : this.draft.textBold === 2 ? FontWeight.Lighter : FontWeight.Normal)
          .lineHeight(readerBodyLineHeight(this.draft)).letterSpacing(this.draft.letterSpacing)
           .textAlign(this.draft.justifyText === true ? TextAlign.JUSTIFY : TextAlign.Start)
           .fontColor(this.colors.text)
        Text('故事继续。').width('100%').maxLines(1).fontSize(`${this.draft.fontSize}vp`).fontFamily(this.previewFamily())
          .fontWeight(this.draft.textBold === 1 ? FontWeight.Bold : this.draft.textBold === 2 ? FontWeight.Lighter : FontWeight.Normal)
          .lineHeight(readerBodyLineHeight(this.draft)).letterSpacing(this.draft.letterSpacing)
           .textAlign(this.draft.justifyText === true ? TextAlign.JUSTIFY : TextAlign.Start)
           .fontColor(this.colors.text)
      }.width('100%')
      ReaderPageBand({ config: this.draft, tips: this.previewTips(false), secondaryColor: this.colors.secondary,
        bodyFamily: this.previewFamily() })
    }.width('100%').padding({ left: this.draft.contentPaddingLeft, right: this.draft.contentPaddingRight })
      .backgroundColor(this.colors.background).borderRadius(12).border({ width: 1, color: '#30808080' })
  }

  @Builder
  private bandControls(header: boolean) {
    Row({ space: 8 }) {
      Text(header ? '页眉字体' : '页脚字体').layoutWeight(1)
      Select(BAND_FONTS).attributeModifier(this.optionGlass()).selected(this.fontIndex(header)).value(BAND_FONTS[this.fontIndex(header)].value)
        .onSelect((index: number) => this.setBandFont(header, index))
    }.width('100%')
    if (header) {
      this.numberControl('章节标题字号', 'headerFontSize', 10, 40)
      this.numberControl('章号及书源字号', 'headerSubtitleSize', 8, 28)
      this.numberControl('屏幕顶部到页眉', 'headerOffset', 0, 60, 0.1)
      this.numberControl('页眉到正文', 'headerBodyGap', 0, 120, 0.1)
      Row({ space: 8 }) {
        Text('章节标题与书源对齐').layoutWeight(1)
        Select(ALIGN_OPTIONS).attributeModifier(this.optionGlass()).selected(this.draft.headerAlignment ?? 0)
          .value(ALIGN_OPTIONS[this.draft.headerAlignment ?? 0].value).onSelect((index: number) => {
            const next = copyReaderConfig(this.draft);
            next.headerAlignment = index;
            this.draft = next;
          })
      }.width('100%')
    } else {
      this.numberControl('页脚字号', 'footerFontSize', 8, 28)
      this.numberControl('正文到页脚', 'footerBodyGap', 0, 120, 0.1)
      this.numberControl('页脚到屏幕底部', 'footerOffset', 0, 60, 0.1)
    }
    ForEach([0, 1, 2], (position: number) => {
      Row({ space: 8 }) {
        Text(`${header ? '页眉' : '页脚'}${['左侧', '中间', '右侧'][position]}附加信息`).layoutWeight(1).fontSize(14)
        Select(TIP_OPTIONS).attributeModifier(this.optionGlass()).selected(READER_TIP_VALUES.indexOf((header ? this.draft.headerTips : this.draft.footerTips)[position]))
          .value(READER_TIP_LABELS[READER_TIP_VALUES.indexOf((header ? this.draft.headerTips : this.draft.footerTips)[position])])
          .onSelect((index: number) => this.setBandTip(header, position, index))
      }.width('100%')
    }, (position: number) => `${position}`)
    Row({ space: 8 }) {
      Text('显示分隔线').layoutWeight(1)
      Toggle({ type: ToggleType.Switch, isOn: header ? this.draft.showHeaderLine : this.draft.showFooterLine })
        .selectedColor(this.appStyle?.accent ?? this.colors.accent)
        .accessibilityText(header ? '显示页眉分隔线' : '显示页脚分隔线')
        .onChange((visible: boolean) => {
          const next = copyReaderConfig(this.draft);
          if (header) next.showHeaderLine = visible;
          else next.showFooterLine = visible;
          this.draft = next;
        })
    }.width('100%')
  }

  @Builder
  private bodyControls() {
    if (this.draft.fontAsset) {
      Text('正文使用已导入的字体，可在阅读器设置中恢复内置字体。').fontSize(12).fontColor(this.colors.secondary)
    }
    Row({ space: 8 }) {
      Text('正文内置字体').layoutWeight(1)
      Select(BODY_FONTS).attributeModifier(this.optionGlass()).selected(READER_FONT_FAMILIES.indexOf(this.draft.fontFamily))
        .value(BODY_FONTS[READER_FONT_FAMILIES.indexOf(this.draft.fontFamily)].value).enabled(!this.draft.fontAsset)
        .onSelect((index: number) => {
          const next = copyReaderConfig(this.draft);
          next.fontFamily = READER_FONT_FAMILIES[index];
          this.draft = next;
        })
    }.width('100%')
    Row({ space: 8 }) {
      Text('字重').layoutWeight(1)
      Select(WEIGHT_OPTIONS).attributeModifier(this.optionGlass()).selected(this.draft.textBold).value(WEIGHT_OPTIONS[this.draft.textBold].value)
        .onSelect((index: number) => {
          const next = copyReaderConfig(this.draft);
          next.textBold = index;
          this.draft = next;
        })
    }.width('100%')
    Row({ space: 8 }) {
      Text('正文对齐').layoutWeight(1)
      Select(BODY_ALIGN_OPTIONS).attributeModifier(this.optionGlass()).selected(this.draft.justifyText === true ? 1 : 0)
        .value(BODY_ALIGN_OPTIONS[this.draft.justifyText === true ? 1 : 0].value)
        .onSelect((index: number) => {
          const next = copyReaderConfig(this.draft);
          next.justifyText = index === 1;
          this.draft = next;
        })
    }.width('100%')
    this.numberControl('正文字号', 'fontSize', 14, 36)
    this.numberControl('行距', 'lineSpacing', READER_MIN_LINE_SPACING, READER_MAX_LINE_SPACING, 0.1, '倍')
    this.numberControl('段距', 'paragraphSpacing', 0, 32, 0.1)
    this.numberControl('字间距', 'letterSpacing', 0, 4, 0.1)
  }

  private chapterTitleFontIndex(): number {
    return this.draft.chapterTitleFont === undefined ? 0 : READER_FONT_FAMILIES.indexOf(this.draft.chapterTitleFont) + 1;
  }

  private setChapterTitleColor(input: string): void {
    this.titleColorInput = input;
    try {
      const next = copyReaderConfig(this.draft);
      next.chapterTitleColor = normalizeThemeColor(input);
      this.draft = next;
      this.validate('chapterTitleColor', true);
    } catch (_) {
      this.validate('chapterTitleColor', false);
    }
  }

  @Builder
  private chapterTitleControls() {
    Row({ space: 8 }) {
      Text('显示章首标题').layoutWeight(1)
      Toggle({ type: ToggleType.Switch, isOn: this.draft.showChapterTitle === true })
        .selectedColor(this.appStyle?.accent ?? this.colors.accent)
        .accessibilityText('显示章首标题').onChange((visible: boolean) => {
          const next = copyReaderConfig(this.draft);
          next.showChapterTitle = visible;
          this.draft = next;
        })
    }.width('100%')
    Row({ space: 8 }) {
      Text('章首标题字体').layoutWeight(1)
      Select(BAND_FONTS).attributeModifier(this.optionGlass()).selected(this.chapterTitleFontIndex()).value(BAND_FONTS[this.chapterTitleFontIndex()].value)
        .onSelect((index: number) => {
          const next = copyReaderConfig(this.draft);
          next.chapterTitleFont = index === 0 ? undefined : READER_FONT_FAMILIES[index - 1];
          this.draft = next;
        })
    }.width('100%')
    Row({ space: 8 }) {
      Text('章首标题字号').layoutWeight(1)
      Select(TITLE_STYLE_OPTIONS).attributeModifier(this.optionGlass()).selected(this.draft.chapterTitleSize === undefined ? 0 : 1)
        .value(TITLE_STYLE_OPTIONS[this.draft.chapterTitleSize === undefined ? 0 : 1].value)
        .onSelect((index: number) => {
          const next = copyReaderConfig(this.draft);
          next.chapterTitleSize = index === 0 ? undefined : readerChapterTitleSize(this.draft);
          this.draft = next;
          this.validate('chapterTitleSize', true);
        })
    }.width('100%')
    if (this.draft.chapterTitleSize !== undefined) {
      this.numberControl('自定义标题字号', 'chapterTitleSize', 10, 48)
    }
    Row({ space: 8 }) {
      Text('章首标题颜色').layoutWeight(1)
      Select(TITLE_STYLE_OPTIONS).attributeModifier(this.optionGlass()).selected(this.draft.chapterTitleColor === undefined ? 0 : 1)
        .value(TITLE_STYLE_OPTIONS[this.draft.chapterTitleColor === undefined ? 0 : 1].value)
        .onSelect((index: number) => {
          const next = copyReaderConfig(this.draft);
          next.chapterTitleColor = index === 0 ? undefined : (next.chapterTitleColor ?? `#FF${this.colors.text.slice(-6)}`);
          this.titleColorInput = next.chapterTitleColor === undefined ? '' : `#${next.chapterTitleColor.slice(-6)}`;
          this.draft = next;
          this.validate('chapterTitleColor', true);
        })
    }.width('100%')
    if (this.draft.chapterTitleColor !== undefined) {
      TextInput({ text: this.titleColorInput, placeholder: '#35644E' }).width('100%').height(44).maxLength(7)
        .accessibilityText('标题颜色 RGB').onChange((value: string) => this.setChapterTitleColor(value))
      if (this.invalidFields.includes('chapterTitleColor')) {
        Text('请输入六位 RGB 色值，例如 #35644E').fontSize(12).fontColor('#FFC23B30')
      }
    }
    this.numberControl('标题后空行', 'chapterTitleGapLines', 0, 20, 0.1, '行')
  }

  build() {
    Column({ space: 10 }) {
      Row() {
        RoundBackButton({ arrowColor: this.colors.text, circleColor: this.colors.background,
          reduceMotion: this.current.reduceMotion, available: !this.saving, action: (): void => this.close() })
      }.width('100%').constraintSize({ minHeight: 44 })
      Text(this.section).width('100%').fontSize(25).fontWeight(FontWeight.Medium).fontColor(this.colors.text)
      Text('实时预览').width('100%').fontSize(13).fontColor(this.colors.secondary)
      Scroll() { this.preview() }.width('100%').constraintSize({ maxHeight: '37%' }).align(Alignment.Top).scrollBar(BarState.Off)
      Scroll() {
        Column({ space: 10 }) {
          if (this.section === '正文') {
            this.bodyControls()
          } else if (this.section === '章首标题') {
            this.chapterTitleControls()
          } else if (this.section === '页眉' || this.section === '页脚') {
            this.bandControls(this.section === '页眉')
          } else if (this.section === '正文边距') {
            this.numberControl('左边距', 'contentPaddingLeft', 0, 60, 0.1)
            this.numberControl('右边距', 'contentPaddingRight', 0, 60, 0.1)
          }
        }.width('100%').padding({ bottom: 10 })
      }.width('100%').layoutWeight(1).align(Alignment.Top).scrollBar(BarState.Off)
      if (this.saveError) Text(this.saveError).width('100%').fontSize(13).fontColor('#FFC23B30')
      Row({ space: 8 }) {
        Button('取消', { buttonStyle: ButtonStyleMode.NORMAL }).attributeModifier(this.actionGlass())
          .layoutWeight(1).constraintSize({ minHeight: 44 }).enabled(!this.saving).onClick(() => this.close())
        Button(this.saving ? '保存中…' : '确认', { buttonStyle: ButtonStyleMode.NORMAL }).attributeModifier(this.actionGlass())
          .layoutWeight(1).constraintSize({ minHeight: 44 }).enabled(!this.saving && this.invalidFields.length === 0)
          .onClick(() => this.confirm(copyReaderConfig(this.draft)))
      }.width('100%').padding({ bottom: 16 + this.bottomInset })
    }.width('100%').height('100%').padding({ left: 16, right: 16, top: this.topInset })
      .backgroundColor(this.colors.panel)
  }
}
