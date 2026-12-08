import { AppActionGlass, AppActionRow, AppControlGlass } from './AppNavigationGlass';
import { appRevealTransition } from './AppPageMotion';
import { colorOn, IMMERSIVE_LEVEL_KEY, APP_MOTION_DAMPING_KEY, DEFAULT_APP_MOTION_DAMPING } from '../core/book/AppAppearance';
import { ThemeColors } from '../core/book/ReaderConfigStore';
import { common } from '@kit.AbilityKit';
import { ReplaceRule, normalizeReplaceRule, mergeReplaceRules } from '../core/book/ReplaceRule';
import { ReplaceRuleService } from '../core/book/ReplaceRuleService';

function newDraft(): ReplaceRule {
  return { id: 0, name: '', group: '', pattern: '', replacement: '', scope: '', excludeScope: '',
    scopeTitle: false, scopeContent: true, isEnabled: true, isRegex: true, timeoutMillisecond: 3000, order: 0 };
}

@Component
export struct ReplaceRuleManager {
  @StorageProp(IMMERSIVE_LEVEL_KEY) private immersiveLevel: number = 0;
  @Prop appColors: ThemeColors | null = null;
  @Prop appGlassLevel: number = -1;
  @Prop reduceMotion: boolean = false;
  @StorageProp(APP_MOTION_DAMPING_KEY) private motionDamping: number = DEFAULT_APP_MOTION_DAMPING;
  @Link rules: ReplaceRule[];
  @Prop selectedText: string = '';
  @Prop ready: boolean = false;
  @Prop loadError: string = '';
  @Prop bottomInset: number = 0;
  @State private editing: boolean = false;
  @State private busy: boolean = false;
  @State private draft: ReplaceRule = newDraft();
  @State private sample: string = '';
  @State private previewText: string = '';
  @State private message: string = '';
  @State private filter: string = '';
  @State private visibleLimit: number = 20;
  private readonly ruleScroller: Scroller = new Scroller();
  @State private confirmingDelete: number = 0;

  aboutToAppear(): void {
    if (!this.selectedText) return;
    this.startEdit(newDraft());
    this.draft.pattern = this.selectedText;
    this.draft.isRegex = false;
    this.sample = this.selectedText;
  }

  private actionGlass(): AppActionGlass {
    return new AppActionGlass(this.appGlassLevel < 0 ? this.immersiveLevel : this.appGlassLevel,
      this.appColors?.background ?? '#FFFFFFFF', 12, this.reduceMotion);
  }

  private primaryGlass(): AppControlGlass<ButtonAttribute> {
    return new AppControlGlass<ButtonAttribute>(this.appGlassLevel < 0 ? this.immersiveLevel : this.appGlassLevel,
      this.appColors?.accent ?? '#FF0A59F7', 22, false, true, this.reduceMotion, true, true,
      colorOn(this.appColors?.background ?? '#FFF1F3F5') === '#FF000000');
  }

  private matchingRules(): ReplaceRule[] {
    const query = this.filter.trim().toLowerCase();
    return this.rules.filter((rule: ReplaceRule): boolean => `${rule.name} ${rule.group}`.toLowerCase().includes(query));
  }

  private visibleRules(): ReplaceRule[] {
    return this.matchingRules().slice(0, this.visibleLimit);
  }

  private service(): ReplaceRuleService {
    return new ReplaceRuleService(this.getUIContext().getHostContext() as common.UIAbilityContext);
  }

  private startEdit(rule: ReplaceRule): void {
    this.draft = rule.id === 0 ? newDraft() : normalizeReplaceRule(rule);
    this.sample = '';
    this.previewText = '';
    this.message = '';
    this.editing = true;
  }

  private async persist(next: ReplaceRule[], message: string): Promise<void> {
    await this.service().save(next);
    this.rules = next;
    this.getUIContext().getPromptAction().showToast({ message: message, duration: 2500 });
  }

  private async perform(action: () => Promise<void>): Promise<void> {
    if (this.busy || !this.ready) return;
    this.busy = true;
    this.message = '';
    try {
      await action();
    } catch (error) {
      this.message = error instanceof Error ? error.message : '替换规则操作失败';
    } finally {
      this.busy = false;
    }
  }

