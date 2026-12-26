/* Rani Hna — network & loading layer (loaded BEFORE app.js).
   1. Resilient GET: timeout + retry with back-off; POST is never retried (no duplicate orders).
   2. Stale-while-offline: catalogue responses are cached; when the server is unreachable the last good copy is served.
   3. Connection awareness: offline / slow / data-saver detection, banner, automatic refresh when back online.
   4. Images: smart retry, fade-in, shimmer while loading.
   5. Splash screen controller + route progress bar. */
(function () {
  'use strict';
  var root = document.documentElement;
  var origFetch = window.fetch.bind(window);
  var CACHEABLE = /^\/api\/(home\/sections\/(active|\d+\/products)|ads\/active|products\/\d+\/images|repair\/(services|limits)|settings\/public)/;
  var CACHE_KEY = 'rh_cache_v1:';
  var net = { online: navigator.onLine !== false, slow: false, saver: false, stale: false };
  var $ = function (s, r) { return (r || document).querySelector(s); };

  /* ---------------- connection state ---------------- */
  function readConnection() {
    var c = navigator.connection || navigator.mozConnection || navigator.webkitConnection;
    net.saver = !!(c && (c.saveData || /(^|-)2g$/.test(c.effectiveType || '')));
    apply();
  }
  function apply() {
    root.classList.toggle('data-saver', net.saver || net.slow || !net.online);
    root.dataset.net = !net.online ? 'offline' : (net.slow || net.saver) ? 'slow' : 'ok';
    window.dispatchEvent(new CustomEvent('rh:net', { detail: net }));
  }
  var barTimer;
  function bar(kind, text, action) {
    var el = $('#netBar');
    if (!el) { el = document.createElement('div'); el.id = 'netBar'; el.setAttribute('role', 'status'); el.setAttribute('aria-live', 'polite'); document.body.appendChild(el); }
    clearTimeout(barTimer);
    el.className = 'net-bar show ' + kind;
    el.innerHTML = '<span class="net-dot"></span><span class="net-text"></span>' + (action ? '<button type="button" class="net-btn"></button>' : '') + '<button type="button" class="net-x" aria-label="إغلاق">×</button>';
    el.querySelector('.net-text').textContent = text;
    if (action) { var b = el.querySelector('.net-btn'); b.textContent = action.label; b.onclick = action.run; }
    el.querySelector('.net-x').onclick = hideBar;
    if (kind === 'ok' || kind === 'info') barTimer = setTimeout(hideBar, 3200);
  }
  function hideBar() { var el = $('#netBar'); if (el) el.classList.remove('show'); }
  function routeRender() {
    var r = location.hash.slice(1) || 'home', m;
    if (!window.render) return;
    if ((m = r.match(/^store\/(\d+)$/))) window.render('store', { id: +m[1] });
    else if ((m = r.match(/^product\/(\d+)\/(\d+)$/))) window.render('product', { id: +m[1], sectionId: +m[2] });
    else window.render(r);
  }
  function refresh() {
    if (!window.rhLoadPublic) return location.reload();
    return window.rhLoadPublic().then(function () { net.stale = false; hideBar(); routeRender(); }).catch(function () {
      bar('warn', 'تعذر الاتصال بالخادم', { label: 'إعادة المحاولة', run: refresh });
    });
  }
  window.addEventListener('offline', function () { net.online = false; apply(); bar('warn', 'أنت غير متصل بالإنترنت. سنحدّث البيانات تلقائياً عند عودة الاتصال.'); });
  window.addEventListener('online', function () {
    net.online = true; apply(); bar('ok', 'عاد الاتصال بالإنترنت');
    if (net.stale || /(^|\s)net-failed/.test(root.className) || document.querySelector('#view .empty')) refresh();
    retryBrokenImages();
  });
  var conn = navigator.connection; if (conn && conn.addEventListener) conn.addEventListener('change', readConnection);
  readConnection();
  if (!net.online) bar('warn', 'أنت غير متصل بالإنترنت. سنحدّث البيانات تلقائياً عند عودة الاتصال.');

  /* ---------------- resilient fetch ---------------- */
  function apiUrl(input) {
    try { var u = new URL(typeof input === 'string' ? input : input.url, location.href); return /^\/api\//.test(u.pathname) ? u : null; } catch (e) { return null; }
  }
  function timed(input, init, ms) {
    var ctl = new AbortController(), t = setTimeout(function () { ctl.abort(); }, ms), ext = init && init.signal;
    if (ext) { if (ext.aborted) ctl.abort(); else ext.addEventListener('abort', function () { ctl.abort(); }); }
    var o = {}; for (var k in init) o[k] = init[k]; o.signal = ctl.signal;
    return origFetch(input, o).then(function (r) { clearTimeout(t); return r; }, function (e) { clearTimeout(t); throw e; });
  }
  function wait(ms) { return new Promise(function (r) { setTimeout(r, ms); }); }
  function readCache(key) { try { var v = JSON.parse(localStorage.getItem(CACHE_KEY + key) || 'null'); return v && v.b ? v : null; } catch (e) { return null; } }
  function writeCache(key, body) { try { if (body.length < 600000) localStorage.setItem(CACHE_KEY + key, JSON.stringify({ t: Date.now(), b: body })); } catch (e) { /* quota */ } }
  function cached(key) {
    var c = readCache(key); if (!c) return null;
    net.stale = true; root.classList.add('net-stale');
    bar('warn', 'تعرض نسخة محفوظة من البيانات لتعذّر الوصول إلى الخادم.', { label: 'إعادة المحاولة', run: refresh });
    return new Response(c.b, { status: 200, headers: { 'Content-Type': 'application/json', 'X-RH-Cache': 'stale' } });
  }
  function getWithRetry(input, init, u) {
    var key = u.pathname + u.search, canCache = CACHEABLE.test(u.pathname), tries = 0, max = 3;
    function attempt() {
      if (!net.online) { var c0 = canCache && cached(key); if (c0) return Promise.resolve(c0); }
      var started = Date.now();
      return timed(input, init, net.slow ? 15000 : 9000).then(function (res) {
        var took = Date.now() - started;
        if (took > 4500 && !net.slow) { net.slow = true; apply(); bar('info', 'اتصالك بطيء، فعّلنا وضع توفير البيانات.'); }
        if (res.status === 429) { bar('warn', 'طلبات كثيرة، يرجى الانتظار قليلاً ثم المحاولة.'); return res; }
        if (res.status >= 502 && res.status <= 504 && ++tries < max) return wait(500 * tries * tries).then(attempt);
        if (res.ok && canCache) { var cl = res.clone(); cl.text().then(function (b) { writeCache(key, b); if (net.stale) { net.stale = false; root.classList.remove('net-stale'); hideBar(); } }).catch(function () {}); }
        if (!res.ok && canCache && res.status >= 500) { var c1 = cached(key); if (c1) return c1; }
        return res;
      }, function (err) {
        if (err && err.name === 'AbortError' && init && init.signal && init.signal.aborted) throw err;
        if (++tries < max && net.online) return wait(600 * tries * tries).then(attempt);
        /* Same as the mobile app: when the server stops answering, look up the CURRENT address in config.json. */
        if (window.RH_SERVER && net.online && !(init && init.__rd)) {
          var old = window.RH_SERVER.base;
          return window.RH_SERVER.rediscover().then(function (changed) {
            var nu = changed && typeof input === 'string' && input.indexOf(old) === 0 ? window.RH_SERVER.base + input.slice(old.length) : '';
            if (nu) { bar('info', 'تم تحديث عنوان الخادم تلقائياً'); var i2 = {}; for (var k in init) i2[k] = init[k]; i2.__rd = 1; return getWithRetry(nu, i2, new URL(nu, location.href)); }
            var c1 = canCache && cached(key); if (c1) return c1;
            root.classList.add('net-failed'); throw err;
          });
        }
        var c = canCache && cached(key); if (c) return c;
        root.classList.add('net-failed'); throw err;
      });
    }
    return attempt().then(function (r) { root.classList.remove('net-failed'); return r; });
  }
  /* ngrok's free tunnel answers browsers with an HTML warning page unless this header is present. */
  function withHdr(init) {
    var h = new Headers(init.headers || {}); if (!h.has('ngrok-skip-browser-warning')) h.set('ngrok-skip-browser-warning', 'true');
    var o = {}; for (var k in init) o[k] = init[k]; o.headers = h; return o;
  }
  window.fetch = function (input, init) {
    init = init || {};
    var u = apiUrl(input);
    if (u && typeof input === 'string') init = withHdr(init);
    if (!u || init.keepalive) return origFetch(input, init);
    var method = String(init.method || (input && input.method) || 'GET').toUpperCase();
    if (method !== 'GET') return timed(input, init, 25000).then(function (r) { if (r.status === 429) bar('warn', 'طلبات كثيرة، يرجى الانتظار قليلاً ثم المحاولة.'); return r; });
    return getWithRetry(input, init, u);
  };

  /* ---------------- images ---------------- */
  var NGROK = /\.ngrok(-free)?\.(dev|app|io)$/i, blobs = {}, blobOrder = [], inflight = 0, waiting = [];
  function isNgrok(src) { try { return NGROK.test(new URL(src, location.href).hostname); } catch (e) { return false; } }
  /* <img> tags cannot send the bypass header, so ngrok images are fetched explicitly and shown via a blob: URL. */
  function resolveImage(src) {
    if (!src || !isNgrok(src) || src.indexOf('blob:') === 0) return Promise.resolve(src);
    if (blobs[src]) return Promise.resolve(blobs[src]);
    return new Promise(function (resolve, reject) {
      function run() {
        inflight++;
        origFetch(src, { mode: 'cors', headers: { 'ngrok-skip-browser-warning': 'true' } }).then(function (r) {
          if (!r.ok || !/^image\//i.test(r.headers.get('content-type') || '')) throw new Error('not an image');
          return r.blob();
        }).then(function (b) {
          var o = URL.createObjectURL(b); blobs[src] = o; blobOrder.push(src);
          if (blobOrder.length > 120) { var old = blobOrder.shift(); URL.revokeObjectURL(blobs[old]); delete blobs[old]; }
          resolve(o);
        }, reject).then(function () { inflight--; var n = waiting.shift(); if (n) n(); });
      }
      if (inflight < 4) run(); else waiting.push(run);
    });
  }
  function bust(src) { return src + (src.indexOf('?') < 0 ? '?' : '&') + 'rh=' + Date.now().toString(36); }
  function retryBrokenImages() {
    document.querySelectorAll('img[data-rh-failed]').forEach(function (im) { im.removeAttribute('data-rh-failed'); var p = im.parentElement; if (p) p.classList.remove('img-failed'); im.style.display = ''; im.src = bust(im.getAttribute('src')); });
  }
  document.addEventListener('error', function (e) {
    var im = e.target; if (!im || im.tagName !== 'IMG') return;
    im.removeAttribute('data-rh-pending');
    var cur = im.getAttribute('src') || '';
    if (isNgrok(cur) && !im.dataset.rhBlob) {           /* ngrok warning page instead of an image -> fetch it with the bypass header */
      e.stopImmediatePropagation(); im.dataset.rhBlob = '1';
      resolveImage(cur).then(function (o) { if (im.isConnected) im.src = o; }, function () { giveUp(im); });
      return;
    }
    if (!im.dataset.rhRetry && im.getAttribute('src')) {
      e.stopImmediatePropagation();               /* skip the inline "hide image" handler on the first failure */
      im.dataset.rhRetry = '1';
      setTimeout(function () { if (im.isConnected) im.src = bust(im.getAttribute('src')); }, net.online ? 1400 : 60000);
      return;
    }
    giveUp(im);
  }, true);
  function giveUp(im) {                                 /* replaces the old inline onerror handlers (kept CSP-friendly) */
    im.setAttribute('data-rh-failed', '1'); im.style.display = 'none';
    var p = im.parentElement; if (p) { p.classList.add('img-failed'); if (p.classList.contains('product-image')) p.classList.add('image-missing'); }
  }
  document.addEventListener('load', function (e) { var im = e.target; if (im && im.tagName === 'IMG') { im.removeAttribute('data-rh-pending'); im.classList.add('is-loaded'); } }, true);
  function markPending(scope) {
    (scope.querySelectorAll ? scope.querySelectorAll('img') : []).forEach(function (im) {
      if (!im.complete && !im.classList.contains('is-loaded') && !im.closest('#splash')) im.setAttribute('data-rh-pending', '1');
    });
    if (scope.tagName === 'IMG' && !scope.complete) scope.setAttribute('data-rh-pending', '1');
  }
  setInterval(function () { document.querySelectorAll('img[data-rh-pending]').forEach(function (im) { if (im.complete) im.removeAttribute('data-rh-pending'); }); }, 2500);

  /* ---------------- splash + loading states ---------------- */
  var t0 = (window.performance && performance.now) ? performance.now() : 0;
  var splash, hidden = false, msgTimer, msgs = ['جارٍ تجهيز تجربتك…', 'جارٍ البحث عن الخادم…', 'نجلب المتاجر والعروض…', 'لحظات ونبدأ…'];
  function skeleton() {
    var r = location.hash.slice(1) || 'home';
    var card = '<div class="sk-card"><div class="sk sk-img"></div><div class="sk sk-line"></div><div class="sk sk-line short"></div></div>';
    var cards = new Array(6 + 1).join(card);
    return (r === 'home' ? '<div class="sk sk-hero"></div><div class="sk sk-title"></div>' : '<div class="sk sk-title"></div>') + '<div class="sk-grid">' + cards + '</div>';
  }
  function paintSkeleton() { var l = $('#view .loading'); if (l && !l.dataset.sk) { l.dataset.sk = '1'; l.classList.add('skel'); l.setAttribute('aria-busy', 'true'); l.innerHTML = skeleton(); } }
  function viewReady() { var v = $('#view'); return !!v && !v.querySelector('.loading') && v.children.length > 0; }
  function hideSplash(ok) {
    if (hidden || !splash) return;
    var wait = Math.max(0, 1100 - ((performance.now ? performance.now() : 0) - t0));
    hidden = true;
    var done = function () {
      clearInterval(msgTimer);
      splash.classList.add('done'); document.body.classList.remove('is-booting'); document.body.classList.add('is-ready');
      setTimeout(function () { if (splash && splash.parentNode) splash.parentNode.removeChild(splash); }, 700);
    };
    if (ok === false) { hidden = false; showSplashFail(); return; }
    var fonts = document.fonts && document.fonts.ready ? Promise.race([document.fonts.ready, new Promise(function (r) { setTimeout(r, 1200); })]) : Promise.resolve();
    fonts.then(function () { setTimeout(done, wait); });
  }
  function showSplashFail() {
    if (!splash) return;
    splash.classList.add('failed');
    var f = splash.querySelector('.sp-fail'); if (f) f.hidden = false;
  }
  function initSplash() {
    splash = $('#splash'); paintSkeleton();
    if (!splash) return;
    var i = 0, m = $('#spMsg');
    msgTimer = setInterval(function () { if (m) { m.classList.remove('in'); void m.offsetWidth; m.textContent = msgs[++i % msgs.length]; m.classList.add('in'); } }, 1700);
    var retry = $('#spRetry'); if (retry) retry.onclick = function () { location.reload(); };
    var cont = $('#spContinue'); if (cont) cont.onclick = function () { hidden = false; hideSplash(true); };
    window.addEventListener('rh:data-ready', function (e) { hideSplash(e.detail && e.detail.ok === false ? false : true); });
    var v = $('#view');
    if (v) new MutationObserver(function () { paintSkeleton(); if (!hidden && viewReady()) hideSplash(true); }).observe(v, { childList: true });
    setTimeout(function () { if (!hidden) { if (viewReady()) hideSplash(true); else showSplashFail(); } }, 14000);
  }
  /* thin progress bar for later navigations */
  function watchRouteProgress() {
    var v = $('#view'); if (!v) return;
    new MutationObserver(function () { document.body.classList.toggle('is-loading', !!v.querySelector('.loading') && !!document.body.classList.contains('is-ready')); }).observe(v, { childList: true });
  }
  function boot() {
    document.body.classList.add('is-booting'); initSplash(); watchRouteProgress();
    markPending(document.body);
    new MutationObserver(function (recs) { recs.forEach(function (r) { r.addedNodes.forEach(function (n) { if (n.nodeType === 1) markPending(n); }); }); }).observe(document.body, { childList: true, subtree: true });
  }
  /* offline shell + image cache (needs HTTPS or localhost; silently skipped otherwise) */
  if ('serviceWorker' in navigator && (location.protocol === 'https:' || /^(localhost|127\.0\.0\.1)$/.test(location.hostname))) {
    window.addEventListener('load', function () { navigator.serviceWorker.register('./sw.js').catch(function () {}); });
  }
  window.RH_NET = { state: net, refresh: refresh, resolveImage: resolveImage };
  if (document.readyState === 'loading') document.addEventListener('DOMContentLoaded', boot); else boot();
})();
