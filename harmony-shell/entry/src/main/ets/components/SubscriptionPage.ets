import { APP_SCROLL_BAR_GUTTER, AppScrollBar } from './AppScrollBar';
import { AppActionGlass, AppActionRow, AppCapsuleGlass, AppControlGlass, AppOptionGlass, AppQueryButtonGlass } from './AppNavigationGlass';
import { filterRssSources,
  updateSelectedRssSources } from '../core/source/RssSourceLibrary';
import { colorOn } from '../core/book/AppAppearance';
import { ThemeColors } from '../core/book/ReaderConfigStore';
import { common } from '@kit.AbilityKit';
import { RssService } from '../core/source/RssService';
import { RssArticle, RssCategory, RssSource, mergeRssArticles, mergeRssSources, parseRssSources } from '../core/source/RssSource';
import { RssStore } from '../core/source/RssStore';
import { RuleEvaluator } from '../core/source/RuleEvaluator';
import { sourceRequestAddress } from '../core/source/BookSourceNetwork';
import { parseWebBookUrl } from '../core/book/WebBook';
import { SubscriptionWebPage } from './SubscriptionWebPage';
import { mainPageExtendsBottom } from './MainPageEdgeLayout';

export interface SubscriptionStartupData {
  sources: RssSource[];
  favorites: RssArticle[];
}

export async function readSubscriptionStartup(store: RssStore): Promise<SubscriptionStartupData> {
  const result = await Promise.all([store.loadSources(), store.loadFavorites()]);
  return { sources: result[0], favorites: result[1] };
}

@Component
export struct SubscriptionPage {
  @Prop appColors: ThemeColors | null = null;
  @Prop navigationGlassLevel: number = 0;
  @Prop reduceMotion: boolean = false;
  sectionTransition: () => TransitionEffect = () => TransitionEffect.IDENTITY;
  @Link section: string;
  @Link sourceOffset: number;
  @Prop sourceTopPadding: number = 0;
  @Prop sourceBottomPadding: number = 16;
  @Prop sourceDrawingEdges: SafeAreaEdge[] = [];
  @Prop sourceColumns: number = 3;
  @State private sourceGridWidth: number = 0;
  @Prop rulesReady: boolean = false;
  takeStartupData: () => Promise<SubscriptionStartupData | null> | null = () => null;
  evaluator?: RuleEvaluator;
  openInBrowser: (address: string) => void = () => {};
  @State private sources: RssSource[] = [];
  @State private browseQuery: string = '';
  @State private manageQuery: string = '';
  private readonly browseQueryInput: TextInputController = new TextInputController();
  private readonly manageQueryInput: TextInputController = new TextInputController();
  @State private browseMatches: RssSource[] = [];
  @State private manageMatches: RssSource[] = [];
  @State private browseLimit: number = 20;
  @State private manageLimit: number = 20;
  @State private markedSources: string[] = [];
  @State private managementNotice: string = '';
  @State private favorites: RssArticle[] = [];
  @State private categories: RssCategory[] = [];
  @State private articles: RssArticle[] = [];
  @State private source: RssSource | null = null;
  @State private selected: RssArticle | null = null;
  @State private activeCategory: number = 0;
  @State private name: string = '';
  @State private address: string = '';
  @State private error: string = '';
  @State private busy: boolean = false;
  @State private ready: boolean = false;
  @State private nextUrl: string = '';
  @State private webAddress: string = '';
  private store?: RssStore;
  private service?: RssService;
  private visited: string[] = [];
  private page: number = 0;
  private active: boolean = false;
  onScrollActivity: (area: string, delta: number, state: ScrollState) => void = () => {};
  private readonly articleScroll: Scroller = new Scroller();
  private readonly sourceScroll: Scroller = new Scroller();
  private readonly manageScroll: Scroller = new Scroller();

  aboutToAppear(): void {
    this.active = true;
    const context = this.getUIContext().getHostContext() as common.UIAbilityContext;
    this.store = new RssStore(context);
    if (this.evaluator !== undefined) this.service = new RssService(this.evaluator);
    this.restore();
  }

  aboutToDisappear(): void {
    this.active = false;
  }

  private async restore(): Promise<void> {
    try {
      const store = this.store;
      if (store === undefined) return;
      const initial = await this.takeStartupData();
      const data = initial ?? await readSubscriptionStartup(store);
      if (!this.active) return;
      this.updateSources(data.sources);
      this.favorites = data.favorites;
      this.ready = true;
    } catch (_) {
      this.error = '无法读取本机订阅数据';
    }
  }

