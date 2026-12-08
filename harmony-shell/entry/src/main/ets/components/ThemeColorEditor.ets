import { AppActionGlass } from './AppNavigationGlass';
import { appRevealTransition } from './AppPageMotion';
import { HARMONY_BUTTON_BLUE, ThemeColors, normalizeThemeColor } from '../core/book/ReaderConfigStore';
import { colorOn, SavedTheme, APP_MOTION_DAMPING_KEY, DEFAULT_APP_MOTION_DAMPING } from '../core/book/AppAppearance';

const COLOR_LABELS: string[] = ['页面背景', '卡片背景', '主要文字', '次要文字', '按钮与强调色', '界面标题', '功能图标'];

@Component
export struct ThemeColorEditor {
  @Prop glassLevel: number = 0;
  @Prop colors: ThemeColors = { background: '#FFF1F3F5', panel: '#FFFFFFFF', text: '#FF222222',
    secondary: '#FF555555', accent: HARMONY_BUTTON_BLUE };
  @Prop canEdit: boolean = true;
  @Prop reduceMotion: boolean = false;
  @StorageProp(APP_MOTION_DAMPING_KEY) private motionDamping: number = DEFAULT_APP_MOTION_DAMPING;
  @Prop dark: boolean = false;
  @Prop savedThemes: SavedTheme[] = [];
  @State private themeName: string = '';
  @State private savingTheme: boolean = false;
  saveNamed: (name: string, colors: ThemeColors) => Promise<boolean> = async () => false;
  save: (colors: ThemeColors | null) => void = (_colors: ThemeColors | null): void => {};
  @State private editing: boolean = false;
  @State private fields: string[] = [];
  @State private error: string = '';

  private actionGlass(primary: boolean = false): AppActionGlass {
    return new AppActionGlass(this.glassLevel, primary ? this.colors.accent : this.colors.panel,
      22, this.reduceMotion, primary, undefined, colorOn(this.colors.background) === '#FF000000');
  }

  private colorValues(): string[] {
    return [this.colors.background, this.colors.panel, this.colors.text, this.colors.secondary, this.colors.accent,
      this.colors.title ?? this.colors.text, this.colors.icon ?? this.colors.text];
  }

  private open(): void {
    this.fields = this.colorValues().map((value: string): string => `#${value.slice(-6)}`);
    this.error = '';
    this.themeName = '';
    this.editing = true;
  }

  private change(index: number, value: string): void {
    const next = this.fields.slice();
    next[index] = value;
    this.fields = next;
    this.error = '';
  }

  private previewColor(index: number): string {
    const draft = this.fields[index];
    if (this.editing && draft && /^#?[0-9a-f]{6}$/i.test(draft.trim())) return normalizeThemeColor(draft);
    return this.colorValues()[index];
  }

  private editedColors(): ThemeColors {
    const values = this.fields.map((value: string): string => normalizeThemeColor(value));
    if ((colorOn(values[0]) === '#FFFFFFFF') !== this.dark) {
      throw new Error(this.dark ? '请选择暗色背景' : '请选择浅色背景');
    }
    return { background: values[0], panel: values[1], text: values[2], secondary: values[3], accent: values[4],
      title: values[5], icon: values[6] };
  }

  private async commit(named: boolean): Promise<void> {
    if (!this.canEdit || this.savingTheme) return;
    try {
      const colors = this.editedColors();
      if (named) {
        const name = this.themeName.trim();
        if (!name) throw new Error('请输入主题名称');
        this.savingTheme = true;
        if (!await this.saveNamed(name, colors)) throw new Error('主题保存失败，请检查存储或主题数量');
        this.themeName = '';
      } else {
        this.save(colors);
        this.editing = false;
      }
      this.error = '';
    } catch (error) {
      this.error = error instanceof Error ? error.message : '颜色无效';
    } finally {
      this.savingTheme = false;
    }
  }

  @Builder
  private buildPreview() {
    Column() {
      Row({ space: 12 }) {
        Column({ space: 4 }) {
          Text('配色预览').fontSize(16).fontWeight(FontWeight.Medium).fontColor(this.previewColor(5))
          Text('主要文字').fontSize(13).fontColor(this.previewColor(2))
          Text('提示文字').fontSize(12).fontColor(this.previewColor(3))
        }.layoutWeight(1).alignItems(HorizontalAlign.Start)
        Text('按钮').fontSize(13).fontWeight(FontWeight.Medium)
          .fontColor(colorOn(this.previewColor(4))).backgroundColor(this.previewColor(4))
          .padding({ left: 14, right: 14, top: 8, bottom: 8 }).borderRadius(18)
      }.width('100%').padding(12).borderRadius(12).backgroundColor(this.previewColor(1))
    }.width('100%').padding(12).borderRadius(16)
      .backgroundColor(this.previewColor(0)).border({ width: 1, color: '#29808080' })
  }

  build() {
    Column({ space: 10 }) {
      this.buildPreview()
      if (this.editing) {
        Column({ space: 10 }) {
          ForEach(COLOR_LABELS, (label: string, index: number) => {
            Row({ space: 10 }) {
              Circle({ width: 18, height: 18 }).fill(this.previewColor(index)).stroke('#808080').strokeWidth(1)
              Text(label).layoutWeight(1).fontSize(13)
              TextInput({ text: this.fields[index], placeholder: '#0A59F7' })
                .width(124).height(36).maxLength(7).accessibilityText(label)
                .onChange((value: string) => this.change(index, value))
            }.width('100%')
          }, (label: string): string => label)
          TextInput({ text: this.themeName, placeholder: '主题名称 · 同名会更新' })
            .maxLength(32).enabled(!this.savingTheme).onChange((value: string) => { this.themeName = value; })
          Button('保存为自定义主题').attributeModifier(this.actionGlass())
            .enabled(this.canEdit && !this.savingTheme && this.themeName.trim().length > 0)
            .onClick(() => { void this.commit(true); })
          if (this.error) Text(this.error).width('100%').fontSize(13).fontColor('#FFC23B30')
          Row({ space: 8 }) {
            Button('应用配色').attributeModifier(this.actionGlass(true)).enabled(this.canEdit && !this.savingTheme)
              .onClick(() => { void this.commit(false); })
            Button('取消').attributeModifier(this.actionGlass()).enabled(!this.savingTheme)
              .onClick(() => { this.editing = false; })
          }.width('100%')
        }.width('100%')
          .transition(appRevealTransition(this.motionDamping, this.reduceMotion, -6))
      } else {
        if (this.savedThemes.length > 0) {
          Select(this.savedThemes.map((theme: SavedTheme): SelectOption => ({ value: theme.name })))
            .value('已保存的主题').enabled(this.canEdit)
            .onSelect((index: number) => {
              const theme = this.savedThemes[index];
              if (theme !== undefined && theme.dark === this.dark) this.save(theme.colors);
            })
        }
        Row({ space: 8 }) {
          Button('自定义颜色').attributeModifier(this.actionGlass()).enabled(this.canEdit).onClick(() => this.open())
          Button('恢复配色').attributeModifier(this.actionGlass()).enabled(this.canEdit)
            .onClick(() => this.save(null))
        }.width('100%')
      }
    }.width('100%')
  }
}
