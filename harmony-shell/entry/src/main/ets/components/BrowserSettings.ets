import { APP_CARD_RADIUS, colorOn, APP_MOTION_DAMPING_KEY, DEFAULT_APP_MOTION_DAMPING } from '../core/book/AppAppearance';
import { webview } from '@kit.ArkWeb';
import { BrowserAdRule, BrowserAdRules } from '../core/browser/BrowserAdRules';
import { common } from '@kit.AbilityKit';
import { selectBrowserBookmarksHtml } from '../core/browser/BrowserBookmarkImport';
import { BROWSER_BOOKMARK_LIMIT, BrowserBookmarkMerge, BrowserEntry } from '../core/browser/BrowserStore';
import { appRevealTransition } from './AppPageMotion';
import { AppActionGlass, AppActionRow } from './AppNavigationGlass';
import { ThemeColors } from '../core/book/ReaderConfigStore';
import { parseWebBookUrl } from '../core/book/WebBook';
import { BrowserPreferences, defaultBrowserPreferences } from '../core/browser/BrowserPreferences';

@Component
export struct BrowserSettings {
  @Prop colors: ThemeColors = { background: '#FFF1F3F5', panel: '#FFFFFFFF', text: '#FF222222',
    secondary: '#FF5F6368', accent: '#FF0A59F7' };
  @Prop glassLevel: number = 0;
  @Prop reduceMotion: boolean = false;
  @StorageProp(APP_MOTION_DAMPING_KEY) private motionDamping: number = DEFAULT_APP_MOTION_DAMPING;
  @Prop config: BrowserPreferences = defaultBrowserPreferences();
  @Prop @Watch('addressChanged') currentAddress: string = '';
  clearCache: () => boolean = () => false;
  update: (value: BrowserPreferences) => void = () => {};
  importBookmarks: (entries: BrowserEntry[]) => Promise<BrowserBookmarkMerge> = async () => {
    throw new Error('浏览器书签服务尚未就绪');
  };
  openSection: (section: string) => void = () => {};
  @State private ruleBusy: boolean = false;
  @State private ruleMessage: string = '';
  @State private adRules: BrowserAdRule[] = [];
  private ruleOperation: number = 0;
  @State private bookmarkBusy: boolean = false;
  @State private bookmarkMessage: string = '';
  private bookmarkOperation: number = 0;
  @State private cookieNames: string[] = [];
  @State private message: string = '';
  @State private busy: boolean = false;
  @State private confirmClear: boolean = false;
  private operation: number = 0;

  aboutToAppear(): void {
    try {
      this.adRules = BrowserAdRules.list(this.getUIContext().getHostContext() as common.UIAbilityContext);
    } catch (_) {
      this.ruleMessage = '无法读取屏蔽规则列表';
    }
  }

  aboutToDisappear(): void {
    this.operation++;
    this.bookmarkOperation++;
    this.ruleOperation++;
  }

  private addressChanged(): void {
    this.operation++;
    this.cookieNames = [];
    this.message = '';
    this.confirmClear = false;
    this.busy = false;
  }

  private buttonStyle(): AppActionGlass {
    return new AppActionGlass(this.glassLevel, this.colors.background, 22, this.reduceMotion);
  }

  private async chooseBookmarks(): Promise<void> {
    if (this.bookmarkBusy) return;
    const operation = ++this.bookmarkOperation;
    this.bookmarkBusy = true;
    this.bookmarkMessage = '';
    try {
      const context = this.getUIContext().getHostContext() as common.UIAbilityContext;
      const entries = await selectBrowserBookmarksHtml(context);
      if (entries === null || operation !== this.bookmarkOperation) return;
      if (entries.length === 0) {
        this.bookmarkMessage = '文件中没有可导入的网页书签';
        return;
      }
      const result = await this.importBookmarks(entries);
      if (operation !== this.bookmarkOperation) return;
      const messages = [`已导入 ${result.added} 个书签`];
      if (result.duplicates > 0) messages.push(`跳过 ${result.duplicates} 个重复网址`);
      if (result.overflow > 0) messages.push(`已达 ${BROWSER_BOOKMARK_LIMIT} 个上限，跳过 ${result.overflow} 个`);
      this.getUIContext().getPromptAction().showToast({ message: messages.join('，'), duration: 2500 });
    } catch (error) {
      if (operation !== this.bookmarkOperation) return;
      const reason = error instanceof Error ? error.message : '';
      this.bookmarkMessage = reason.includes('书签') ? reason : '无法导入书签，请检查 HTML 文件';
    } finally {
      if (operation === this.bookmarkOperation) this.bookmarkBusy = false;
    }
  }