  private updateSources(sources: RssSource[]): void {
    this.sources = sources;
    this.browseMatches = filterRssSources(sources, this.browseQuery);
    this.manageMatches = filterRssSources(sources, this.manageQuery);
  }

  private async saveSources(sources: RssSource[]): Promise<void> {
    await this.store?.saveSources(sources);
    if (this.active) this.updateSources(sources);
  }

  private changeSourceQuery(value: string, managing: boolean): void {
    if (managing) {
      this.manageQuery = value;
      this.manageMatches = filterRssSources(this.sources, value);
      this.markedSources = [];
      this.managementNotice = '';
    } else {
      this.browseQuery = value;
      this.browseMatches = filterRssSources(this.sources, value);
    }
    this.resetSourceBatch(managing);
  }

  private submitSourceFilter(managing: boolean): void {
    const input = managing ? this.manageQueryInput : this.browseQueryInput;
    input.stopEditing();
    this.resetSourceBatch(managing);
  }

  private resetSourceBatch(managing: boolean): void {
    if (managing) {
      this.manageLimit = 20;
      this.manageScroll.scrollTo({ xOffset: 0, yOffset: 0 });
    } else {
      this.browseLimit = 20;
      this.sourceOffset = 0;
      this.sourceScroll.scrollTo({ xOffset: 0, yOffset: 0 });
    }
  }

  private openSourceManagement(): void {
    this.error = '';
    this.manageQuery = '';
    this.manageMatches = this.sources;
    this.manageLimit = 20;
    this.markedSources = [];
    this.managementNotice = '';
    this.section = 'manageSources';
  }

  private markSource(address: string, checked: boolean): void {
    if (this.markedSources.includes(address) === checked) return;
    this.managementNotice = '';
    this.markedSources = checked ? this.markedSources.concat(address) :
      this.markedSources.filter((entry: string): boolean => entry !== address);
  }

  private markAllMatchingSources(): void {
    this.managementNotice = '';
    this.markedSources = this.manageMatches.map((source: RssSource): string => source.sourceUrl);
  }

  private requestRemoveMarkedSources(): void {
    if (this.busy || this.markedSources.length === 0) return;
    const selected = this.markedSources.slice();
    this.getUIContext().showAlertDialog({ title: '移除所选订阅源', message: `移除已选的 ${selected.length} 个订阅源？`,
      primaryButton: { value: '取消', action: (): void => {} },
      secondaryButton: { value: '移除', action: (): void => { this.applySourceManagement('delete', selected); } } });
  }

  private async applySourceManagement(operation: string, addresses: string[]): Promise<void> {
    if (this.busy || !this.store || !addresses.length || this.section !== 'manageSources') return;
    this.busy = true;
    this.error = '';
    this.managementNotice = '';
    try {
      await this.saveSources(updateSelectedRssSources(this.sources, addresses, operation));
      if (!this.active || this.section !== 'manageSources') return;
      this.markedSources = [];
      const verb = operation === 'delete' ? '移除' : operation === 'enable' ? '启用' : '停用';
      this.managementNotice = `已${verb} ${addresses.length} 个订阅源`;
    } catch (error) {
      this.error = error instanceof Error ? error.message : '订阅源管理操作失败';
    } finally {
      this.busy = false;
    }
  }

  private async importSources(): Promise<void> {
    this.busy = true;
    this.error = '';
    try {
      const incoming = await this.store?.selectImport();
      if (this.active && incoming) await this.saveSources(mergeRssSources(this.sources, incoming));
    } catch (_) {
      this.error = '无法导入订阅源，请检查 Legado JSON 格式和文件大小';
    } finally {
      this.busy = false;
    }
  }

  private async addSource(): Promise<void> {
    this.busy = true;
    this.error = '';
    try {
      const incoming = parseRssSources(JSON.stringify({ sourceUrl: this.address, sourceName: this.name }));
      await this.saveSources(mergeRssSources(this.sources, incoming));
      if (!this.active || this.section !== 'add') return;
      this.name = '';
      this.address = '';
      this.section = 'sources';
    } catch (error) {
      this.error = error instanceof Error ? error.message : '添加订阅失败';
    } finally {
      this.busy = false;
    }
  }

