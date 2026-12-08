import { APP_MOTION_DAMPING_KEY, DEFAULT_APP_MOTION_DAMPING } from '../core/book/AppAppearance';
import { appRevealTransition } from './AppPageMotion';
import { AppActionGlass, AppOptionGlass } from './AppNavigationGlass';
import { ThemeColors } from '../core/book/ReaderConfigStore';
import { BOOK_SOURCE_EDIT_SECTIONS, BookSourceEditField, applySourceEditValues,
  getSourceEditValues } from '../core/source/BookSourceEdit';

/** 原生书源编辑器。分区输入与完整 JSON 共用一个内存草稿。 */
@Component
export struct BookSourceEditor {
  @Prop glassLevel: number = 0;
  @Prop reduceMotion: boolean = false;
  @StorageProp(APP_MOTION_DAMPING_KEY) private motionDamping: number = DEFAULT_APP_MOTION_DAMPING;
  @Prop appColors: ThemeColors | null = null;
  @Prop initialJson: string = '';
  @Prop sourceId: string = '';
  @Prop bottomInset: number = 0;
  onSave: (json: string) => Promise<void> = async () => {};
  onDirty: () => void = () => {};
  @State private section: number = 0;
  @State private values: string[] = [];
  @State private jsonText: string = '';
  @State private error: string = '';
  @State private saving: boolean = false;
  private readonly scroll: Scroller = new Scroller();

  aboutToAppear(): void {
    this.jsonText = this.initialJson;
    this.values = getSourceEditValues(this.jsonText, BOOK_SOURCE_EDIT_SECTIONS[0].fields);
  }

  private readDraft(): string {
    const fields: BookSourceEditField[] = BOOK_SOURCE_EDIT_SECTIONS[this.section].fields;
    return fields.length === 0 ? this.jsonText : applySourceEditValues(this.jsonText, fields, this.values);
  }

  private switchSection(index: number): void {
    if (index === this.section || this.saving) return;
    try {
      const json: string = this.readDraft();
      // 完整 JSON 无效时仍停在原页，用户可修正，避免切换时丢弃文本。
      const values: string[] = getSourceEditValues(json, BOOK_SOURCE_EDIT_SECTIONS[index].fields);
      this.jsonText = json;
      this.values = values;
      this.section = index;
      this.error = '';
      this.scroll.scrollEdge(Edge.Top);
    } catch (error) {
      this.error = error instanceof Error ? error.message : '无法切换编辑分区';
    }
  }

  private updateValue(index: number, value: string): void {
    const next: string[] = this.values.slice();
    next[index] = value;
    this.values = next;
    this.onDirty();
  }

  private async save(): Promise<void> {
    if (this.saving) return;
    this.saving = true;
    this.error = '';
    try {
      await this.onSave(this.readDraft());
    } catch (error) {
      this.error = error instanceof Error ? error.message : '保存书源失败';
    } finally {
      this.saving = false;
    }
  }

  build() {
    Column({ space: 10 }) {
      Select(BOOK_SOURCE_EDIT_SECTIONS.map((item): SelectOption => ({ value: item.label })))
        .attributeModifier(new AppOptionGlass(this.glassLevel, this.appColors?.background ?? '#FFFFFFFF',
          this.appColors?.accent ?? '#FF0A59F7', this.reduceMotion))
        .selected(this.section)
        .value(BOOK_SOURCE_EDIT_SECTIONS[this.section].label)
        .width('100%')
        .enabled(!this.saving)
        .onSelect((index: number) => this.switchSection(index))
      Scroll(this.scroll) {
        Column({ space: 12 }) {
          // 切换分区时按分区号重建，让分段切换与其它路由拥有同一套进入动效。
          ForEach([this.section], (section: number) => {
            Column({ space: 12 }) {
                if (section === 0) {
                  Text('书源标识')
                    .fontSize(14)
                    .fontColor(this.appColors?.text ?? $r('app.color.status_text'))
                  Text(this.sourceId)
                    .fontSize(13)
                    .fontColor(this.appColors?.secondary ?? $r('app.color.secondary_text'))
                    .width('100%')
                }
                if (BOOK_SOURCE_EDIT_SECTIONS[section].fields.length === 0) {
                  TextArea({ text: this.jsonText, placeholder: '单个书源的 JSON 对象' }).barState(BarState.Off)
                    .fontFamily('monospace')
                    .fontSize(13)
                    .width('100%')
                    .height(440)
                    .enabled(!this.saving)
                    .backgroundColor(this.appColors?.panel ?? $r('app.color.card_background'))
                    .onChange((value: string) => {
                      this.jsonText = value;
                      this.onDirty();
                    })
                } else {
                  ForEach(BOOK_SOURCE_EDIT_SECTIONS[section].fields, (field: BookSourceEditField, index: number) => {
                    Column({ space: 6 }) {
                      Text(field.label)
                        .fontSize(14)
                        .fontColor(this.appColors?.text ?? $r('app.color.status_text'))
                      if (field.multiline || field.object) {
                        TextArea({ text: this.values[index], placeholder: field.label }).barState(BarState.Off)
                          .width('100%')
                          .height(field.object ? 178 : 110)
                          .fontSize(14)
                          .enabled(!this.saving)
                          .backgroundColor(this.appColors?.panel ?? $r('app.color.card_background'))
                          .onChange((value: string) => this.updateValue(index, value))
                      } else {
                        TextInput({ text: this.values[index], placeholder: field.label })
                          .width('100%')
                          .height(44)
                          .fontSize(14)
                          .enabled(!this.saving)
                          .backgroundColor(this.appColors?.panel ?? $r('app.color.card_background'))
                          .onChange((value: string) => this.updateValue(index, value))
                      }
                    }
                    .width('100%')
                    .alignItems(HorizontalAlign.Start)
                  }, (field: BookSourceEditField) => (field.parent ?? '') + '.' + field.key)
                }
            }.width('100%').transition(appRevealTransition(this.motionDamping, this.reduceMotion, -6))
          }, (section: number): string => section.toString())
        }
        .width('100%')
        .alignItems(HorizontalAlign.Start)
        .padding({ bottom: 10 })
      }.scrollBar(BarState.Off)
      .width('100%')
      .layoutWeight(1)
      if (this.error.length > 0) {
        Text(this.error)
          .fontSize(14)
          .fontColor('#FFC23B30')
          .width('100%')
      }
      Button(this.saving ? '正在保存…' : '保存书源', { buttonStyle: ButtonStyleMode.NORMAL })
        .attributeModifier(new AppActionGlass(this.glassLevel, this.appColors?.background ?? '#FFFFFFFF', 22, this.reduceMotion))
        .width('100%')
        .height(44)
        .enabled(!this.saving)
        .onClick(() => this.save())
        .margin({ bottom: this.bottomInset })
    }
    .width('100%')
    .layoutWeight(1)
  }
}