  private move(rule: ReplaceRule, offset: number): void {
    const index = this.rules.findIndex((item: ReplaceRule): boolean => item.id === rule.id);
    const target = index + offset;
    if (target < 0 || target >= this.rules.length) return;
    const next = this.rules.slice();
    next[index] = next[target];
    next[target] = rule;
    const ordered = next.map((item: ReplaceRule, order: number): ReplaceRule => {
      const copy = normalizeReplaceRule(item);
      copy.order = order;
      return copy;
    });
    this.perform(async (): Promise<void> => this.persist(ordered, '已调整执行顺序'));
  }

  private setRuleEnabled(rule: ReplaceRule, value: boolean): void {
    const updated = normalizeReplaceRule(rule);
    updated.isEnabled = value;
    this.perform(async (): Promise<void> => this.persist(mergeReplaceRules(this.rules, [updated]), '已保存启停状态'));
  }

  @Builder
  private ruleRow(rule: ReplaceRule) {
    Column({ space: 2 }) {
      Row({ space: 8 }) {
        Button({ type: ButtonType.Normal, buttonStyle: ButtonStyleMode.TEXTUAL }) {
          Row({ space: 10 }) {
            SymbolGlyph($r('sys.symbol.doc_text')).fontSize(20)
              .fontColor([this.appColors?.accent ?? '#FF0A59F7']).accessibilityLevel('no')
            Column({ space: 3 }) {
              Text(rule.name || '未命名规则').fontSize(16).fontWeight(FontWeight.Medium).width('100%')
                .fontColor(this.appColors?.text ?? $r('app.color.status_text'))
                .maxLines(2).textOverflow({ overflow: TextOverflow.Ellipsis })
              Text(`${rule.group || '未分组'} · ${rule.isRegex ? '正则' : '文本'} · ${rule.scopeTitle ? '标题 ' : ''}${rule.scopeContent ? '正文' : ''}`)
                .width('100%').fontSize(13).fontColor(this.appColors?.secondary ?? $r('app.color.secondary_text'))
            }.layoutWeight(1)
            SymbolGlyph($r('sys.symbol.chevron_right')).fontSize(15)
              .fontColor([this.appColors?.secondary ?? $r('app.color.secondary_text')]).accessibilityLevel('no')
          }.width('100%')
        }.attributeModifier(new AppActionRow(this.appGlassLevel < 0 ? this.immersiveLevel : this.appGlassLevel,
          this.appColors?.background ?? '#FFFFFFFF', 12, this.reduceMotion))
          .layoutWeight(1).constraintSize({ minHeight: 52 })
          .padding({ left: 8, right: 4, top: 7, bottom: 7 }).enabled(!this.busy)
          .accessibilityText(`编辑 ${rule.name || '未命名规则'}`).onClick(() => this.startEdit(rule))
        Toggle({ type: ToggleType.Switch, isOn: rule.isEnabled })
          .selectedColor(this.appColors?.accent ?? '#FF0A59F7')
          .accessibilityText('启用 ' + (rule.name || '未命名规则')).enabled(!this.busy)
          .onChange((value: boolean): void => this.setRuleEnabled(rule, value))
      }.width('100%')
      Row({ space: 6 }) {
        Button('上移', { buttonStyle: ButtonStyleMode.TEXTUAL }).attributeModifier(this.actionGlass())
          .constraintSize({ minHeight: 44 }).enabled(!this.busy && this.rules[0].id !== rule.id)
          .onClick((): void => this.move(rule, -1))
        Button('下移', { buttonStyle: ButtonStyleMode.TEXTUAL }).attributeModifier(this.actionGlass())
          .constraintSize({ minHeight: 44 }).enabled(!this.busy && this.rules[this.rules.length - 1].id !== rule.id)
          .onClick((): void => this.move(rule, 1))
        Button(this.confirmingDelete === rule.id ? '确认删除' : '删除', { buttonStyle: ButtonStyleMode.TEXTUAL })
          .attributeModifier(this.actionGlass()).constraintSize({ minHeight: 44 }).enabled(!this.busy)
          .onClick((): void => {
            if (this.confirmingDelete !== rule.id) {
              this.confirmingDelete = rule.id;
              return;
            }
            this.confirmingDelete = 0;
            this.perform(async (): Promise<void> => this.persist(
              this.rules.filter((item: ReplaceRule): boolean => item.id !== rule.id), '已删除规则'));
          })
      }.width('100%').justifyContent(FlexAlign.End)
      Divider().strokeWidth(1).color(`#20${(this.appColors?.text ?? '#FF303030').slice(-6)}`)
        .margin({ left: 10, right: 10 })
    }.width('100%').padding({ left: 4, right: 4 })
  }