  private async openSource(source: RssSource): Promise<void> {
    if (this.busy || !this.service) return;
    this.source = source;
    this.webAddress = '';
    this.categories = [];
    this.articles = [];
    this.nextUrl = '';
    this.error = '';
    this.section = 'articles';
    this.busy = true;
    try {
      if (source.singleUrl === true) {
        const address = await this.service.singlePageUrl(source);
        if (this.active && this.section === 'articles') this.webAddress = address;
        return;
      }
      const categories = await this.service.categories(source);
      if (!this.active || this.section !== 'articles') return;
      this.categories = categories;
      this.activeCategory = 0;
    } catch (error) {
      if (this.active && this.section === 'articles') {
        this.error = error instanceof Error ? error.message : '订阅加载失败';
      }
    } finally {
      this.busy = false;
    }
    if (this.active && this.section === 'articles' && this.categories.length > 0) await this.loadArticles(false);
  }

  private async loadArticles(more: boolean): Promise<void> {
    const category = this.categories[this.activeCategory];
    if (this.busy || !this.source || !category || !this.service) return;
    const template = category.url || this.source.sourceUrl;
    const target = more ? this.nextUrl : template;
    if (!target) return;
    this.busy = true;
    this.error = '';
    if (!more) {
      this.articles = [];
      this.nextUrl = '';
      this.visited = [];
      this.page = 0;
      this.articleScroll.scrollTo({ xOffset: 0, yOffset: 0 });
    }
    try {
      const page = this.page + 1;
      const result = await this.service.page(this.source, target, template, page, this.visited);
      if (!this.active || this.section !== 'articles') return;
      this.articles = mergeRssArticles(this.articles, result.articles);
      this.nextUrl = page < 20 ? result.nextUrl : '';
      this.page = page;
      if (result.requestKey) this.visited.push(result.requestKey);
    } catch (error) {
      this.error = error instanceof Error ? error.message : '订阅读取失败';
    } finally {
      this.busy = false;
    }
  }

  private async openArticle(article: RssArticle, favorite: boolean): Promise<void> {
    if (this.busy) return;
    this.selected = article;
    this.webAddress = '';
    this.section = favorite ? 'favoriteArticle' : 'article';
    this.error = '';
    if (article.text.trim()) return;
    if (favorite || !this.source?.ruleContent?.trim() || !this.service) {
      this.webAddress = this.articleWebAddress(article);
      return;
    }
    this.busy = true;
    try {
      const content = await this.service.article(this.source, article);
      if (this.active && this.section === 'article') {
        this.selected = { id: article.id, origin: article.origin, title: article.title, link: article.link,
          date: article.date, text: content, image: article.image };
        if (!content) this.webAddress = this.articleWebAddress(article);
      }
    } catch (error) {
      if (this.section === 'article') this.error = error instanceof Error ? error.message : '文章正文加载失败';
    } finally {
      this.busy = false;
    }
  }

  private articleWebAddress(article: RssArticle): string {
    return parseWebBookUrl(sourceRequestAddress(article.link));
  }

  private isFavorite(id: string): boolean {
    return this.favorites.some((article: RssArticle) => article.id === id);
  }

  private async toggleFavorite(article: RssArticle): Promise<void> {
    const next = this.isFavorite(article.id) ? this.favorites.filter((item: RssArticle) => item.id !== article.id) :
      [article].concat(this.favorites);
    this.busy = true;
    this.error = '';
    try {
      await this.store?.saveFavorites(next);
      if (this.active) this.favorites = next;
    } catch (error) {
      this.error = error instanceof Error ? error.message : '收藏保存失败';
    } finally {
      this.busy = false;
    }
  }

  private removeSource(source: RssSource): void {
    this.getUIContext().showAlertDialog({ title: '移除订阅', message: source.sourceName,
      primaryButton: { value: '取消', action: (): void => {} },
      secondaryButton: { value: '移除', action: (): void => { this.confirmRemove(source.sourceUrl); } } });
  }

  private async confirmRemove(address: string): Promise<void> {
    this.busy = true;
    this.error = '';
    try {
      await this.saveSources(this.sources.filter((source: RssSource) => source.sourceUrl !== address));
    } catch (_) {
      this.error = '移除订阅失败';
    } finally {
      this.busy = false;
    }
  }