  private async inspectCookies(): Promise<void> {
    const address = parseWebBookUrl(this.currentAddress);
    if (!address || this.busy) return;
    const operation = ++this.operation;
    this.busy = true;
    this.confirmClear = false;
    this.cookieNames = [];
    this.message = '';
    try {
      const raw = await webview.WebCookieManager.fetchCookie(address);
      if (operation !== this.operation) return;
      const names: Set<string> = new Set<string>();
      for (const pair of raw.split(';')) {
        const separator = pair.indexOf('=');
        if (separator <= 0) continue;
        const name = pair.slice(0, separator).trim();
        if (name.length <= 128 && /^[!#$%&'*+.^_`|~\w-]+$/.test(name)) names.add(name);
        if (names.size >= 100) break;
      }
      this.cookieNames = Array.from(names);
      this.message = names.size === 0 ? '当前网页暂无可查看的 Cookie' : '';
    } catch (_) {
      if (operation === this.operation) this.message = '当前网页暂无可查看的 Cookie，或网页服务尚未就绪';
    } finally {
      if (operation === this.operation) this.busy = false;
    }
  }

  private async writeCookies(clear: boolean): Promise<void> {
    if (this.busy || (clear && !this.confirmClear)) return;
    const operation = ++this.operation;
    this.busy = true;
    this.confirmClear = false;
    this.message = '';
    let cleared = false;
    try {
      if (clear) {
        await webview.WebCookieManager.clearAllCookies();
        cleared = true;
        if (operation === this.operation) this.cookieNames = [];
      }
      await webview.WebCookieManager.saveCookieAsync();
      if (operation === this.operation) {
        this.getUIContext().getPromptAction().showToast({
          message: clear ? '已清除应用网页 Cookie' : '已写入可持久保存的网页 Cookie', duration: 2500
        });
      }
    } catch (_) {
      if (operation === this.operation) this.message = cleared ? '已清除 Cookie，写入磁盘失败' :
        (clear ? '无法清除 Cookie，请稍后重试' : '无法保存 Cookie，请先打开一个网页');
    } finally {
      if (operation === this.operation) this.busy = false;
    }
  }

  private clearWebCache(): void {
    this.confirmClear = false;
    try {
      this.message = '';
      if (this.clearCache()) this.getUIContext().getPromptAction().showToast({ message: '已清除网页缓存', duration: 2500 });
      else this.message = '网页服务尚未就绪，请先打开一个网页';
    } catch (_) {
      this.message = '无法清除网页缓存，请稍后重试';
    }
  }

  private updateSwitch(key: string, value: boolean): void {
    this.update({
      followAppDark: key === 'followAppDark' ? value : this.config.followAppDark,
      safeBrowsing: key === 'safeBrowsing' ? value : this.config.safeBrowsing,
      httpsOnly: key === 'httpsOnly' ? value : this.config.httpsOnly,
      javaScript: key === 'javaScript' ? value : this.config.javaScript,
      adBlock: key === 'adBlock' ? value : this.config.adBlock
    });
  }

  private async importRules(): Promise<void> {
    if (this.ruleBusy) return;
    const operation = ++this.ruleOperation;
    this.ruleBusy = true;
    this.ruleMessage = '';
    try {
      const context = this.getUIContext().getHostContext() as common.UIAbilityContext;
      const rules = await BrowserAdRules.chooseCustom(context, () => operation === this.ruleOperation);
      if (rules !== null && operation === this.ruleOperation) this.adRules = rules;
    } catch (error) {
      if (operation === this.ruleOperation) {
        this.ruleMessage = error instanceof Error ? error.message : '设备无法安装此屏蔽规则';
      }
    } finally {
      if (operation === this.ruleOperation) this.ruleBusy = false;
    }
  }

  private changeRule(rule: BrowserAdRule, enabled: boolean, remove: boolean = false): void {
    if (this.ruleBusy || (!remove && rule.enabled === enabled)) return;
    try {
      const context = this.getUIContext().getHostContext() as common.UIAbilityContext;
      this.adRules = remove ? BrowserAdRules.remove(context, rule.id) : BrowserAdRules.toggle(context, rule.id, enabled);
      this.ruleMessage = '';
    } catch (_) {
      this.ruleMessage = '无法应用所选屏蔽规则，请重试';
      this.adRules = this.adRules.slice();
    }
  }

  @Builder
  private ruleRow(rule: BrowserAdRule) {
    Row({ space: 10 }) {
      Column({ space: 3 }) {
        Text(rule.name).width('100%').fontSize(15).fontColor(this.colors.text)
          .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
        if (rule.builtin) Text('内置').width('100%').fontSize(12).fontColor(this.colors.secondary)
      }.layoutWeight(1)
      if (!rule.builtin) {
        Button({ type: ButtonType.Circle, buttonStyle: ButtonStyleMode.TEXTUAL }) {
          SymbolGlyph($r('sys.symbol.trash')).fontSize(17).fontColor([this.colors.secondary]).accessibilityLevel('no')
        }.width(40).height(40).padding(0).accessibilityText(`移除 ${rule.name}`)
          .enabled(!this.ruleBusy).onClick(() => this.changeRule(rule, false, true))
      }
      Toggle({ type: ToggleType.Switch, isOn: rule.enabled }).accessibilityText(rule.name)
        .selectedColor(this.colors.accent).enabled(!this.ruleBusy)
        .onChange((enabled: boolean): void => this.changeRule(rule, enabled))
    }.width('100%').constraintSize({ minHeight: 52 }).padding({ left: 46, right: 14, top: 6, bottom: 6 })
  }

  @Builder
  private managementEntry(label: string, section: string) {
    this.actionRow(label, section === 'bookmarks' ? '查看已收藏的网页' :
      section === 'history' ? '查看访问记录' : '查看下载进度和已保存的文件',
      section === 'bookmarks' ? $r('sys.symbol.bookmark') :
        section === 'history' ? $r('sys.symbol.clock') : $r('sys.symbol.arrow_down_circle'),
      true, () => this.openSection(section), true)
    if (section !== 'downloads') this.separator()
  }

  @Builder
  private heading(title: string) {
    Text(title).fontSize(13).fontWeight(FontWeight.Medium).fontColor(this.colors.secondary).width('100%')
      .padding({ left: 14, bottom: 4 })
  }

  @Builder
  private separator() {
    Divider().strokeWidth(1).color(`#20${this.colors.text.slice(-6)}`).margin({ left: 46, right: 14 })
  }

  @Builder
  private note(value: string) {
    Text(value).width('100%').fontColor(this.colors.secondary).fontSize(13).lineHeight(19)
      .padding({ left: 14, right: 14, top: 6, bottom: 8 })
  }

  @Builder
  private titleAndSummary(title: string, summary: string) {
    Column({ space: 3 }) {
      Text(title).fontSize(16).fontWeight(FontWeight.Medium).fontColor(this.colors.text).width('100%')
      if (summary) Text(summary).fontSize(13).lineHeight(18).fontColor(this.colors.secondary).width('100%')
    }.layoutWeight(1)
  }

  @Builder
  private actionRow(title: string, summary: string, icon: Resource, enabled: boolean,
    action: () => void, disclosure: boolean = false) {
    Button({ type: ButtonType.Normal, buttonStyle: ButtonStyleMode.TEXTUAL }) {
      Row({ space: 12 }) {
        SymbolGlyph(icon).fontSize(20).fontColor([this.colors.accent]).accessibilityLevel('no')
        this.titleAndSummary(title, summary)
        if (disclosure) {
          SymbolGlyph($r('sys.symbol.chevron_right')).fontSize(15).fontColor([this.colors.secondary])
            .accessibilityLevel('no')
        }
      }.width('100%')
    }.width('100%').constraintSize({ minHeight: 52 }).padding({ left: 14, right: 14, top: 10, bottom: 10 })
      .attributeModifier(new AppActionRow(this.glassLevel, this.colors.background, 14, this.reduceMotion))
      .enabled(enabled).onClick(action)
  }

  @Builder
  private switchRow(title: string, summary: string, icon: Resource, enabled: boolean, change: (value: boolean) => void) {
    Row({ space: 12 }) {
      SymbolGlyph(icon).fontSize(20).fontColor([this.colors.accent]).accessibilityLevel('no')
      this.titleAndSummary(title, summary)
      Toggle({ type: ToggleType.Switch, isOn: enabled }).accessibilityText(title)
        .selectedColor(this.colors.accent).onChange(change)
    }.width('100%').constraintSize({ minHeight: 56 }).padding({ left: 14, right: 14, top: 10, bottom: 10 })
  }

  private groupTint(): string {
    if (colorOn(this.colors.background) === '#FF000000') return this.colors.panel;
    return this.glassLevel === 3 ? this.colors.background : `#68${this.colors.background.slice(-6)}`;
  }

  build() {
    Column({ space: 18 }) {
      Column({ space: 4 }) {
        this.heading('浏览管理')
        Column() {
          this.managementEntry('书签', 'bookmarks')
          this.managementEntry('历史记录', 'history')
          this.managementEntry('下载管理', 'downloads')
          this.separator()
          this.actionRow(this.bookmarkBusy ? '正在导入…' : '导入 HTML 书签', '支持 .html 或 .htm，按网址合并',
            $r('sys.symbol.doc_text'), !this.bookmarkBusy, () => { void this.chooseBookmarks(); })
          if (this.bookmarkMessage) this.note(this.bookmarkMessage)
        }.width('100%').borderRadius(APP_CARD_RADIUS).backgroundColor(this.groupTint())
      }.width('100%')
      Column({ space: 4 }) {
        this.heading('内容与外观')
        Column() {
          this.switchRow('广告屏蔽', '可同时启用多份规则，刷新网页后生效',
            $r('sys.symbol.nosign'), this.config.adBlock, (value: boolean): void => this.updateSwitch('adBlock', value))
          ForEach(this.adRules, (rule: BrowserAdRule) => {
            this.separator()
            this.ruleRow(rule)
          }, (rule: BrowserAdRule): string => rule.id + ':' + String(rule.enabled))
          this.separator()
          this.actionRow(this.ruleBusy ? '正在导入…' : '导入屏蔽规则', '可多选 EasyList 格式的 TXT 文件', $r('sys.symbol.doc_text'),
            !this.ruleBusy, () => { void this.importRules(); })
          if (this.ruleMessage) this.note(this.ruleMessage)
          this.separator()
          this.switchRow('网页深色跟随应用', '支持自动深色的网页会跟随氢阅读主题', $r('sys.symbol.eye_slash'),
            this.config.followAppDark, (value: boolean): void => this.updateSwitch('followAppDark', value))
        }.width('100%').borderRadius(APP_CARD_RADIUS).backgroundColor(this.groupTint())
      }.width('100%')
      Column({ space: 4 }) {
        this.heading('安全与网页权限')
        Column() {
          this.switchRow('安全浏览', '在设备支持时使用系统的风险网址检查', $r('sys.symbol.nosign'),
            this.config.safeBrowsing, (value: boolean): void => this.updateSwitch('safeBrowsing', value))
          this.separator()
          this.switchRow('仅允许 HTTPS', '开启后拒绝通过 HTTP 打开网页', $r('sys.symbol.lock'),
            this.config.httpsOnly, (value: boolean): void => this.updateSwitch('httpsOnly', value))
          this.separator()
          this.switchRow('允许网页 JavaScript', '关闭后部分网页及转书功能可能受限', $r('sys.symbol.doc_text'),
            this.config.javaScript, (value: boolean): void => this.updateSwitch('javaScript', value))
        }.width('100%').borderRadius(APP_CARD_RADIUS).backgroundColor(this.groupTint())
        this.note('网页权限由系统管控，证书校验失败时会停止加载。')
      }.width('100%')
      Column({ space: 4 }) {
        this.heading('Cookie 与网页缓存')
        Column() {
          this.actionRow('写入网页 Cookie', '', $r('sys.symbol.arrow_down_circle'), !this.busy,
            () => { void this.writeCookies(false); })
          this.separator()
          this.actionRow('查看当前网页 Cookie 名称', '', $r('sys.symbol.doc_text'),
            !this.busy && parseWebBookUrl(this.currentAddress).length > 0, () => { void this.inspectCookies(); })
          if (this.cookieNames.length > 0) this.note(this.cookieNames.join('、'))
          this.separator()
          this.actionRow('仅清除网页资源缓存', '保留 Cookie，部分网页需要重新加载资源', $r('sys.symbol.trash'),
            !this.busy, () => this.clearWebCache())
          this.separator()
          if (this.confirmClear) {
            Column({ space: 8 }) {
            this.note('此操作会清除应用内网页共用的 Cookie。已登录的网站可能需要重新登录。')
            Row({ space: 8 }) {
              Button('取消', { buttonStyle: ButtonStyleMode.TEXTUAL }).attributeModifier(this.buttonStyle())
                .layoutWeight(1).constraintSize({ minHeight: 46 }).onClick(() => { this.confirmClear = false; })
              Button('确认清除 Cookie', { buttonStyle: ButtonStyleMode.TEXTUAL }).attributeModifier(this.buttonStyle())
                .layoutWeight(1).constraintSize({ minHeight: 46 }).enabled(!this.busy)
                .onClick(() => { void this.writeCookies(true); })
            }.width('100%').padding({ left: 8, right: 8 })
            }.width('100%').transition(appRevealTransition(this.motionDamping, this.reduceMotion, -6))
          } else {
            this.actionRow('清除应用网页 Cookie', '', $r('sys.symbol.trash'), !this.busy,
              () => { this.confirmClear = true; })
          }
          if (this.message) this.note(this.message)
        }.width('100%').borderRadius(APP_CARD_RADIUS).backgroundColor(this.groupTint())
        this.note('系统清理工具可能移除 ArkWeb 的 Cookie，届时需要重新登录。')
      }.width('100%')
    }.width('100%').padding({ bottom: 16 })
  }
}
