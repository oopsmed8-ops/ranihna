/* Rani Hna web — server discovery, identical to the mobile app (ServerConfig.init):
     1. use the address cached on this device if /healthz answers;
     2. otherwise read the CURRENT address from the shared config.json on GitHub ("server_url"), cache it, test it;
     3. otherwise fall back to API_BASE below, then to this page's own origin (site served by the API itself).
   So when your ngrok address changes you only edit config.json on GitHub — the app and the website both follow it.
   No secrets here. */
window.RH_CONFIG = {
  API_BASE: '',
  CONFIG_URL: 'https://raw.githubusercontent.com/Med0112/www/main/config.json',
  ALLOWED_API_HOSTS: [],         // extra hostnames accepted from config.json (tunnel hosts *.ngrok-* are always accepted)
  /* Mobile-app download links (github.com only). `latest/download/<file>` always points to the newest release,
     so you never edit this when you publish a new version, as long as the APK file name stays Rani_Hna.apk (a universal APK that installs on every Android phone). */
  APP_DOWNLOAD: {
    apk: 'https://github.com/oopsmed8-ops/ranihna-app/releases/latest/download/Rani_Hna.apk',
    release: 'https://github.com/oopsmed8-ops/ranihna-app/releases/latest'
  }
};
(function () {
  'use strict';
  var KEY = 'rh_server', NGROK = /\.ngrok(-free)?\.(dev|app|io)$/i, LOCAL = /^(localhost|127\.0\.0\.1|\[::1\]|192\.168\.\d+\.\d+|10\.\d+\.\d+\.\d+)$/;
  var cfg = window.RH_CONFIG;

  function clean(v) {                                   // -> "https://host[:port]" or ''
    try {
      var u = new URL(String(v || '').trim());
      if (u.protocol !== 'https:' && !(u.protocol === 'http:' && LOCAL.test(u.hostname))) return '';
      if (u.username || u.password) return '';
      return u.origin;
    } catch (e) { return ''; }
  }
  function hostAllowed(origin) {                        // a remote config file may only point to tunnels / known hosts
    try {
      var h = new URL(origin).hostname, api = clean(cfg.API_BASE);
      return NGROK.test(h) || LOCAL.test(h) || (api && new URL(api).hostname === h) || (cfg.ALLOWED_API_HOSTS || []).indexOf(h) > -1 || origin === location.origin;
    } catch (e) { return false; }
  }
  /* `plain` = no custom headers. config.json lives on raw.githubusercontent.com, which cannot answer a CORS preflight
     for a custom header (ngrok-skip-browser-warning) — sending it there makes the browser block the request. */
  function timed(url, ms, plain) {
    var ctl = new AbortController(), t = setTimeout(function () { ctl.abort(); }, ms);
    var hdr = { 'Accept': 'application/json' }; if (!plain) hdr['ngrok-skip-browser-warning'] = 'true';
    return fetch(url, { headers: hdr, cache: 'no-store', signal: ctl.signal })
      .then(function (r) { clearTimeout(t); return r; }, function (e) { clearTimeout(t); throw e; });
  }
  function healthy(base) {                              // mirrors ServerConfig.testConnection()
    return timed(base + '/healthz', 5000).then(function (r) { return r.ok ? r.json() : null; })
      .then(function (j) { return !!j && (j.status === 'ok' || j.success === true); }).catch(function () { return false; });
  }
  function fromRemoteConfig() {                         // mirrors ServerConfig.fetchFromGithub()
    if (!cfg.CONFIG_URL) return Promise.resolve('');
    return timed(cfg.CONFIG_URL + (cfg.CONFIG_URL.indexOf('?') < 0 ? '?' : '&') + 't=' + Date.now(), 6000, true)
      .then(function (r) { if (!r.ok) { log('config.json HTTP ' + r.status); return null; } return r.json(); })
      .then(function (j) {
        var u = clean(j && j.server_url);
        if (!u) { log('config.json has no valid https server_url'); return ''; }
        if (!hostAllowed(u)) { log('server_url host not allowed: ' + u); return ''; }
        log('config.json -> ' + u); return u;
      })
      .catch(function (e) { log('config.json fetch failed: ' + (e && e.message)); return ''; });
  }
  var LOG = [];
  function log(m) { LOG.push(m); try { console.info('[RH server] ' + m); } catch (e) { /* ignore */ } }
  var cached = ''; try { cached = clean(localStorage.getItem(KEY)); } catch (e) { /* private mode */ }
  var S = window.RH_SERVER = { base: '', source: '', prev: '', ready: null, lastTry: 0, log: LOG };
  function apply(url, source) {
    if (S.base && S.base !== url) S.prev = S.base;
    S.base = url; S.source = source;
    window.RH_API_BASE = url; window.RH_API_CROSS_ORIGIN = url !== location.origin;
    try { localStorage.setItem(KEY, url); } catch (e) { /* ignore */ }
    if (typeof state !== 'undefined') state.server = url;
    window.dispatchEvent(new CustomEvent('rh:server', { detail: { base: url, source: source } }));
  }
  window.RH_API_BASE = cached || clean(cfg.API_BASE) || location.origin;     // synchronous first guess
  S.base = window.RH_API_BASE;

  async function discover(skipCache) {
    var apiBase = clean(cfg.API_BASE);
    if (!skipCache && cached) { var okc = await healthy(cached); log('cached ' + cached + (okc ? ' OK' : ' not answering (server down, tunnel changed, or CORS)')); if (okc) return apply(cached, 'cache'), true; }
    if (!apiBase && await healthy(location.origin)) return apply(location.origin, 'same-origin'), true;   // served by the API itself
    var remote = await fromRemoteConfig();
    if (remote) { apply(remote, 'config'); return true; }                      // saved even before testing, like the app
    if (apiBase) { var oka = await healthy(apiBase); log('API_BASE ' + apiBase + (oka ? ' OK' : ' not answering')); if (oka) return apply(apiBase, 'api-base'), true; }
    if (skipCache && cached && await healthy(cached)) return apply(cached, 'cache'), true;
    return false;
  }
  S.ready = discover(false).then(function (ok) { if (!ok && !S.source) { S.source = 'fallback'; } return ok; }).catch(function () { return false; });
  /* Called by the network layer when the current server stops answering; true when the address changed. */
  S.rediscover = function () {
    var now = Date.now(); if (now - S.lastTry < 20000) return Promise.resolve(false);
    S.lastTry = now; var before = S.base;
    return discover(true).then(function () { return S.base !== before; }).catch(function () { return false; });
  };
})();