  @Builder
  private articleRows(favorite: boolean) {
    ForEach(favorite ? this.favorites : this.articles, (article: RssArticle, index: number) => {
      Column() {
        if (index > 0) this.listSeparator()
        Button({ type: ButtonType.Normal, buttonStyle: ButtonStyleMode.TEXTUAL }) {
          Row({ space: 12 }) {
            Column({ space: 5 }) {
              Text(article.title).fontSize(17).fontWeight(FontWeight.Medium)
                .fontColor(this.appColors?.text ?? $r('app.color.status_text'))
                .maxLines(2).textOverflow({ overflow: TextOverflow.Ellipsis }).width('100%')
              if (article.date) Text(article.date).fontSize(12)
                .fontColor(this.appColors?.secondary ?? $r('app.color.secondary_text')).width('100%')
              if (article.text) Text(article.text).fontSize(13).maxLines(2).textOverflow({ overflow: TextOverflow.Ellipsis })
                .fontColor(this.appColors?.secondary ?? $r('app.color.secondary_text')).width('100%')
            }.layoutWeight(1)
            SymbolGlyph($r('sys.symbol.chevron_right')).fontSize(15)
              .fontColor([this.appColors?.secondary ?? $r('app.color.secondary_text')]).accessibilityLevel('no')
          }.width('100%')
        }.width('100%').constraintSize({ minHeight: 52 }).padding({ left: 10, right: 12, top: 11, bottom: 11 })
          .attributeModifier(this.contentRowStyle()).onClick(() => this.openArticle(article, favorite))
      }.width('100%')
    }, (article: RssArticle) => article.id)
  }

  @Builder
  private listSeparator() {
    Divider().strokeWidth(1).color(`#20${(this.appColors?.text ?? '#FF303030').slice(-6)}`)
      .margin({ left: 10, right: 10 })
  }

  @Builder
  private buildSourceSearch(managing: boolean) {
    TextInput({ placeholder: '搜索订阅源', text: managing ? this.manageQuery : this.browseQuery,
      controller: managing ? this.manageQueryInput : this.browseQueryInput })
      .layoutWeight(1).height(46).fontSize(16).maxLength(256)
      .fontColor(this.appColors?.text ?? $r('app.color.status_text'))
      .placeholderColor(this.appColors?.secondary ?? $r('app.color.secondary_text'))
      .attributeModifier(new AppControlGlass<TextInputAttribute>(this.navigationGlassLevel,
        this.appColors?.panel ?? '#FFFFFFFF', 24, false, true, this.reduceMotion, false))
      .cancelButton({ style: CancelButtonStyle.INPUT }).enterKeyType(EnterKeyType.Search)
      .accessibilityText('按名称、分组或地址搜索订阅源')
      .onChange((value: string) => this.changeSourceQuery(value, managing))
      .onSubmit(() => this.submitSourceFilter(managing))
    Button('筛选')
      .attributeModifier(new AppQueryButtonGlass(this.navigationGlassLevel, this.sourceActionFill(), this.reduceMotion,
        colorOn(this.appColors?.background ?? '#FFF1F3F5') === '#FF000000'))
      .enabled(this.ready && !this.busy)
      .onClick(() => this.submitSourceFilter(managing))
  }

  @Builder
  private buildSourceLabel(source: RssSource) {
    Text(source.sourceName).fontSize(17).fontWeight(FontWeight.Medium)
      .fontColor(this.appColors?.text ?? $r('app.color.status_text'))
      .maxLines(2).textOverflow({ overflow: TextOverflow.Ellipsis })
    Text(source.enabled === false ? `已停用 · ${source.sourceGroup || source.sourceUrl}` : source.sourceGroup || source.sourceUrl)
      .fontSize(12).maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
      .fontColor(this.appColors?.secondary ?? $r('app.color.secondary_text'))
  }

  private visibleSourceColumns(): number {
    if (this.sourceGridWidth <= 0) return this.sourceColumns;
    return Math.max(1, Math.min(this.sourceColumns, Math.floor((this.sourceGridWidth + 8) / 72)));
  }

  @Builder
  private buildSourceTile(source: RssSource) {
    Button({ type: ButtonType.Normal, buttonStyle: ButtonStyleMode.TEXTUAL }) {
      Column({ space: 6 }) {
        Text(/^./u.exec(source.sourceName)?.[0] ?? '订')
          .width(46).height(46).borderRadius(15).backgroundColor(`#22${this.sourceActionFill().slice(-6)}`)
          .fontSize('22fp').fontWeight(FontWeight.Medium).textAlign(TextAlign.Center)
          .fontColor(this.sourceActionFill()).accessibilityLevel('no')
        Text(source.sourceName).fontSize('13fp').textAlign(TextAlign.Center)
          .fontColor(this.appColors?.text ?? $r('app.color.status_text'))
          .width('100%').maxLines(2).textOverflow({ overflow: TextOverflow.Ellipsis })
      }.width('100%').constraintSize({ minHeight: 100 }).padding({ left: 3, right: 3, top: 8, bottom: 8 })
    }.width('100%').padding(0).attributeModifier(this.contentRowStyle())
      .accessibilityText(source.enabled === false ? `${source.sourceName}，已停用` : source.sourceName)
      .enabled(!this.busy && source.enabled !== false &&
        (this.rulesReady || !(source.ruleArticles || source.sortUrl || source.header || source.loginCheckJs)))
      .onClick(() => this.openSource(source))
      .gesture(LongPressGesture({ repeat: false }).onAction(() => this.removeSource(source)))
  }

