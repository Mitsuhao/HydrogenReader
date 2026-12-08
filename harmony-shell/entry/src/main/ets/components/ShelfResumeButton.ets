import { AppSymbol } from './AppSymbol';
import { colorOn } from '../core/book/AppAppearance';
import { SHELF_FOREGROUND, ShelfSmartReach } from '../core/book/ShelfSmartReach';
import { AppControlGlass, glassButtonShadow } from './AppNavigationGlass';

@Component
export struct ShelfResumeButton {
  @Prop @Watch('syncReach') smartReach: boolean = false;
  @StorageProp(SHELF_FOREGROUND) @Watch('syncReach') private foreground: boolean = true;
  @Prop slotWidth: number = 68;
  @Prop slotHeight: number = 51;
  @Prop accent: string = '#FF105DF7';
  @Prop ink: string = '#FF191919';
  @Prop dark: boolean = false;
  @Prop glassLevel: number = 0;
  @Prop reduceMotion: boolean = false;
  @Prop label: string = '继续阅读';
  @Prop webBack: boolean = false;
  @Prop webAd: boolean = false;
  @Prop selected: boolean = false;
  @Prop backAvailable: boolean = true;
  @Prop @Watch('syncReach') pageActive: boolean = true;
  @Prop bookTitle: string = '';
  action: () => void = () => {};
  longAction: () => void = () => {};
  doubleAction: () => void = () => {};
  private clickTimer: number = -1;
  private webLongPressed: boolean = false;
  @State private left: boolean = false;
  @State private pressed: boolean = false;
  private readonly reach = new ShelfSmartReach((left: boolean): void => {
    if (!this.pressed) this.left = left;
  });

  aboutToAppear(): void {
    this.syncReach();
  }

  aboutToDisappear(): void {
    this.reach.stop();
    this.cancelClick();
  }

  private syncReach(): void {
    this.reach.update(this.smartReach && this.foreground && this.pageActive);
    if (!this.pageActive) this.cancelClick();
  }

  private cancelClick(): void {
    if (this.clickTimer < 0) return;
    clearTimeout(this.clickTimer);
    this.clickTimer = -1;
  }

  private click(): void {
    if (!this.pageActive || this.webLongPressed) return;
    if (!this.webBack) {
      this.action();
      return;
    }
    if (this.clickTimer >= 0) {
      this.cancelClick();
      this.doubleAction();
      return;
    }
    this.clickTimer = setTimeout((): void => {
      this.clickTimer = -1;
      if (this.pageActive && this.backAvailable) this.action();
    }, 275);
  }

  build() {
    Row() {
      Button({ type: ButtonType.Capsule, buttonStyle: ButtonStyleMode.NORMAL }) {
        Stack() {
          AppSymbol({ icon: this.webAd ? $r('sys.symbol.checkmark_shield') : this.webBack ?
            $r('sys.symbol.arrow_left') : $r('sys.symbol.book_pages'), glyphSize: this.webBack ? 20 : 27,
            color: this.pressed ? colorOn(this.accent) : this.ink })
        }.opacity(this.webBack && !this.backAvailable ? 0.48 : 1).hitTestBehavior(HitTestMode.None)
      }.id(this.webAd ? 'browser-ad-toggle' : this.webBack ? 'browser-back-fab' : 'shelf-resume-fab').width(this.slotWidth).height(this.slotHeight).padding(0)
        .backgroundColor(Color.Transparent)
        .attributeModifier(new AppControlGlass<ButtonAttribute>(this.glassLevel, this.accent,
          this.slotHeight / 2, true, this.pressed || this.selected, this.reduceMotion, false))
         .shadow(glassButtonShadow(!this.dark && this.glassLevel !== 3))
        .border({ width: 1, radius: this.slotHeight / 2,
          color: this.pressed ? '#A0FFFFFF' : this.dark ? '#50FFFFFF' : '#28000000' })
        .backgroundBlurStyle(this.pressed || this.glassLevel === 3 ? BlurStyle.NONE : BlurStyle.COMPONENT_ULTRA_THIN,
          { scale: this.glassLevel === 1 ? 0.24 : 0.48 })
        .accessibilityText(this.label).accessibilityDescription(this.bookTitle).accessibilitySelected(this.selected)
        .onTouch((event: TouchEvent): void => {
          if (event.type === TouchType.Down) {
            this.pressed = true;
            this.webLongPressed = false;
          }
          if (event.type === TouchType.Up || event.type === TouchType.Cancel) this.pressed = false;
        })
        .onClick(() => this.click())
        .priorityGesture(LongPressGesture({ repeat: false, duration: 500 }).onAction(() => {
          if (!this.webBack || !this.pageActive) return;
          this.webLongPressed = true;
          this.cancelClick();
          this.longAction();
        }))
    }.width('100%').justifyContent(this.left ? FlexAlign.Start : FlexAlign.End)
      .hitTestBehavior(HitTestMode.Transparent)
  }
}
