import { common } from '@kit.AbilityKit';
import { ThemeColors } from '../core/book/ReaderConfigStore';
import {
  AppWallpaperConfig, AppWallpaperStore, WallpaperFrame, WALLPAPER_MAX_ZOOM,
  appWallpaperFrame, emptyAppWallpaper, normalizeWallpaperCrop
} from '../core/book/AppWallpaperStore';

@Component
export struct AppWallpaperBackground {
  @Prop value: AppWallpaperConfig = emptyAppWallpaper();
  @Prop viewportWidth: number = 0;
  @Prop viewportHeight: number = 0;
  @Prop wash: ResourceColor = Color.Transparent;
  @Prop extendSystemBars: boolean = false;
  @State private measuredWidth: number = 0;
  @State private measuredHeight: number = 0;

  private frame(): WallpaperFrame {
    return appWallpaperFrame(this.viewportWidth || this.measuredWidth, this.viewportHeight || this.measuredHeight,
      this.value.width, this.value.height, this.value);
  }

  private wallpaperSize(): SizeOptions | ImageSize {
    const frame = this.frame();
    if (frame.width === 0) return ImageSize.Cover;
    const size: SizeOptions = { width: frame.width, height: frame.height };
    return size;
  }

  private wallpaperPosition(): Position | Alignment {
    const frame = this.frame();
    if (frame.width === 0) return Alignment.Center;
    const position: Position = { x: frame.x, y: frame.y };
    return position;
  }

  build() {
    Stack() {
      if (this.value.uri) {
        Stack().width('100%').height('100%')
          .backgroundImage(this.value.uri, ImageRepeat.NoRepeat)
          .backgroundImageSize(this.wallpaperSize())
          .backgroundImagePosition(this.wallpaperPosition())
          .expandSafeArea(this.extendSystemBars ? [SafeAreaType.SYSTEM, SafeAreaType.CUTOUT] : [],
            this.extendSystemBars ? [SafeAreaEdge.TOP, SafeAreaEdge.BOTTOM, SafeAreaEdge.START, SafeAreaEdge.END] : [])
        if (this.wash !== Color.Transparent) {
          Column().width('100%').height('100%').backgroundColor(this.wash)
            .expandSafeArea(this.extendSystemBars ? [SafeAreaType.SYSTEM, SafeAreaType.CUTOUT] : [],
              this.extendSystemBars ? [SafeAreaEdge.TOP, SafeAreaEdge.BOTTOM, SafeAreaEdge.START, SafeAreaEdge.END] : [])
        }
      }
    }
    .width('100%').height('100%').hitTestBehavior(HitTestMode.None)
    .accessibilityLevel('no-hide-descendants')
    .onAreaChange((_: Area, area: Area) => {
      if (!this.viewportWidth) this.measuredWidth = Number(area.width);
      if (!this.viewportHeight) this.measuredHeight = Number(area.height);
    })
  }
}

@Component
export struct AppWallpaperEditor {
  @Prop colors: ThemeColors;
  @Prop value: AppWallpaperConfig = emptyAppWallpaper();
  @Prop viewportWidth: number = 0;
  @Prop viewportHeight: number = 0;
  onSave: (value: AppWallpaperConfig) => void = () => {};
  @State private draft: AppWallpaperConfig = emptyAppWallpaper();
  @State private editorWidth: number = 0;
  @State private busy: boolean = false;
  @State private message: string = '';
  private store: AppWallpaperStore | null = null;
  private active: boolean = false;
  private saving: boolean = false;
  private savedAsset: string = '';
  private panX: number = 0;
  private panY: number = 0;
  private pinchZoom: number = 1;

  aboutToAppear(): void {
    this.active = true;
    this.store = new AppWallpaperStore(this.getUIContext().getHostContext() as common.UIAbilityContext);
    this.savedAsset = this.value.asset;
    this.draft = this.value;
  }

  aboutToDisappear(): void {
    this.active = false;
    if (!this.saving && this.draft.asset !== this.savedAsset) this.store?.discard(this.draft.asset);
  }

  private async chooseImage(): Promise<void> {
    const store = this.store;
    if (!store || this.busy) return;
    this.busy = true;
    this.message = '';
    try {
      const result = await store.select();
      if (!result) return;
      if (!this.active) {
        await store.discard(result.asset);
        return;
      }
      const oldDraft = this.draft.asset;
      this.draft = result;
      if (oldDraft !== this.savedAsset) await store.discard(oldDraft);
    } catch (error) {
      this.message = error instanceof Error ? error.message : '无法打开图片';
    } finally {
      this.busy = false;
    }
  }

  private async apply(): Promise<void> {
    const store = this.store;
    if (!store || this.busy) return;
    this.busy = true;
    this.saving = true;
    this.message = '';
    const value = this.draft;
    try {
      await store.save(value, this.savedAsset);
      this.savedAsset = value.asset;
      this.onSave(value);
      if (this.active) this.getUIContext().getPromptAction().showToast({
        message: value.asset ? '已应用背景图' : '已恢复主题底色', duration: 2500
      });
    } catch (error) {
      this.message = error instanceof Error ? error.message : '无法保存背景图';
      if (!this.active && value.asset !== this.savedAsset) await store.discard(value.asset);
    } finally {
      this.saving = false;
      this.busy = false;
    }
  }

  private removeDraft(): void {
    if (this.busy) return;
    const asset = this.draft.asset;
    this.draft = emptyAppWallpaper();
    if (asset !== this.savedAsset) this.store?.discard(asset);
    this.message = '';
  }