  @Builder
  private buildSourceGrid() {
    if (!this.sources.length) Text('输入订阅地址，或导入安卓版阅读的订阅源 JSON。')
      .fontSize(14).fontColor(this.appColors?.secondary ?? $r('app.color.secondary_text'))
    else if (!this.browseMatches.length) Text('没有符合条件的订阅源。')
      .fontSize(14).fontColor(this.appColors?.secondary ?? $r('app.color.secondary_text'))
    GridRow({ columns: this.visibleSourceColumns(), gutter: 8 }) {
      ForEach(this.browseMatches.slice(0, this.browseLimit),
        (source: RssSource) => {
          GridCol() { this.buildSourceTile(source) }
        }, (source: RssSource): string => `${source.sourceUrl}|${source.sourceName}|${source.enabled !== false}`)
    }.width('100%').onAreaChange((_old: Area, area: Area) => {
      const width = Number(area.width);
      if (width > 0 && width !== this.sourceGridWidth) this.sourceGridWidth = width;
    })
  }

  @Builder
  private buildSources() {
    Scroll(this.sourceScroll) {
      Column({ space: 10 }) {
        Row() {
          Text('订阅').layoutWeight(1).fontSize('26fp').fontWeight(FontWeight.Bold)
            .fontColor(this.appColors?.title ?? this.appColors?.text ?? $r('app.color.status_text'))
        }.width('100%').constraintSize({ minHeight: 44 })
        Row({ space: 8 }) {
          // Bind readiness directly so restore() can enable these buttons after the first render.
          Button('添加订阅', { buttonStyle: ButtonStyleMode.NORMAL })
            .layoutWeight(1).constraintSize({ minHeight: 44 }).fontSize(14)
            .attributeModifier(this.sourceActionStyle(this.sourceToolbarFill())).fontColor(colorOn(this.sourceToolbarFill()))
            .enabled(this.ready && !this.busy).onClick(() => { this.error = ''; this.section = 'add'; })
          Button('导入 JSON', { buttonStyle: ButtonStyleMode.NORMAL })
            .layoutWeight(1).constraintSize({ minHeight: 44 }).fontSize(14)
            .attributeModifier(this.sourceActionStyle(this.sourceToolbarFill())).fontColor(colorOn(this.sourceToolbarFill()))
            .enabled(this.ready && !this.busy).onClick(() => this.importSources())
          Button('收藏', { buttonStyle: ButtonStyleMode.NORMAL })
            .layoutWeight(1).constraintSize({ minHeight: 44 }).fontSize(14)
            .attributeModifier(this.sourceActionStyle(this.sourceToolbarFill())).fontColor(colorOn(this.sourceToolbarFill()))
            .enabled(this.ready).onClick(() => { this.error = ''; this.section = 'favorites'; })
        }.width('100%')
        if (this.ready) {
          Row({ space: 8 }) {
            this.buildSourceSearch(false)
            Button('管理', { buttonStyle: ButtonStyleMode.NORMAL }).constraintSize({ minHeight: 44, minWidth: 64 })
              .fontSize(14).attributeModifier(this.managementActionStyle())
              .enabled(!this.busy).accessibilityText('订阅源管理').onClick(() => this.openSourceManagement())
          }.width('100%')
        }
        this.buildStatus()
        if (this.ready) {
          this.buildSourceGrid()
        }
      }.width('100%').padding({ top: this.sourceTopPadding, bottom: this.sourceBottomPadding })
    }
      .attributeModifier(new AppScrollBar<ScrollAttribute>(colorOn(this.appColors?.panel ?? '#FFFFFFFF') === '#FFFFFFFF')).padding({ right: APP_SCROLL_BAR_GUTTER })
      .onWillScroll((_x: number, y: number, _state: ScrollState, source: ScrollSource) => {
        if (source === ScrollSource.DRAG && y > 0 && this.sourceScroll.isAtEnd() && this.browseLimit < this.browseMatches.length) this.browseLimit += 20;
      })
      .width('100%').layoutWeight(1).align(Alignment.Top)
      .clipContent(mainPageExtendsBottom() ? ContentClipMode.BOUNDARY : ContentClipMode.SAFE_AREA)
      .expandSafeArea(this.sourceDrawingEdges.length > 0 ? [SafeAreaType.SYSTEM] : [], this.sourceDrawingEdges)
      .initialOffset({ xOffset: 0, yOffset: this.sourceOffset })
      .onDidScroll((_x: number, y: number, state: ScrollState) => {
        this.onScrollActivity('subscription-sources', y, state);
        this.sourceOffset = Math.max(0, this.sourceScroll.currentOffset().yOffset);
      })
  }

