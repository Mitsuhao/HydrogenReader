import { AppSymbol } from './AppSymbol';

const SHELF_REFRESH_DISTANCE: number = 64;

@Component
export struct ShelfPullRefresh {
  @Prop enabled: boolean = true;
  @Prop tint: ResourceColor = $r('app.color.status_text');
  @State private refreshing: boolean = false;
  @State private offset: number = 0;
  @BuilderParam content: () => void = this.emptyContent;
  onRefresh: () => Promise<void> = async (): Promise<void> => {};

  @Builder
  private emptyContent() {
    Column() {}
  }

  @Builder
  private indicator() {
    Row() {
      if (this.refreshing) {
        LoadingProgress().width(22).height(22).color(this.tint)
          .accessibilityText('正在刷新书架')
      } else {
        Stack() {
          AppSymbol({ icon: $r('sys.symbol.arrow_clockwise'), glyphSize: 24, color: this.tint })
        }.width(26).height(26)
          .rotate({ angle: Math.min(1, this.offset / SHELF_REFRESH_DISTANCE) * 360 })
          .accessibilityText(this.offset >= SHELF_REFRESH_DISTANCE ? '松手刷新书架' : '下拉刷新书架')
      }
    }.width(32).height(32).justifyContent(FlexAlign.Center)
      .opacity(this.refreshing || this.offset > 0 ? 1 : 0)
      .hitTestBehavior(HitTestMode.None)
  }

  private async performRefresh(): Promise<void> {
    if (this.refreshing || !this.enabled) return;
    this.refreshing = true;
    try {
      await this.onRefresh();
    } catch (_) {
      // The caller owns error presentation and keeps its current shelf untouched on failure.
    } finally {
      this.refreshing = false;
    }
  }

  build() {
    Refresh({ refreshing: this.refreshing, builder: this.indicator() }) {
      this.content()
    }.width('100%').height('100%')
      .refreshOffset(SHELF_REFRESH_DISTANCE)
      .pullToRefresh(this.enabled)
      .onOffsetChange((offset: number) => { this.offset = Math.max(0, offset); })
      .onRefreshing(() => { this.performRefresh(); })
  }
}
