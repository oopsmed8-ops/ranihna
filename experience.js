/* Rani Hna — experience layer: store background slideshows + smart ads gallery ("TV" with thumbnails rail,
   full-screen detail and a searchable, paged "all ads" sheet that scales to thousands of ads).
   Reads the same data the storefront already loaded (state.sections / state.ads) — no new API logic. */
(function () {
  'use strict';
  var $ = function (s, r) { return (r || document).querySelector(s); };
  var $$ = function (s, r) { return Array.prototype.slice.call((r || document).querySelectorAll(s)); };
  var esc = function (v) { return String(v == null ? '' : v).replace(/[&<>"']/g, function (c) { return { '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c]; }); };
  var imgUrl = function (u) { return typeof window.normalizeImageUrl === 'function' ? window.normalizeImageUrl(u) : u; };
  var rtl = function () { return document.documentElement.dir === 'rtl'; };
  var reduced = matchMedia('(prefers-reduced-motion: reduce)').matches;
  var saver = function () { return document.documentElement.classList.contains('data-saver') || reduced; };
  var split = function (v) { var seen = {}; return String(v || '').split(/[\n,|]+/).map(function (x) { return x.trim(); }).filter(function (x) { if (!x || seen[x]) return false; seen[x] = 1; return true; }); };
  var CHEV = '<svg class="ico flip" viewBox="0 0 24 24" aria-hidden="true"><path d="M15 5l-7 7 7 7"/></svg>';
  var CHEV_R = '<svg class="ico flip" viewBox="0 0 24 24" aria-hidden="true"><path d="M9 5l7 7-7 7"/></svg>';
  var CLOSE = '<svg class="ico" viewBox="0 0 24 24" aria-hidden="true"><path d="M6 6l12 12M18 6L6 18"/></svg>';

  /* =============== slideshows (one shared ticker for every store card) =============== */
  var shows = [];
  var io = 'IntersectionObserver' in window ? new IntersectionObserver(function (es) {
    es.forEach(function (e) { var s = e.target._show; if (s) s.visible = e.isIntersecting; });
  }, { threshold: .2 }) : null;
  setInterval(function () {
    if (document.hidden || saver()) return;
    var now = Date.now();
    shows = shows.filter(function (s) { return s.el.isConnected; });
    shows.forEach(function (s) { if (s.visible && !s.hold && now >= s.next) go(s, (s.i + 1) % s.urls.length); });
  }, 600);

  function layer(s, i) {
    if (s.layers[i]) return s.layers[i];
    var d = document.createElement('span'); d.className = 'rh-slide'; d.dataset.i = i;
    var im = document.createElement('img'); im.alt = ''; im.decoding = 'async'; im.draggable = false;
    if (i > 0) im.loading = 'lazy';
    im.src = imgUrl(s.urls[i]); d.appendChild(im);
    s.stage.appendChild(d); s.layers[i] = d; return d;
  }
  function go(s, i, user) {
    if (i === s.i && s.layers[i]) return;
    layer(s, i);
    s.layers.forEach(function (l, k) { if (l) l.classList.toggle('on', k === i); });
    s.i = i; s.next = Date.now() + s.interval + (user ? 3500 : 0);
    if (s.dots) $$('.rh-dot', s.dots).forEach(function (d, k) { d.classList.toggle('on', k === i); });
    if (s.onChange) s.onChange(i, s);
    var n = (i + 1) % s.urls.length; if (!saver() && s.urls.length > 1) layer(s, n);
  }
  function mountShow(host, urls, opts) {
    opts = opts || {};
    if (!urls.length) return null;
    var stage = document.createElement('span'); stage.className = 'rh-slides';
    host.insertBefore(stage, host.firstChild);
    var s = { el: host, stage: stage, urls: urls, layers: [], i: -1, interval: opts.interval || (4600 + Math.floor(Math.random() * 1800)), next: Date.now() + 1500 + Math.floor(Math.random() * 2500), visible: !io, hold: false, onChange: opts.onChange };
    if (urls.length > 1) {
      var dots = document.createElement('span'); dots.className = 'rh-dots'; dots.setAttribute('aria-hidden', 'true');
      urls.slice(0, 8).forEach(function () { var d = document.createElement('i'); d.className = 'rh-dot'; dots.appendChild(d); });
      host.appendChild(dots); s.dots = dots;
    }
    host._show = s; if (io) io.observe(host);
    host.addEventListener('mouseenter', function () { s.hold = true; }); host.addEventListener('mouseleave', function () { s.hold = false; s.next = Date.now() + 1200; });
    go(s, 0); shows.push(s); return s;
  }
  function sectionOf(id) { return (window.rhSectionById && window.rhSectionById(id)) || null; }
  function mountCards() {
    $$('.store-card[data-store-open]:not([data-rh-s])').forEach(function (card) {
      card.setAttribute('data-rh-s', '1');
      var sec = sectionOf(card.getAttribute('data-store-open')); var cover = $('.store-card-cover', card);
      if (!sec || !cover) return;
      var urls = split(sec.background_url); if (!urls.length) return;
      $$('img.store-cover-img, .store-cover-fallback', cover).forEach(function (n) { n.remove(); });
      cover.classList.add('has-show'); mountShow(cover, urls);
    });
  }
  var heroShow = null;
  function mountHero() {
    var hero = $('.store-detail-hero:not([data-rh-s])'); if (!hero) return;
    var m = location.hash.match(/^#store\/(\d+)/); var sec = m && sectionOf(m[1]); if (!sec) return;
    var urls = split(sec.background_url); if (!urls.length) return;
    hero.setAttribute('data-rh-s', '1');
    var old = $('.store-detail-cover', hero); if (old) old.style.display = 'none';
    var thumbs = $$('.store-gallery button');
    heroShow = mountShow(hero, urls, { interval: 5600, onChange: function (i, sh) {
      thumbs.forEach(function (b, k) { b.classList.toggle('active', k === i); });
      var t = thumbs[i];
      if (t && sh.ready) { try { t.parentElement.scrollTo({ left: t.offsetLeft - t.parentElement.clientWidth / 2 + t.clientWidth / 2, behavior: 'smooth' }); } catch (e) { /* old browsers */ } }
      sh.ready = true;
    } });
    var nav = document.createElement('span'); nav.className = 'rh-hero-nav';
    nav.innerHTML = '<button type="button" data-d="-1" aria-label="السابق">' + CHEV + '</button><button type="button" data-d="1" aria-label="التالي">' + CHEV_R + '</button>';
    if (urls.length > 1) hero.appendChild(nav);
    nav.addEventListener('click', function (e) { var b = e.target.closest('button'); if (!b || !heroShow) return; var n = heroShow.urls.length; go(heroShow, (heroShow.i + Number(b.dataset.d) + n) % n, true); });
  }
  document.addEventListener('click', function (e) {          /* gallery thumbs drive the slideshow instead of swapping one <img> */
    var g = e.target.closest('[data-store-gallery]'); if (!g || !heroShow) return;
    var idx = $$('.store-gallery button').indexOf(g); if (idx < 0) return;
    e.stopPropagation(); go(heroShow, idx, true);
  }, true);

  /* =============== ads gallery =============== */
  var AD_MS = 6500;
  function ads() {
    var list = (typeof state !== 'undefined' && Array.isArray(state.ads) ? state.ads : []).filter(function (a) { return a && [1, true, '1', 'true', 'True'].indexOf(a.is_active) > -1; });
    return list;                                   /* keep the server's own ordering (priority) */
  }
  var A = {
    img: function (a) { return imgUrl(a.image_url || a.image || a.banner_url || ''); },
    title: function (a) { return a.title || a.name || 'عرض مميز'; },
    desc: function (a) { return a.description || a.content || ''; },
    link: function (a) { try { var u = new URL(String(a.link_url || '').trim(), location.origin); return /^https?:$/.test(u.protocol) ? u.href : ''; } catch (e) { return ''; } }
  };
  function track(kind, id) {
    id = Number(id); if (!(id > 0)) return;
    var key = 'rh_ad_' + kind + '_' + id;
    if (kind === 'view') { try { if (sessionStorage.getItem(key)) return; sessionStorage.setItem(key, '1'); } catch (e) { /* private mode */ } }
    try { fetch(((typeof state !== 'undefined' && state.server) || '') + '/api/ads/' + kind + '/' + id, { method: 'POST', headers: { 'Content-Type': 'application/json' }, body: '{}', keepalive: true }).catch(function () {}); } catch (e) { /* ignore */ }
  }
  function slideHtml(a) {
    var src = A.img(a), d = A.desc(a);
    return '<span class="tv-bg"' + (src ? ' style="background-image:url(\'' + esc(src) + '\')"' : '') + '></span>' +
      (src ? '<img class="tv-img" src="' + esc(src) + '" alt="' + esc(A.title(a)) + '" decoding="async">' : '<span class="tv-noimg">📣</span>') +
      '<span class="tv-shade"></span><span class="tv-info"><span class="tv-chip">إعلان</span><b class="tv-title">' + esc(A.title(a)) + '</b>' +
      (d ? '<span class="tv-desc">' + esc(d) + '</span>' : '') + '<span class="tv-cta">عرض التفاصيل ←</span></span>';
  }
  /* Blurred TV backgrounds are CSS images: resolve tunnel (ngrok) URLs through the bypass-header loader. */
  function fixBg(root) {
    if (!(window.RH_NET && window.RH_NET.resolveImage)) return;
    $$('.tv-bg', root).forEach(function (b) {
      var m = (b.getAttribute('style') || '').match(/url\('([^']+)'\)/); if (!m) return;
      window.RH_NET.resolveImage(m[1]).then(function (u) { if (u !== m[1]) b.style.backgroundImage = "url('" + u + "')"; }, function () {});
    });
  }
  function buildGallery(list) {
    var N = list.length, i = 0, timer = null, hold = false, seen = false, el = document.createElement('section');
    el.className = 'advertising-section tv-section'; el.setAttribute('data-rh-upgraded', '1'); el.setAttribute('aria-label', 'الإعلانات والعروض');
    el.innerHTML = '<div class="advertising-heading"><div><span class="section-overline">مساحة إعلانية</span><h2>عروض قد تهمك</h2></div><span class="ad-disclosure">محتوى إعلاني</span></div>' +
      '<div class="tv" aria-roledescription="carousel"><div class="tv-frame"><div class="tv-screen" tabindex="0" role="button" aria-label="اضغط لعرض الإعلان كاملاً">' +
      '<div class="tv-slides" aria-live="off"></div><div class="tv-counter"><i class="tv-led"></i><span class="tv-n">1</span> / ' + N + '</div>' +
      (N > 1 ? '<button type="button" class="tv-nav prev" aria-label="الإعلان السابق">' + CHEV + '</button><button type="button" class="tv-nav next" aria-label="الإعلان التالي">' + CHEV_R + '</button><div class="tv-progress"><span></span></div>' : '') +
      '</div><div class="tv-stand"></div></div>' + (N > 1 ? '<div class="tv-rail"><div class="tv-thumbs"></div><button type="button" class="tv-all">جميع الإعلانات (' + N + ')</button></div>' : '') + '</div>';
    var slides = $('.tv-slides', el), nEl = $('.tv-n', el), thumbs = $('.tv-thumbs', el), bar = $('.tv-progress span', el), cache = {};
    function make(k) {
      if (cache[k]) return cache[k];
      var s = document.createElement('article'); s.className = 'tv-slide'; s.innerHTML = slideHtml(list[k]);
      slides.appendChild(s); cache[k] = s; fixBg(s); return s;
    }
    function rail() {
      if (!thumbs) return;
      var W = Math.min(9, N), start = Math.max(0, Math.min(i - 4, N - W)), h = '';
      for (var k = start; k < start + W; k++) {
        var src = A.img(list[k]);
        h += '<button type="button" class="tv-thumb' + (k === i ? ' on' : '') + '" data-i="' + k + '" aria-label="' + esc(A.title(list[k])) + '">' + (src ? '<img loading="lazy" decoding="async" alt="" src="' + esc(src) + '">' : '<span>📣</span>') + '</button>';
      }
      thumbs.innerHTML = h;
    }
    function restartBar() { if (!bar) return; bar.style.animation = 'none'; void bar.offsetWidth; bar.style.animation = ''; bar.style.animationDuration = AD_MS + 'ms'; }
    function show(k, user) {
      k = (k + N) % N; make(k).classList.add('on');
      Object.keys(cache).forEach(function (j) { if (Number(j) !== k) cache[j].classList.remove('on'); });
      i = k; nEl.textContent = String(k + 1); rail(); restartBar();
      setTimeout(function () { Object.keys(cache).forEach(function (j) { j = Number(j); if (Math.abs(j - i) > 1 && !(i === 0 && j === N - 1) && !(i === N - 1 && j === 0) && cache[j]) { cache[j].remove(); delete cache[j]; } }); }, 900);
      if (N > 1) { var nx = A.img(list[(k + 1) % N]); if (nx && !saver()) { var p = new Image(); p.src = nx; } }
      clearTimeout(timer.v); var id = list[k].id;
      timer.v = setTimeout(function () { track('view', id); }, 1200);
      if (user) schedule(AD_MS + 3000); else schedule(AD_MS);
    }
    timer = { v: 0, a: 0 };
    function schedule(ms) {
      clearTimeout(timer.a); if (N < 2) return;
      timer.a = setTimeout(function () {
        if (!el.isConnected) return;
        if (hold || document.hidden || saver() || !seen || document.body.classList.contains('ad-open')) return schedule(1200);
        show(i + 1);
      }, ms);
    }
    el.classList.toggle('is-paused', saver());
    var sc = $('.tv-screen', el);
    el.addEventListener('mouseenter', function () { hold = true; el.classList.add('is-paused'); });
    el.addEventListener('mouseleave', function () { hold = false; el.classList.remove('is-paused'); });
    el.addEventListener('focusin', function () { hold = true; el.classList.add('is-paused'); });
    el.addEventListener('focusout', function () { hold = false; el.classList.remove('is-paused'); });
    if ('IntersectionObserver' in window) new IntersectionObserver(function (es) { seen = es[0].isIntersecting; }, { threshold: .35 }).observe(el); else seen = true;
    var x0 = null, moved = false;                                   /* swipe, direction-aware (RTL/LTR) */
    sc.addEventListener('pointerdown', function (e) { x0 = e.clientX; moved = false; hold = true; });
    sc.addEventListener('pointerup', function (e) {
      hold = false; if (x0 == null) return; var dx = e.clientX - x0; x0 = null;
      if (Math.abs(dx) > 44) { moved = true; var forward = rtl() ? dx > 0 : dx < 0; show(i + (forward ? 1 : -1), true); }
    });
    sc.addEventListener('pointercancel', function () { x0 = null; hold = false; });
    el.addEventListener('click', function (e) {
      var nav = e.target.closest('.tv-nav'); if (nav) { e.stopPropagation(); show(i + (nav.classList.contains('next') ? 1 : -1), true); return; }
      var th = e.target.closest('.tv-thumb'); if (th) { show(Number(th.dataset.i), true); return; }
      if (e.target.closest('.tv-all')) { openAll(list); return; }
      if (e.target.closest('.tv-screen') && !moved) openAd(list, i);
    });
    sc.addEventListener('keydown', function (e) {
      var f = rtl() ? -1 : 1;
      if (e.key === 'ArrowRight') { show(i + f, true); e.preventDefault(); } else if (e.key === 'ArrowLeft') { show(i - f, true); e.preventDefault(); }
      else if (e.key === 'Enter' || e.key === ' ') { openAd(list, i); e.preventDefault(); }
    });
    show(0); return el;
  }

  /* ---- overlays: full ad + "all ads" sheet ---- */
  var lastFocus = null;
  function lock(on) { document.body.classList.toggle('ad-open', on); }
  function closeOverlay(id) { var o = document.getElementById(id); if (o) { o.classList.add('out'); setTimeout(function () { o.remove(); if (!$('.ad-ov')) lock(false); if (lastFocus && lastFocus.focus) lastFocus.focus(); }, 220); } }
  function openAd(list, i) {
    lastFocus = document.activeElement; lock(true);
    var old = $('#adDetail'); if (old) old.remove();
    var o = document.createElement('div'); o.id = 'adDetail'; o.className = 'ad-ov'; o.setAttribute('role', 'dialog'); o.setAttribute('aria-modal', 'true');
    function paint() {
      var a = list[i], src = A.img(a), d = A.desc(a), link = A.link(a);
      track('view', a.id);
      o.innerHTML = '<div class="ad-ov-card"><button type="button" class="ad-x" aria-label="إغلاق">' + CLOSE + '</button>' +
        '<div class="ad-ov-media"><span class="tv-bg"' + (src ? ' style="background-image:url(\'' + esc(src) + '\')"' : '') + '></span>' + (src ? '<img src="' + esc(src) + '" alt="' + esc(A.title(a)) + '" decoding="async">' : '<span class="tv-noimg">📣</span>') + '</div>' +
        '<div class="ad-ov-body"><span class="tv-chip">إعلان</span><h2>' + esc(A.title(a)) + '</h2>' +
        '<p>' + (d ? esc(d).replace(/\n/g, '<br>') : 'اكتشف العرض من الجهة المعلنة.') + '</p>' +
        '<div class="ad-ov-actions">' + (link ? '<a class="btn primary ad-go" href="' + esc(link) + '" target="_blank" rel="noopener noreferrer sponsored" data-ad-click-id="' + esc(a.id) + '">زيارة الإعلان</a>' : '') + '</div>' +
        (list.length > 1 ? '<div class="ad-ov-nav"><button type="button" data-d="-1" aria-label="الإعلان السابق">' + CHEV + '</button><span>' + (i + 1) + ' / ' + list.length + '</span><button type="button" data-d="1" aria-label="الإعلان التالي">' + CHEV_R + '</button></div>' : '') + '</div></div>';
      fixBg(o); var x = $('.ad-x', o); if (x) x.focus({ preventScroll: true });
    }
    o.addEventListener('click', function (e) {
      if (e.target === o || e.target.closest('.ad-x')) return closeOverlay('adDetail');
      var b = e.target.closest('.ad-ov-nav button'); if (b) { i = (i + Number(b.dataset.d) + list.length) % list.length; paint(); }
    });
    o.addEventListener('keydown', function (e) { if (e.key === 'Escape') { e.stopPropagation(); closeOverlay('adDetail'); } else if (list.length > 1 && (e.key === 'ArrowRight' || e.key === 'ArrowLeft')) { var f = rtl() ? -1 : 1; i = (i + (e.key === 'ArrowRight' ? f : -f) + list.length) % list.length; paint(); } });
    document.body.appendChild(o); paint();
  }
  function openAll(all) {
    lastFocus = document.activeElement; lock(true);
    var old = $('#adAll'); if (old) old.remove();
    var o = document.createElement('div'); o.id = 'adAll'; o.className = 'ad-ov ad-sheet'; o.setAttribute('role', 'dialog'); o.setAttribute('aria-modal', 'true');
    o.innerHTML = '<div class="ad-sheet-card"><div class="ad-sheet-head"><h2>جميع الإعلانات</h2><span class="ad-count"></span><button type="button" class="ad-x" aria-label="إغلاق">' + CLOSE + '</button></div>' +
      '<input class="ad-search" type="search" placeholder="ابحث في الإعلانات..." aria-label="ابحث في الإعلانات..."><div class="ad-grid"></div><div class="ad-more"></div></div>';
    var grid = $('.ad-grid', o), count = $('.ad-count', o), more = $('.ad-more', o), list = all, shown = 0, PAGE = 24, obs = null;
    function card(a, k) {
      var s = A.img(a);
      return '<button type="button" class="ad-card" data-i="' + k + '"><span class="ad-card-img">' + (s ? '<img loading="lazy" decoding="async" alt="" src="' + esc(s) + '">' : '<span class="tv-noimg">📣</span>') + '</span><b>' + esc(A.title(a)) + '</b></button>';
    }
    function page() {
      var end = Math.min(list.length, shown + PAGE), h = '';
      for (var k = shown; k < end; k++) h += card(list[k], k);
      grid.insertAdjacentHTML('beforeend', h); shown = end;
      more.innerHTML = shown < list.length ? '<button type="button" class="btn ad-more-btn">عرض المزيد</button>' : (list.length ? '' : '<div class="empty-mini">لا توجد نتائج</div>');
    }
    function reset(q) {
      q = (q || '').trim().toLowerCase();
      list = q ? all.filter(function (a) { return (A.title(a) + ' ' + A.desc(a)).toLowerCase().indexOf(q) > -1; }) : all;
      grid.innerHTML = ''; shown = 0; count.textContent = list.length + ' إعلان'; page();
    }
    var t = 0; $('.ad-search', o).addEventListener('input', function (e) { clearTimeout(t); var v = e.target.value; t = setTimeout(function () { reset(v); }, 180); });
    o.addEventListener('click', function (e) {
      if (e.target === o || e.target.closest('.ad-x')) return closeOverlay('adAll');
      if (e.target.closest('.ad-more-btn')) return page();
      var c = e.target.closest('.ad-card'); if (c) openAd(list, Number(c.dataset.i));
    });
    o.addEventListener('keydown', function (e) { if (e.key === 'Escape' && !$('#adDetail')) closeOverlay('adAll'); });
    document.body.appendChild(o); reset('');
    if ('IntersectionObserver' in window) { obs = new IntersectionObserver(function (es) { if (es[0].isIntersecting && shown < list.length) page(); }, { root: $('.ad-sheet-card', o), rootMargin: '300px' }); obs.observe(more); }
  }

  function upgradeAds() {
    var old = $('.advertising-section:not([data-rh-upgraded])'); if (!old) return;
    var list = ads();
    if (!list.length) { old.remove(); return; }
    old.replaceWith(buildGallery(list));
  }

  /* =============== wiring =============== */
  function pass() { try { mountCards(); mountHero(); upgradeAds(); } catch (err) { if (window.console) console.error('[rh] experience', err); } }
  function init() { var v = $('#view'); if (!v) return; new MutationObserver(pass).observe(v, { childList: true, subtree: true }); pass(); }
  window.addEventListener('rh:net', function () { if (saver()) $$('.tv-section').forEach(function (s) { s.classList.add('is-paused'); }); });
  if (document.readyState === 'loading') document.addEventListener('DOMContentLoaded', init); else init();
})();
