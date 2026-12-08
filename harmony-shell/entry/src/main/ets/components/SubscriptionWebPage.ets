import { webview } from '@kit.ArkWeb';
import { parseWebBookUrl } from '../core/book/WebBook';
import { legacyReviewAddress } from '../core/source/LegacyReviewMarkers';

@Component
export struct SubscriptionWebPage {
  @Prop address: string = '';
  @Prop sameOriginOnly: boolean = false;
  @Prop errorLabel: string = '订阅网页';
  @State private error: string = '';
  private readonly controller: webview.WebviewController = new webview.WebviewController();

  aboutToDisappear(): void {
    try { this.controller.stop(); } catch (_) { /* The Web component may already be detached. */ }
  }

  build() {
    Column({ space: 8 }) {
      if (this.error) Text(this.error).fontSize(14)
      Web({ src: this.address, controller: this.controller, incognitoMode: true })
        .verticalScrollBarAccess(false)
        .fileAccess(false).mixedMode(MixedMode.None).javaScriptAccess(true).domStorageAccess(false)
        .multiWindowAccess(false).allowWindowOpenMethod(false).geolocationAccess(false)
        .onPermissionRequest((event) => { event.request.deny(); })
        .onShowFileSelector((event) => {
          event.result.handleFileList([]);
          return true;
        })
        .onLoadIntercept((event) => {
          const address = event.data.getRequestUrl();
          if (!event.data.isMainFrame()) return false;
          return this.sameOriginOnly ? !legacyReviewAddress(address, this.address) : !parseWebBookUrl(address);
        })
        .onPageBegin(() => { this.error = ''; })
        .onErrorReceive((event) => {
          if (event.request.isMainFrame()) this.error = `无法打开${this.errorLabel}`;
        })
        .onHttpErrorReceive((event) => {
          if (event.request.isMainFrame()) this.error = `${this.errorLabel}返回 HTTP ${event.response.getResponseCode()}`;
        })
        .width('100%').layoutWeight(1)
    }.width('100%').layoutWeight(1)
  }
}