  @Builder
  private field(label: string, value: string, limit: number, change: (text: string) => void) {
    Column({ space: 4 }) {
      Text(label).width('100%').fontSize(13).fontColor(this.appColors?.secondary ?? $r('app.color.secondary_text'))
      TextInput({ text: value, placeholder: label }).width('100%').maxLength(limit).enabled(!this.busy).onChange(change)
    }.width('100%')
  }

  @Builder
  private flag(label: string, value: boolean, change: (enabled: boolean) => void) {
    Row() {
      Text(label).layoutWeight(1).fontColor(this.appColors?.text ?? $r('app.color.status_text'))
      Toggle({ type: ToggleType.Switch, isOn: value }).selectedColor(this.appColors?.accent ?? '#FF0A59F7')
        .accessibilityText(label).enabled(!this.busy).onChange(change)
    }.width('100%').constraintSize({ minHeight: 48 })
  }

  @Builder
  private editor() {
    Column({ space: 10 }) {
      this.field('规则名称', this.draft.name, 256, (value: string): void => { this.draft.name = value; })
      this.field('分组', this.draft.group, 1024, (value: string): void => { this.draft.group = value; })
      this.field('匹配表达式', this.draft.pattern, 8192, (value: string): void => { this.draft.pattern = value; })
      this.field('替换为（留空即删除匹配文字）', this.draft.replacement, 8192,
        (value: string): void => { this.draft.replacement = value; })
      this.field('适用范围（书名或书源地址，留空为全局）', this.draft.scope, 4096,
        (value: string): void => { this.draft.scope = value; })
      this.field('排除范围（书名或书源地址）', this.draft.excludeScope, 4096,
        (value: string): void => { this.draft.excludeScope = value; })
      this.flag('使用正则', this.draft.isRegex, (value: boolean): void => { this.draft.isRegex = value; })
      this.flag('作用于章节标题', this.draft.scopeTitle, (value: boolean): void => { this.draft.scopeTitle = value; })
      this.flag('作用于正文', this.draft.scopeContent, (value: boolean): void => { this.draft.scopeContent = value; })
      TextArea({ placeholder: '粘贴要测试的样本文字', text: this.sample }).barState(BarState.Off).height(90).maxLength(65536)
        .enabled(!this.busy).onChange((value: string): void => { this.sample = value; })
      Button('预览替换', { buttonStyle: ButtonStyleMode.TEXTUAL }).attributeModifier(this.actionGlass()).width('100%').constraintSize({ minHeight: 44 }).enabled(!this.busy)
        .onClick((): void => {
          this.previewText = '';
          this.perform(async (): Promise<void> => {
            const result = await this.service().preview(normalizeReplaceRule(this.draft), this.sample);
            this.previewText = result.slice(0, 4000);
            this.message = result === this.sample ? '样本文字未变化' : (result.length === 0 ? '替换结果为空' : '替换结果');
          });
        })
      if (this.previewText.length > 0) {
        Text(this.previewText).width('100%').fontColor(this.appColors?.text ?? $r('app.color.status_text')).copyOption(CopyOptions.LocalDevice)
      }
      Row({ space: 8 }) {
        Button('取消编辑', { buttonStyle: ButtonStyleMode.TEXTUAL }).attributeModifier(this.actionGlass()).layoutWeight(1).constraintSize({ minHeight: 44 }).enabled(!this.busy).onClick((): void => { this.editing = false; })
        Button('保存规则', { buttonStyle: ButtonStyleMode.NORMAL }).attributeModifier(this.primaryGlass())
          .fontColor(colorOn(this.appColors?.accent ?? '#FF0A59F7')).layoutWeight(1).constraintSize({ minHeight: 44 }).enabled(!this.busy).onClick((): void => {
          this.perform(async (): Promise<void> => {
            const updated = normalizeReplaceRule(this.draft);
            if (!updated.scopeTitle && !updated.scopeContent) throw new Error('请至少选择一个作用位置');
            if (updated.isRegex) await this.service().preview(updated, '');
            if (updated.id === 0 && this.rules.length > 0) updated.order = this.rules[this.rules.length - 1].order;
            await this.persist(mergeReplaceRules(this.rules, [updated]), '规则已保存');
            this.editing = false;
          });
        })
      }.width('100%')
    }.width('100%')
      .transition(appRevealTransition(this.motionDamping, this.reduceMotion, -6))
  }

