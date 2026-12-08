import { image } from '@kit.ImageKit';
import { Book } from '../core/book/Book';
import { shelfBookKey } from '../core/book/ShelfLayoutService';
import { BookSource } from '../core/source/BookSource';
import { BookArtwork } from './BookArtwork';
import { appSpringAnimation } from './AppPageMotion';

const VISIBLE_COVERS = 5;
export const SHELF_CAROUSEL_LIMIT = 10;

export function shelfCarouselIndex(index: number, count: number): number {
  return count > 0 ? ((index % count) + count) % count : 0;
}

interface CarouselCard {
  book: Book;
  index: number;
}

export function shelfCarouselCards(books: Book[], center: number): CarouselCard[] {
  const count = Math.min(books.length, SHELF_CAROUSEL_LIMIT);
  const slots = Math.min(VISIBLE_COVERS, count);
  const cards: CarouselCard[] = [];
  const left = Math.floor((slots - 1) / 2);
  for (let slot = 0; slot < slots; slot++) {
    const index = shelfCarouselIndex(center + slot - left, count);
    cards.push({ book: books[index], index: index });
  }
  return cards;
}

export function shelfCarouselCoverWidth(width: number, compact: boolean): number {
  return Math.max(44, Math.min(compact ? 72 : 108, Math.floor(width * 0.29)));
}

export function shelfCarouselHeight(width: number, compact: boolean): number {
  return Math.ceil(shelfCarouselCoverWidth(width, compact) * 1.42) + 60;
}

@Component
export struct ShelfRecentCarousel {
  @Prop books: Book[] = [];
  @Prop viewportWidth: number = 0;
  @Prop compact: boolean = false;
  @Prop reduceMotion: boolean = false;
  @Prop motionDamping: number = 2;
  @Prop paper: string = '#FFFFFFFF';
  @Prop ink: string = '#FF181818';
  @Prop secondary: string = '#FF555555';
  sourceFor: (book: Book) => BookSource | null = () => null;
  localArtwork: (book: Book) => string = () => '';
  openBook: (book: Book) => void = () => {};
  trackTouch: (event: TouchEvent) => void = () => {};
  onBackdrop: (next: image.PixelMap | null, previous: image.PixelMap | null) => void = () => {};
  @State private center: number = 0;
  @State private drag: number = 0;
  private currentBackdrop: image.PixelMap | null = null;
  private active: boolean = false;

  aboutToAppear(): void {
    this.active = true;
  }

  aboutToDisappear(): void {
    this.active = false;
    this.clearBackdrop();
  }

  private clearBackdrop(): void {
    const previous = this.currentBackdrop;
    this.currentBackdrop = null;
    if (previous !== null) this.onBackdrop(null, previous);
  }

  private centerBook(): Book | undefined {
    return this.books[shelfCarouselIndex(this.center, this.books.length)];
  }

  private acceptBackdrop(book: Book, next: image.PixelMap | null, previous: image.PixelMap | null): void {
    if (next === null) {
      if (previous === this.currentBackdrop) this.clearBackdrop();
      return;
    }
    const current = this.centerBook();
    if (!this.active || current === undefined || shelfBookKey(current) !== shelfBookKey(book)) return;
    const old = this.currentBackdrop;
    this.currentBackdrop = next;
    this.onBackdrop(next, old);
  }

  private step(): number {
    return Math.min(88, Math.max(30, this.viewportWidth * 0.19));
  }

  private coverOffset(index: number): number {
    const count = Math.min(this.books.length, SHELF_CAROUSEL_LIMIT);
    const left = Math.floor((Math.min(VISIBLE_COVERS, count) - 1) / 2);
    return shelfCarouselIndex(index - this.center + left, count) - left;
  }

  private depth(index: number): number {
    return Math.min(2.6, Math.abs(this.coverOffset(index) + this.drag));
  }

  private finishDrag(direction: number): void {
    const next = shelfCarouselIndex(this.center + direction, this.books.length);
    if (next !== this.center) this.clearBackdrop();
    const settle = (): void => {
      this.center = next;
      this.drag = 0;
    };
    if (this.reduceMotion) settle();
    else this.getUIContext().animateTo(appSpringAnimation(this.motionDamping, false), settle);
  }

  @Builder
  private cover(card: CarouselCard) {
    Button({ type: ButtonType.Normal, buttonStyle: ButtonStyleMode.NORMAL }) {
      BookArtwork({ book: card.book, source: this.sourceFor(card.book), persistCover: true,
        artworkWidth: shelfCarouselCoverWidth(this.viewportWidth, this.compact),
        artworkHeight: Math.ceil(shelfCarouselCoverWidth(this.viewportWidth, this.compact) * 1.42),
        paper: this.paper, ink: this.secondary, localArtwork: this.localArtwork, backdropEnabled: this.coverOffset(card.index) === 0,
        onBackdrop: (next: image.PixelMap | null, previous: image.PixelMap | null): void => {
          this.acceptBackdrop(card.book, next, previous);
        } })
    }.padding(0).backgroundColor(Color.Transparent)
      .scale({ x: 1 - this.depth(card.index) * 0.15, y: 1 - this.depth(card.index) * 0.15 })
      .rotate({ x: 0, y: 1, z: 0, angle: this.reduceMotion ? 0 : Math.max(-35, Math.min(35, -22 * (this.coverOffset(card.index) + this.drag))), perspective: 650 })
      .translate({ x: this.step() * (this.coverOffset(card.index) + this.drag) })
      .opacity(1 - this.depth(card.index) * 0.15).zIndex(10 - this.depth(card.index))
      .accessibilityText(`继续阅读：${card.book.name}`)
      .onClick(() => this.openBook(card.book))
  }

  build() {
    Column({ space: 4 }) {
      Stack() {
        ForEach(shelfCarouselCards(this.books, this.center), (card: CarouselCard) => {
          this.cover(card)
        }, (card: CarouselCard): string => shelfBookKey(card.book))
      }.width('100%').height(Math.ceil(shelfCarouselCoverWidth(this.viewportWidth, this.compact) * 1.42) + 6)
      Text(this.centerBook()?.name ?? '').fontSize(17).fontWeight(FontWeight.Medium).fontColor(this.ink)
        .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
      if (this.centerBook()?.author) {
        Text(this.centerBook()?.author ?? '').fontSize(13).fontColor(this.secondary)
          .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
      }
    }.width('100%').height(shelfCarouselHeight(this.viewportWidth, this.compact)).clip(true)
      .justifyContent(FlexAlign.Center).onTouch((event: TouchEvent) => this.trackTouch(event))
      .gesture(PanGesture({ fingers: 1, direction: PanDirection.Horizontal })
        .onActionUpdate((event: GestureEvent): void => {
          if (this.books.length > 1 && !this.reduceMotion) {
            this.drag = Math.max(-1, Math.min(1, event.offsetX / this.step()));
          }
        })
        .onActionEnd((event: GestureEvent): void => {
          const threshold = Math.max(16, this.step() * 0.3);
          this.finishDrag(Math.abs(event.offsetX) < threshold ? 0 : event.offsetX < 0 ? 1 : -1);
        })
        .onActionCancel((): void => this.finishDrag(0)))
  }
}