  @Builder
  private buildSourceManagement() {
    Row({ space: 8 }) { this.buildSourceSearch(true) }.width('100%')
    Text(`匹配 ${this.manageMatches.length} 个 · 已选 ${this.markedSources.length} 个`)
      .fontSize(13).fontColor(this.appColors?.secondary ?? $r('app.color.secondary_text'))
    Row({ space: 8 }) {
      Button('全选匹配项', { buttonStyle: ButtonStyleMode.NORMAL }).layoutWeight(1).constraintSize({ minHeight: 42 })
        .fontSize(13).attributeModifier(this.managementActionStyle())
        .enabled(!this.busy && this.manageMatches.length > this.markedSources.length)
        .onClick(() => this.markAllMatchingSources())
      Button('取消选择', { buttonStyle: ButtonStyleMode.NORMAL }).layoutWeight(1).constraintSize({ minHeight: 42 })
        .fontSize(13).attributeModifier(this.managementActionStyle())
        .enabled(!this.busy && this.markedSources.length > 0).onClick(() => { this.markedSources = []; })
    }.width('100%')
    Row({ space: 8 }) {
      Button('启用所选', { buttonStyle: ButtonStyleMode.NORMAL }).layoutWeight(1).constraintSize({ minHeight: 42 })
        .fontSize(13).attributeModifier(this.managementActionStyle())
        .enabled(!this.busy && this.markedSources.length > 0)
        .onClick(() => this.applySourceManagement('enable', this.markedSources))
      Button('停用所选', { buttonStyle: ButtonStyleMode.NORMAL }).layoutWeight(1).constraintSize({ minHeight: 42 })
        .fontSize(13).attributeModifier(this.managementActionStyle())
        .enabled(!this.busy && this.markedSources.length > 0)
        .onClick(() => this.applySourceManagement('disable', this.markedSources))
      Button('移除所选', { buttonStyle: ButtonStyleMode.NORMAL }).layoutWeight(1).constraintSize({ minHeight: 42 })
        .fontSize(13).attributeModifier(this.managementActionStyle())
        .enabled(!this.busy && this.markedSources.length > 0).onClick(() => this.requestRemoveMarkedSources())
    }.width('100%')
    if (this.managementNotice) Text(this.managementNotice).fontSize(13)
      .fontColor(this.appColors?.secondary ?? $r('app.color.secondary_text'))
    this.buildStatus()
    Scroll(this.manageScroll) {
      Column() {
        if (!this.manageMatches.length) Text('没有符合条件的订阅源。').fontSize(14)
          .fontColor(this.appColors?.secondary ?? $r('app.color.secondary_text'))
        Repeat(this.manageMatches.slice(0, this.manageLimit)).each((item: RepeatItem<RssSource>) => {
          Column() {
            Row({ space: 8 }) {
              Checkbox({ name: item.item.sourceUrl }).select(this.markedSources.includes(item.item.sourceUrl))
                .selectedColor(this.sourceActionFill()).accessibilityText(`选择 ${item.item.sourceName}`).enabled(!this.busy)
                .onChange((checked: boolean) => this.markSource(item.item.sourceUrl, checked))
              Button({ type: ButtonType.Normal, buttonStyle: ButtonStyleMode.TEXTUAL }) {
                Column({ space: 4 }) { this.buildSourceLabel(item.item) }
                  .alignItems(HorizontalAlign.Start).width('100%')
              }.layoutWeight(1).constraintSize({ minHeight: 48 }).padding({ left: 4, right: 6, top: 6, bottom: 6 })
                .attributeModifier(this.contentRowStyle()).enabled(!this.busy)
                .onClick(() => this.markSource(item.item.sourceUrl, !this.markedSources.includes(item.item.sourceUrl)))
            }.width('100%').padding({ left: 8, right: 8, top: 2, bottom: 2 })
            this.listSeparator()
          }.width('100%')
        }).key((source: RssSource): string => source.sourceUrl)
      }.width('100%').padding({ bottom: 16 })
    }.width('100%').layoutWeight(1).align(Alignment.Top)
      .attributeModifier(new AppScrollBar<ScrollAttribute>(colorOn(this.appColors?.panel ?? '#FFFFFFFF') === '#FFFFFFFF')).padding({ right: APP_SCROLL_BAR_GUTTER })
      .onDidScroll((_x: number, y: number, state: ScrollState) => this.onScrollActivity('subscription-management', y, state))
      .onWillScroll((_x: number, y: number, _state: ScrollState, source: ScrollSource) => {
        if (source === ScrollSource.DRAG && y > 0 && this.manageScroll.isAtEnd() && this.manageLimit < this.manageMatches.length) this.manageLimit += 20;
      })
  }