  private changeCrop(zoom: number, x: number, y: number): void {
    if (this.busy || !this.draft.asset) return;
    const crop = normalizeWallpaperCrop(zoom, x, y);
    this.draft = { asset: this.draft.asset, uri: this.draft.uri, width: this.draft.width, height: this.draft.height,
      zoom: crop.zoom, x: crop.x, y: crop.y };
    if (this.message) this.message = '';
  }

  private previewAspect(): number {
    return this.viewportWidth > 0 && this.viewportHeight > 0 ? this.viewportWidth / this.viewportHeight : 0.62;
  }

  private useSideBySide(): boolean {
    return this.editorWidth >= 520 && this.previewAspect() > 1;
  }

  private previewWidth(): number {
    const aspect = this.previewAspect();
    const maxHeight = aspect > 1 ? 240 : 320;
    const width = this.editorWidth || 320;
    const available = this.useSideBySide() ? (width - 16) / 2 : width;
    return Math.min(available, maxHeight * aspect);
  }

  private previewHeight(): number {
    return this.previewWidth() / this.previewAspect();
  }

  private pan(event: GestureEvent): void {
    const width = this.previewWidth();
    const height = this.previewHeight();
    const frame = appWallpaperFrame(width, height, this.draft.width, this.draft.height, this.draft);
    const x = frame.width - width > 1 ? this.panX + (2 * event.offsetX) / (frame.width - width) : this.draft.x;
    const y = frame.height - height > 1 ? this.panY + (2 * event.offsetY) / (frame.height - height) : this.draft.y;
    this.changeCrop(this.draft.zoom, x, y);
  }

  @Builder
  private buildPreview() {
    Stack() {
      AppWallpaperBackground({ value: this.draft, viewportWidth: this.previewWidth(), viewportHeight: this.previewHeight() })
    }
    .width(this.previewWidth()).height(this.previewHeight()).backgroundColor(this.colors.background)
    .clip(true).borderRadius(8).border({ width: 1, color: this.colors.secondary })
    .accessibilityText('背景图裁切预览')
    .priorityGesture(GestureGroup(GestureMode.Exclusive,
      PinchGesture({ fingers: 2 }).onActionStart(() => { this.pinchZoom = this.draft.zoom; })
        .onActionUpdate((event: GestureEvent) => { this.changeCrop(this.pinchZoom * event.scale,
          this.draft.x, this.draft.y); }),
      PanGesture({ fingers: 1, distance: 4 }).onActionStart(() => {
        this.panX = this.draft.x;
        this.panY = this.draft.y;
      }).onActionUpdate((event: GestureEvent) => { this.pan(event); })
    ))
  }

  @Builder
  private buildSlider(label: string, value: number, min: number, max: number, onChange: (value: number) => void) {
    Row({ space: 8 }) {
      Text(label).fontSize(14).width(62).fontColor(this.colors.text)
      Slider({ value: value, min: min, max: max, step: 1 })
        .layoutWeight(1).constraintSize({ minHeight: 44 }).selectedColor(this.colors.accent)
        .enabled(!this.busy).accessibilityText(label).onChange(onChange)
    }.width('100%')
  }

  @Builder
  private buildApplyButton() {
    Button('应用背景').width('100%').constraintSize({ minHeight: 46 }).enabled(!this.busy)
      .onClick(() => { this.apply(); })
  }

  @Builder
  private buildCropControls() {
    Column({ space: 8 }) {
      this.buildSlider('缩放', Math.round(this.draft.zoom * 100), 100, WALLPAPER_MAX_ZOOM * 100,
        (n: number) => { this.changeCrop(n / 100, this.draft.x, this.draft.y); })
      this.buildSlider('左右位置', Math.round(this.draft.x * 100), -100, 100,
        (n: number) => { this.changeCrop(this.draft.zoom, n / 100, this.draft.y); })
      this.buildSlider('上下位置', Math.round(this.draft.y * 100), -100, 100,
        (n: number) => { this.changeCrop(this.draft.zoom, this.draft.x, n / 100); })
      this.buildApplyButton()
    }.width(this.useSideBySide() ? this.editorWidth - this.previewWidth() - 16 : '100%')
  }

  build() {
    Column({ space: 8 }) {
      Text('应用背景图').width('100%').fontSize(18).fontWeight(FontWeight.Medium).fontColor(this.colors.text)
      Row({ space: 8 }) {
        Button(this.draft.asset ? '换图' : '选择图片').constraintSize({ minHeight: 44 }).layoutWeight(1)
          .enabled(!this.busy).onClick(() => { this.chooseImage(); })
        if (this.draft.asset) {
          Button('恢复构图').constraintSize({ minHeight: 44 }).layoutWeight(1).enabled(!this.busy)
            .onClick(() => { this.changeCrop(1, 0, 0); })
          Button('移除').constraintSize({ minHeight: 44 }).layoutWeight(1).enabled(!this.busy)
            .onClick(() => { this.removeDraft(); })
        }
      }.width('100%')
      if (this.draft.asset) {
        if (this.useSideBySide()) {
          Row({ space: 16 }) {
            this.buildPreview()
            this.buildCropControls()
          }.width('100%').alignItems(VerticalAlign.Top)
        } else {
          this.buildPreview()
          this.buildCropControls()
        }
      } else if (this.value.asset) {
        this.buildApplyButton()
      }
      if (this.message) Text(this.message).width('100%').fontSize(14).fontColor(this.colors.secondary)
    }
    .width('100%')
    .onAreaChange((_: Area, area: Area) => { this.editorWidth = Number(area.width); })
  }
}