  build() {
    Scroll(this.ruleScroller) {
      Column({ space: 10 }) {
        if (!this.ready) {
          Text(this.loadError || '正在读取规则…').width('100%').fontColor(this.appColors?.secondary ?? $r('app.color.secondary_text'))
        } else if (this.editing) {
          this.editor()
        } else {
          Row({ space: 8 }) {
            Button('新建', { buttonStyle: ButtonStyleMode.NORMAL }).attributeModifier(this.primaryGlass())
          .fontColor(colorOn(this.appColors?.accent ?? '#FF0A59F7')).layoutWeight(1).constraintSize({ minHeight: 44 }).enabled(!this.busy).onClick((): void => this.startEdit(newDraft()))
            Button('导入 JSON', { buttonStyle: ButtonStyleMode.TEXTUAL }).attributeModifier(this.actionGlass()).layoutWeight(1).constraintSize({ minHeight: 44 }).enabled(!this.busy).onClick((): void => {
              this.perform(async (): Promise<void> => {
                const imported = await this.service().selectImport();
                if (imported !== null) await this.persist(mergeReplaceRules(this.rules, imported), `已导入 ${imported.length} 条规则`);
              });
            })
            Button('导出 JSON', { buttonStyle: ButtonStyleMode.TEXTUAL }).attributeModifier(this.actionGlass()).layoutWeight(1).constraintSize({ minHeight: 44 }).enabled(!this.busy && this.rules.length > 0).onClick((): void => {
              this.perform(async (): Promise<void> => {
                if (await this.service().selectExport(this.rules)) {
                   this.getUIContext().getPromptAction().showToast({ message: '已导出替换规则', duration: 2500 });
                 }
              });
            })
          }.width('100%')
          TextInput({ text: this.filter, placeholder: '按名称或分组筛选' }).width('100%')
            .onChange((value: string): void => { this.filter = value; this.visibleLimit = 20; })
          if (this.rules.length === 0) {
            Text('暂无规则，可新建或导入安卓版的 replaceRule.json。')
              .width('100%').fontSize(14).fontColor(this.appColors?.secondary ?? $r('app.color.secondary_text'))
          }
          ForEach(this.visibleRules(), (rule: ReplaceRule) => { this.ruleRow(rule) },
            (rule: ReplaceRule): string => JSON.stringify(rule))
        }
        if (this.message.length > 0) {
          Text(this.message).width('100%').fontSize(13).fontColor(this.appColors?.text ?? $r('app.color.status_text'))
        }
      }.width('100%').padding({ bottom: 14 + this.bottomInset })
    }.width('100%').layoutWeight(1).align(Alignment.Top).scrollBar(BarState.Off)
      .onWillScroll((_x: number, y: number, _state: ScrollState, source: ScrollSource) => {
        if (source === ScrollSource.DRAG && y > 0 && this.ruleScroller.isAtEnd() &&
          !this.editing && this.visibleLimit < this.matchingRules().length) this.visibleLimit += 20;
      })
  }
}