  private contentRowStyle(): AppActionRow {
    return new AppActionRow(this.navigationGlassLevel, this.appColors?.background ?? '#FFFFFFFF', 12, this.reduceMotion);
  }

  private managementActionStyle(): AppActionGlass {
    return new AppActionGlass(this.navigationGlassLevel, this.appColors?.background ?? '#FFFFFFFF', 12, this.reduceMotion);
  }

  private sourceActionFill(): string {
    return this.appColors?.accent ?? '#FF0A59F7';
  }

  private sourceActionStyle(fill: string = this.sourceActionFill()): AppCapsuleGlass {
    const light = colorOn(this.appColors?.background ?? '#FFF1F3F5') === '#FF000000';
    return new AppCapsuleGlass(this.navigationGlassLevel, fill, 24, false, true, this.reduceMotion,
      true, true, light);
  }

  private sourceToolbarFill(): string {
    return this.appColors?.panel ?? '#FFFFFFFF';
  }

  build() {
    Stack({ alignContent: Alignment.TopStart }) {
      ForEach([this.section], (section: string) => {
        Column() { this.buildSection(section) }.width('100%').height('100%')
          .transition(this.reduceMotion ? TransitionEffect.IDENTITY : this.sectionTransition())
      }, (section: string): string => section)
    }.width('100%').layoutWeight(1)
  }

