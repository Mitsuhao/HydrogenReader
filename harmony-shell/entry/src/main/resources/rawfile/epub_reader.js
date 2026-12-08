/* Trusted reader shell. Publication markup is never evaluated here. */
(() => {
  'use strict';
  const pending = [];
  let frame, doc, view, root, options, axis = 'x', sign = 1, pitch = 1;
  let initialized = false, position = null, resized = 0, reportTimer = 0, observer;
  const emit = (type, value = '') => {
    if (type === 'position') {
      const old = pending.findIndex(item => item.type === type);
      if (old >= 0) pending.splice(old, 1);
    }
    if (pending.length < 32) pending.push({type, value});
  };
  window.epubDrain = () => JSON.stringify(pending.splice(0));

  let allowSelection = true, tapLeft = .4, tapRight = .4, tapActions = [], noSelectionStyle;
  function applySelection() {
    if (!doc) return;
    if (allowSelection) {
      noSelectionStyle?.remove();
      noSelectionStyle = undefined;
    } else {
      if (!noSelectionStyle) {
        noSelectionStyle = doc.createElementNS(doc.documentElement.namespaceURI, 'style');
        noSelectionStyle.textContent = '*{-webkit-user-select:none!important;user-select:none!important}';
        (doc.head || doc.documentElement).append(noSelectionStyle);
      }
      view.getSelection()?.removeAllRanges();
    }
  }
  window.epubInteraction = (selection, left, right, actions) => {
    allowSelection = selection !== false;
    if (Number.isFinite(left)) tapLeft = Math.min(.45, Math.max(.1, left));
    if (Number.isFinite(right)) tapRight = Math.min(.45, Math.max(.1, right));
    tapActions = Array.isArray(actions) && actions.length === 9 ? actions : [];
    applySelection();
  };

  function viewport() {
    const tag = [...doc.getElementsByTagName('meta')].find(el => /^viewport$/i.test(el.getAttribute('name') || ''));
    const meta = tag?.getAttribute('content') || '';
    const width = Number(/(?:^|[,;\s])width\s*=\s*(\d+(?:\.\d+)?)/i.exec(meta)?.[1]);
    const height = Number(/(?:^|[,;\s])height\s*=\s*(\d+(?:\.\d+)?)/i.exec(meta)?.[1]);
    if (width > 0 && height > 0) return [width, height];
    const svg = doc.documentElement.localName === 'svg' ? doc.documentElement : doc.querySelector('svg');
    const box = svg?.viewBox?.baseVal;
    if (box?.width > 0 && box.height > 0) return [box.width, box.height];
    const image = doc.querySelector('img');
    if (image?.naturalWidth && image.naturalHeight) return [image.naturalWidth, image.naturalHeight];
    return [Math.max(1, doc.documentElement.scrollWidth), Math.max(1, doc.documentElement.scrollHeight)];
  }

  const offset = () => Math.max(0, (axis === 'x' ? root.scrollLeft : root.scrollTop) * sign);
  const extent = () => axis === 'x' ? Math.max(0, root.scrollWidth - root.clientWidth) : Math.max(0, root.scrollHeight - root.clientHeight);
  const jump = amount => {
    const value = sign * Math.min(extent(), Math.max(0, amount));
    if (axis === 'x') root.scrollLeft = value; else root.scrollTop = value;
  };

  function point(node, at) {
    const path = [];
    let current = node;
    while (current && current !== doc.documentElement && path.length < 96) {
      const parent = current.parentNode;
      if (!parent) return null;
      path.unshift(Array.prototype.indexOf.call(parent.childNodes, current));
      current = parent;
    }
    return current === doc.documentElement ? {path, at} : null;
  }

  function leadingPoint() {
    const w = frame.clientWidth, h = frame.clientHeight;
    // Sample the leading edge in reading order, not the geometric centre of the page.
    for (const n of [.035, .075, .13, .23, .4, .6]) {
      for (const cross of [.15, .5, .83]) {
        const x = axis === 'x' ? w * (sign < 0 ? 1 - n : n) : w * (options.verticalLeft ? cross : 1 - cross);
        const y = axis === 'x' ? h * cross : h * n;
        const caret = doc.caretRangeFromPoint?.(x, y);
        if (caret && caret.startContainer.nodeType === 3 && caret.startContainer.data.trim()) {
          const rect = caret.getBoundingClientRect();
          if (rect.left >= -1 && rect.top >= -1 && rect.right <= w + 1 && rect.bottom <= h + 1) {
            const locator = point(caret.startContainer, caret.startOffset);
            if (locator) return locator;
          }
        }
        const visual = doc.elementFromPoint(x, y)?.closest('img,svg,figure');
        if (visual) return point(visual, 0);
      }
    }
    return null;
  }

  function putNode(node, at) {
    let rect;
    if (node?.nodeType === 3) {
      const range = doc.createRange();
      const start = Math.min(Math.max(0, at), node.length);
      range.setStart(node, start);
      range.setEnd(node, Math.min(node.length, start + 1));
      rect = range.getBoundingClientRect();
    } else if (node?.nodeType === 1) rect = node.getBoundingClientRect();
    if (!rect || (!rect.width && !rect.height)) return false;
    const delta = axis === 'y' ? rect.top : sign < 0 ? frame.clientWidth - rect.right : rect.left;
    jump(Math.floor(Math.max(0, offset() + delta + 1) / pitch) * pitch);
    return true;
  }

  function restore(location, anchor) {
    if (options.fixed) return;
    if (location?.point && Array.isArray(location.point.path) && location.point.path.length <= 96) {
      let node = doc.documentElement;
      for (const i of location.point.path) node = node?.childNodes[i];
      if (putNode(node, location.point.at || 0)) return;
    }
    if (anchor) {
      const target = doc.getElementById(anchor) || doc.getElementsByName(anchor)[0];
      if (putNode(target, 0)) return;
    }
    jump(location?.end ? extent() : Math.round((location?.fraction || 0) * extent() / pitch) * pitch);
  }

  function report() {
    if (!initialized) return;
    const total = options.fixed ? 0 : extent();
    const fraction = total ? Math.min(1, offset() / total) : 0;
    position = {point: options.fixed ? null : leadingPoint(), fraction};
    const progress = options.fixed || !total ? 1 : Math.min(1, (offset() + pitch) / (total + pitch));
    emit('position', JSON.stringify({location: position, progress}));
  }

  function layout(location, anchor) {
    frame.style.cssText = '';
    if (options.fixed) {
      const [width, height] = viewport();
      const scale = Math.min(innerWidth / width, innerHeight / height);
      frame.style.cssText = `width:${width}px;height:${height}px;left:${(innerWidth-width*scale)/2}px;top:${(innerHeight-height*scale)/2}px;transform:scale(${scale})`;
      return;
    }
    const body = doc.body;
    if (!body) throw Error('missing body');
    if (typeof options.background === 'string' && options.background) {
      body.style.setProperty('background', options.background, 'important');
      doc.documentElement.style.setProperty('background', options.background, 'important');
    }
    if (typeof options.textColor === 'string' && options.textColor) {
      body.style.setProperty('color', options.textColor, 'important');
    }
    if (Number.isFinite(options.fontSize) && options.fontSize > 0) {
      const fontSize = Math.min(64, options.fontSize);
      body.style.setProperty('font-size', fontSize + 'px', 'important');
      if (Number.isFinite(options.lineHeight) && options.lineHeight > 0) {
        body.style.setProperty('line-height', Math.min(fontSize * 10, options.lineHeight) + 'px', 'important');
      }
    }
    const style = view.getComputedStyle(body);
    const writingMode = style.writingMode || 'horizontal-tb';
    const vertical = /^(vertical|sideways)/.test(writingMode);
    axis = vertical ? 'y' : 'x';
    options.verticalLeft = writingMode.endsWith('-lr');
    sign = style.direction === 'rtl' ? -1 : 1;
    const direction = style.direction;
    const inline = vertical ? frame.clientHeight : frame.clientWidth;
    const block = vertical ? frame.clientWidth : frame.clientHeight;
    pitch = Math.max(1, inline);
    const num = (value) => Number.parseFloat(value) || 0;
    const inlineEdges = num(style.marginInlineStart) + num(style.marginInlineEnd) + num(style.paddingInlineStart) +
      num(style.paddingInlineEnd) + num(style.borderInlineStartWidth) + num(style.borderInlineEndWidth);
    const blockEdges = num(style.marginBlockStart) + num(style.marginBlockEnd) + num(style.paddingBlockStart) +
      num(style.paddingBlockEnd) + num(style.borderBlockStartWidth) + num(style.borderBlockEndWidth);
    const width = Math.max(1, inline - inlineEdges);
    const geometry = {'writing-mode': writingMode, direction, 'box-sizing': 'content-box',
      'inline-size': width + 'px', 'block-size': Math.max(1, block - blockEdges) + 'px',
      'min-inline-size': '0', 'min-block-size': '0', 'max-inline-size': 'none', 'max-block-size': 'none',
      'column-width': width + 'px', 'column-count': 'auto', 'column-gap': Math.max(0, inlineEdges) + 'px',
      'column-fill': 'auto', overflow: 'visible'};
    for (const [name, value] of Object.entries(geometry)) body.style.setProperty(name, value, 'important');
    // A small defaults layer: author declarations (even :where selectors) take precedence.
    if (!doc.getElementById('legado-epub-defaults')) {
      const defaults = doc.createElementNS('http://www.w3.org/1999/xhtml', 'style');
      defaults.id = 'legado-epub-defaults';
      defaults.textContent = '@layer legadoEpubDefaults { :where(img, svg, video) { max-inline-size: 100%; max-block-size: 100%; object-fit: contain } }';
      doc.getElementsByTagName('head')[0]?.prepend(defaults);
    }
    const html = doc.documentElement.style;
    html.setProperty('direction', direction, 'important');
    html.setProperty('writing-mode', writingMode, 'important');
    html.setProperty('overflow', 'hidden', 'important');
    html.setProperty('scroll-behavior', 'auto', 'important');
    restore(location, anchor);
  }

  function step(delta) {
    if (!initialized) return;
    if (!options.fixed) {
      const next = offset() + delta * pitch;
      if (delta < 0 ? offset() > 1 : offset() < extent() - 1) {
        jump(next);
        report();
        return;
      }
    }
    emit(delta < 0 ? 'previous' : 'next');
  }
  function wire() {
    let start = null, lastSwipe = 0;
    doc.addEventListener('touchstart', event => {
      const p = event.touches[0];
      start = event.touches.length === 1 ? [p.clientX, p.clientY] : null;
    }, {passive:true});
    doc.addEventListener('touchcancel', () => { start = null; });
    doc.addEventListener('touchend', event => {
      if (!start || view.getSelection()?.toString()) return;
      const p = event.changedTouches[0], dx = p.clientX - start[0], dy = p.clientY - start[1];
      start = null;
      if (axis === 'y' ? Math.abs(dy) > 38 && Math.abs(dy) > Math.abs(dx) : Math.abs(dx) > 38 && Math.abs(dx) > Math.abs(dy)) {
        lastSwipe = Date.now();
        step((axis === 'y' ? dy : dx) * sign < 0 ? 1 : -1);
      }
    }, {passive:true});
    doc.addEventListener('click', event => {
      const link = event.target.closest?.('a[href],a[*|href]');
      if (link) {
        event.preventDefault();
        try {
          const href = link.getAttribute('href') ?? link.getAttributeNS('http://www.w3.org/1999/xlink', 'href');
          if (href === null) return;
          const target = new URL(href, doc.baseURI);
          if (target.origin === location.origin && target.pathname.startsWith('/book/')) {
            if (target.pathname === new URL(options.url).pathname) {
              restore(null, decodeURIComponent(target.hash.slice(1)));
              report();
            } else emit('link', target.href);
          }
        } catch (_) { /* ignore malformed publication links */ }
        return;
      }
      if (Date.now() - lastSwipe < 300 || view.getSelection()?.toString()) return;
      const horizontal = event.clientX / Math.max(1, view.innerWidth);
      if (tapActions.length === 9) {
        const vertical = event.clientY / Math.max(1, view.innerHeight);
        const column = Math.min(2, Math.max(0, Math.floor(horizontal * 3)));
        const row = Math.min(2, Math.max(0, Math.floor(vertical * 3)));
        const action = tapActions[row * 3 + column];
        if (action === 1) emit('menu');
        else if (action === 0 || action === 2) step(action === 0 ? -1 : 1);
        return;
      }
      if (horizontal >= tapLeft && horizontal < 1 - tapRight) emit('menu');
      else if (axis === 'x') step(horizontal < tapLeft ? -sign : sign);
      else if (event.clientY < frame.clientHeight / 2) step(-sign);
      else step(sign);
    });
    doc.addEventListener('keydown', event => {
      const back = axis === 'x' ? 'ArrowLeft' : 'ArrowUp';
      const forward = axis === 'x' ? 'ArrowRight' : 'ArrowDown';
      if (event.key === back || event.key === forward || event.key === 'PageDown' || event.key === 'PageUp') {
        event.preventDefault();
        step(event.key === 'PageDown' ? 1 : event.key === 'PageUp' ? -1 : event.key === back ? -sign : sign);
      } else if (event.key === 'Escape') emit('menu');
    });
    view.addEventListener('scroll', () => { clearTimeout(reportTimer); reportTimer = setTimeout(report, 100); }, {passive:true});
  }

  window.epubOpen = config => {
    if (frame) return;
    const url = new URL(config.url);
    if (url.origin !== location.origin || !url.pathname.startsWith('/book/')) return;
    options = config;
    frame = document.createElement('iframe');
    frame.className = 'sheet';
    frame.title = 'EPUB 正文';
    frame.setAttribute('sandbox', 'allow-same-origin'); // Never add allow-scripts.
    frame.setAttribute('referrerpolicy', 'no-referrer');
    frame.hidden = true;
    frame.addEventListener('load', async () => {
      if (initialized) return;
      try {
        doc = frame.contentDocument;
        view = frame.contentWindow;
        if (!doc?.documentElement || doc.getElementsByTagName('parsererror').length ||
            doc.location?.pathname !== url.pathname) throw Error('invalid publication document');
        root = doc.scrollingElement || doc.documentElement;
        if (options.fixed) { axis = 'x'; sign = options.direction === 'rtl' ? -1 : 1; }
        await Promise.race([doc.fonts?.ready || Promise.resolve(), new Promise(resolve => setTimeout(resolve, 900))]);
        layout(options.position, decodeURIComponent(url.hash.slice(1)));
        applySelection();
        wire();
        initialized = true;
        frame.hidden = false;
        emit('ready');
        report();
        observer = new ResizeObserver(() => {
          clearTimeout(resized);
          resized = setTimeout(() => {
            const previous = position;
            layout(previous, '');
            report();
          }, 60);
        });
        observer.observe(document.documentElement);
      } catch (_) { emit('error'); }
    });
    // Navigation to a different spine document is dispatched to ArkUI (race/position ownership).
    frame.src = url.href;
    document.body.append(frame);
    document.body.addEventListener('click', event => {
      if (initialized && options.fixed && event.target === document.body) emit('menu');
    });
  };
})();
