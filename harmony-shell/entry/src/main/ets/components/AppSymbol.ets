/** Common rendering for decorative HarmonyOS Symbols. The containing control supplies the accessible label. */
@Component
export struct AppSymbol {
  @Prop icon: Resource = $r('sys.symbol.info_circle');
  @Prop glyphSize: number = 20;
  @Prop color: ResourceColor = Color.Black;

  build() {
    SymbolGlyph(this.icon)
      .fontSize(this.glyphSize)
      .fontColor([this.color])
      .fontWeight(FontWeight.Regular)
      .renderingStrategy(SymbolRenderingStrategy.SINGLE)
      .hitTestBehavior(HitTestMode.None)
      .accessibilityLevel('no')
  }
}

/** Shared icon vocabulary for actions used across reader, settings and browser surfaces. */
export function appActionSymbol(action: string): Resource {
  switch (action) {
    case 'back': return $r('sys.symbol.arrow_left');
    case 'book': return $r('sys.symbol.book');
    case 'palette': return $r('sys.symbol.paintpalette');
    case 'archive': return $r('sys.symbol.archivebox');
    case 'storage': return $r('sys.symbol.externaldrive');
    case 'globe': return $r('sys.symbol.globe_badge_message');
    case 'info': return $r('sys.symbol.info_circle');
    case 'home': return $r('sys.symbol.house');
    case 'history': return $r('sys.symbol.clock');
    case 'resources': return $r('sys.symbol.doc_text_badge_magnifyingglass');
    case 'desktop': return $r('sys.symbol.desktop');
    case 'mobile': return $r('sys.symbol.rectangle_portrait_rotate');
    case 'download': return $r('sys.symbol.download');
    case 'downloadManager': return $r('sys.symbol.square_and_arrow_down_1');
    case 'bookmark': return $r('sys.symbol.bookmark');
    case 'addBookmark': return $r('sys.symbol.bookmark_fill');
    case 'login': return $r('sys.symbol.lock_open');
    case 'search': return $r('sys.symbol.magnifyingglass');
    case 'switch': return $r('sys.symbol.arrow_left_arrow_right');
    case 'refresh': return $r('sys.symbol.arrow_clockwise');
    case 'previous': return $r('sys.symbol.chevron_left');
    case 'next': return $r('sys.symbol.chevron_right');
    case 'toc': return $r('sys.symbol.list_bullet');
    case 'speech': return $r('sys.symbol.headphones');
    case 'appearance': return $r('sys.symbol.textformat');
    case 'reviews': return $r('sys.symbol.message');
    default: return $r('sys.symbol.gearshape');
  }
}