  @Builder
  private buildSection(section: string) {
    Column({ space: 10 }) {
      if (section === 'sources') {
        this.buildSources()
      } else if (section === 'manageSources') {
        this.buildSourceManagement()
      } else if (section === 'add') {
        TextInput({ placeholder: '订阅名称', text: this.name }).onChange((value: string) => { this.name = value; })
        TextInput({ placeholder: 'https://example.com/feed.xml', text: this.address }).type(InputType.URL)
          .onChange((value: string) => { this.address = value; })
        Button('保存订阅', { buttonStyle: ButtonStyleMode.NORMAL }).attributeModifier(this.sourceActionStyle())
           .fontColor(colorOn(this.sourceActionFill())).constraintSize({ minHeight: 44 }).enabled(!this.busy && !!this.name.trim() && !!this.address.trim()).onClick(() => this.addSource())
      } else if (section === 'articles') {
        Row({ space: 8 }) {
          Text(this.source?.sourceName || '文章').fontSize(18).layoutWeight(1).maxLines(1)
            .fontColor(this.appColors?.text ?? $r('app.color.status_text'))
          if (this.source?.singleUrl === true) {
            Button('重新打开').attributeModifier(this.managementActionStyle()).constraintSize({ minHeight: 44 }).enabled(!this.busy).onClick(() => {
              if (this.source !== null) this.openSource(this.source);
            })
          } else {
            Button('刷新').attributeModifier(this.managementActionStyle()).constraintSize({ minHeight: 44 }).enabled(!this.busy && this.categories.length > 0).onClick(() => this.loadArticles(false))
          }
        }.width('100%')
        if (this.categories.length > 1) {
          Select(this.categories.map((category: RssCategory): SelectOption => ({ value: category.name })))
            .selected(this.activeCategory).value(this.categories[this.activeCategory]?.name || '')
             .attributeModifier(new AppOptionGlass(this.navigationGlassLevel, this.appColors?.background ?? '#FFFFFFFF',
               this.sourceActionFill(), this.reduceMotion))
            .enabled(!this.busy).onSelect((index: number) => { this.activeCategory = index; this.loadArticles(false); })
        }
        if (this.source?.singleUrl === true) {
          if (this.webAddress) {
            Button('在浏览器打开').attributeModifier(this.managementActionStyle()).constraintSize({ minHeight: 44 })
              .onClick(() => this.openInBrowser(this.webAddress))
            SubscriptionWebPage({ address: this.webAddress })
          }
        } else {
          Scroll(this.articleScroll) {
            Column() {
              this.articleRows(false)
              if (!this.busy && !this.error && !this.articles.length) Text('暂无文章。').fontSize(14)
                .fontColor(this.appColors?.secondary ?? $r('app.color.secondary_text'))
              if (this.nextUrl) Button('加载下一页').attributeModifier(this.managementActionStyle()).constraintSize({ minHeight: 44 }).enabled(!this.busy).onClick(() => this.loadArticles(true))
            }.width('100%')
          }.width('100%').layoutWeight(1).align(Alignment.Top)
            .attributeModifier(new AppScrollBar<ScrollAttribute>(colorOn(this.appColors?.panel ?? '#FFFFFFFF') === '#FFFFFFFF')).padding({ right: APP_SCROLL_BAR_GUTTER })
      .onDidScroll((_x: number, y: number, state: ScrollState) => this.onScrollActivity('subscription-articles', y, state))
      .onWillScroll((_x: number, y: number, _state: ScrollState, source: ScrollSource) => {
        if (source === ScrollSource.DRAG && y > 0 && this.articleScroll.isAtEnd() && this.nextUrl && !this.busy) void this.loadArticles(true);
      })
        }
      } else if (section === 'favorites') {
        Scroll() {
          Column() {
            if (!this.favorites.length) Text('暂无收藏。').fontSize(14).fontColor(this.appColors?.secondary ?? $r('app.color.secondary_text'))
            this.articleRows(true)
          }.width('100%')
        }.width('100%').layoutWeight(1).align(Alignment.Top)
          .attributeModifier(new AppScrollBar<ScrollAttribute>(colorOn(this.appColors?.panel ?? '#FFFFFFFF') === '#FFFFFFFF')).padding({ right: APP_SCROLL_BAR_GUTTER })
      } else if (this.selected !== null) {
        Button(this.isFavorite(this.selected.id) ? '取消收藏' : '收藏文章').attributeModifier(this.managementActionStyle()).constraintSize({ minHeight: 44 }).enabled(!this.busy)
          .onClick(() => { if (this.selected !== null) this.toggleFavorite(this.selected); })
        if (this.webAddress) {
          Button('在浏览器打开').attributeModifier(this.managementActionStyle()).constraintSize({ minHeight: 44 })
            .onClick(() => this.openInBrowser(this.webAddress))
          SubscriptionWebPage({ address: this.webAddress })
        } else {
          Scroll() {
            Column({ space: 12 }) {
              Text(this.selected.title).fontSize(23).fontWeight(FontWeight.Bold).fontColor(this.appColors?.text ?? $r('app.color.status_text'))
              if (this.selected.date) Text(this.selected.date).fontSize(12).fontColor(this.appColors?.secondary ?? $r('app.color.secondary_text'))
              Text(this.selected.text || (this.busy ? '正在加载正文…' : '本订阅未提供正文。'))
                .fontSize(16).lineHeight(25).fontColor(this.appColors?.text ?? $r('app.color.status_text'))
              if (this.articleWebAddress(this.selected)) {
                Button('打开原网页').attributeModifier(this.managementActionStyle()).constraintSize({ minHeight: 44 }).enabled(!this.busy).onClick(() => {
                  if (this.selected !== null) this.openInBrowser(this.articleWebAddress(this.selected));
                })
              }
            }.width('100%').alignItems(HorizontalAlign.Start)
          }.width('100%').layoutWeight(1).align(Alignment.Top)
            .attributeModifier(new AppScrollBar<ScrollAttribute>(colorOn(this.appColors?.panel ?? '#FFFFFFFF') === '#FFFFFFFF')).padding({ right: APP_SCROLL_BAR_GUTTER })
        }
      }
      if (this.section !== 'sources' && this.section !== 'manageSources') this.buildStatus()
    }.width('100%').layoutWeight(1).alignItems(HorizontalAlign.Start)
  }

  @Builder
  private buildStatus() {
    if (this.busy) LoadingProgress().width(26).height(26)
    if (this.error) Text(this.error).fontSize(13).fontColor(this.appColors?.secondary ?? $r('app.color.secondary_text'))
  }
}
