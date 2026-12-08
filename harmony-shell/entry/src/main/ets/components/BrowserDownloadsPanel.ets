import { common } from '@kit.AbilityKit';
import { AppActionGlass } from './AppNavigationGlass';
import { ThemeColors } from '../core/book/ReaderConfigStore';
import { BrowserDownloadRecord, browserDownloads } from '../core/browser/BrowserDownloads';

@Component
export struct BrowserDownloadsPanel {
  @Prop colors: ThemeColors = { background: '#FFF1F3F5', panel: '#FFFFFFFF', text: '#FF222222',
    secondary: '#FF5F6368', accent: '#FF0A59F7' };
  @Prop navigationGlassLevel: number = 0;
  @Prop reduceMotion: boolean = false;
  @State private records: BrowserDownloadRecord[] = [];
  @State private message: string = '';
  @State private savingId: string = '';
  @State private removalId: string = '';
  private unsubscribe?: () => void;
  private visible: boolean = false;

  aboutToAppear(): void {
    this.visible = true;
    try {
      browserDownloads().load(this.getUIContext().getHostContext() as common.UIAbilityContext);
      this.unsubscribe = browserDownloads().subscribe((records: BrowserDownloadRecord[], message: string): void => {
        this.records = records;
        this.message = message;
      });
    } catch (_) {
      this.message = '无法打开应用下载目录';
    }
  }

  aboutToDisappear(): void {
    this.visible = false;
    this.unsubscribe?.();
    this.unsubscribe = undefined;
  }

  private async save(record: BrowserDownloadRecord): Promise<void> {
    if (this.savingId) return;
    this.savingId = record.id;
    try {
      await browserDownloads().exportFile(record.id);
    } catch (_) {
      if (this.visible) this.message = '无法保存文件，请选择其他位置后重试';
    } finally {
      if (this.visible) this.savingId = '';
    }
  }

  private sizeText(bytes: number): string {
    if (bytes < 1024) return `${bytes} B`;
    if (bytes < 1024 * 1024) return `${(bytes / 1024).toFixed(1)} KB`;
    return `${(bytes / (1024 * 1024)).toFixed(1)} MB`;
  }

  private detail(record: BrowserDownloadRecord): string {
    if (record.status === 'complete') return `已完成 · ${this.sizeText(record.received)}`;
    if (record.status === 'failed') return '下载失败';
    if (record.status === 'cancelled') return '已取消';
    if (record.total > 0) return `下载中 · ${this.sizeText(record.received)} / ${this.sizeText(record.total)}`;
    return `下载中 · ${this.sizeText(record.received)}`;
  }

  private buttonStyle(): AppActionGlass {
    return new AppActionGlass(this.navigationGlassLevel, this.colors.background, 12, this.reduceMotion);
  }

  build() {
    Column({ space: 10 }) {
      if (this.message) {
        Text(this.message).fontSize(13).fontColor(this.colors.secondary).width('100%').maxLines(2)
      }
      if (this.records.length === 0) {
        Text('暂无下载').fontSize(16).fontColor(this.colors.secondary)
          .width('100%').textAlign(TextAlign.Center).margin({ top: 28 })
      } else {
        Scroll() {
          Column() {
            ForEach(this.records, (record: BrowserDownloadRecord, index: number) => {
              if (index > 0) {
                Divider().strokeWidth(1).color(`#20${this.colors.text.slice(-6)}`).margin({ left: 42, right: 12 })
              }
              Column({ space: 6 }) {
                Row({ space: 12 }) {
                  SymbolGlyph($r('sys.symbol.arrow_down_circle')).fontSize(20).fontColor([this.colors.accent])
                    .accessibilityLevel('no')
                  Column({ space: 3 }) {
                    Text(record.name).fontSize(16).fontWeight(FontWeight.Medium).fontColor(this.colors.text)
                      .maxLines(2).textOverflow({ overflow: TextOverflow.Ellipsis }).width('100%')
                    Text(this.detail(record)).fontSize(13).fontColor(this.colors.secondary).width('100%')
                  }.layoutWeight(1)
                }.width('100%')
                if (record.status === 'active' && record.total > 0) {
                  Progress({ value: Math.min(record.received, record.total), total: record.total, type: ProgressType.Linear })
                    .color(this.colors.accent).width('100%').accessibilityText('下载进度')
                }
                Row({ space: 8 }) {
                  if (record.status === 'active') {
                    Button('取消下载', { buttonStyle: ButtonStyleMode.TEXTUAL }).attributeModifier(this.buttonStyle()).fontColor(this.colors.text).height(44)
                      .onClick((): void => browserDownloads().cancel(record.id))
                  } else {
                    if (record.status === 'complete') {
                      Button(this.savingId === record.id ? '正在保存' : '保存到文件', { buttonStyle: ButtonStyleMode.TEXTUAL })
                        .attributeModifier(this.buttonStyle()).fontColor(this.colors.accent).height(44).enabled(!this.savingId)
                        .onClick((): void => { this.save(record); })
                    }
                    Button(this.removalId === record.id ? '确认删除' : '删除', { buttonStyle: ButtonStyleMode.TEXTUAL })
                      .attributeModifier(this.buttonStyle()).fontColor(this.colors.text).height(44)
                      .enabled(this.savingId !== record.id)
                      .onClick((): void => {
                        if (this.removalId !== record.id) {
                          this.removalId = record.id;
                          this.message = '再次点击「确认删除」可移除下载及应用内文件';
                        } else if (browserDownloads().remove(record.id)) {
                          this.removalId = '';
                        }
                      })
                  }
                }.width('100%').justifyContent(FlexAlign.End)
              }.padding({ left: 10, right: 8, top: 10, bottom: 2 }).width('100%')
                .alignItems(HorizontalAlign.Start)
            }, (record: BrowserDownloadRecord): string => `${record.id}:${record.status}:${record.received}:${record.total}`)
          }.width('100%')
        }.width('100%').layoutWeight(1).align(Alignment.Top).edgeEffect(this.reduceMotion ? EdgeEffect.None : EdgeEffect.Spring).scrollBar(BarState.Off)
      }
    }.width('100%').layoutWeight(1).alignItems(HorizontalAlign.Start)
  }
}
