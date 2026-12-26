/* Rani Hna service worker — offline shell + smart image cache. Never touches /api/ (handled by net.js). */
const VERSION = 'rh-v4-6';
const SHELL = 'rh-shell-' + VERSION, IMG = 'rh-img-v1', MAX_IMG = 160;
const SHELL_FILES = ['./', './styles.css', './brand-refresh.css', './home-premium.css', './layout-guard.css', './ui-v4.css', './experience.css', './download.css', './download.js', './auth.css', './auth.js', './cards.css', './cards.js', './diag.js',
  './net.js', './app.js', './storefront.js', './experience.js', './i18n.js', './ui.js', './theme-ui.js', './assets/rani-hna-logo.png'];

self.addEventListener('install', e => {
  e.waitUntil(caches.open(SHELL).then(c => Promise.all(SHELL_FILES.map(u => c.add(new Request(u, { cache: 'reload' })).catch(() => {})))).then(() => self.skipWaiting()));
});
self.addEventListener('activate', e => {
  e.waitUntil(caches.keys().then(keys => Promise.all(keys.filter(k => k.startsWith('rh-shell-') && k !== SHELL).map(k => caches.delete(k)))).then(() => self.clients.claim()));
});

function networkFirst(req, ms) {
  return new Promise(resolve => {
    let settled = false;
    const fallback = () => caches.match(req, { ignoreSearch: true }).then(r => r || caches.match('./')).then(r => { if (!settled) { settled = true; resolve(r || Response.error()); } });
    const timer = setTimeout(fallback, ms);
    fetch(req).then(res => {
      clearTimeout(timer);
      if (res && res.ok) { const copy = res.clone(); caches.open(SHELL).then(c => c.put(req, copy)); }
      if (!settled) { settled = true; resolve(res); }
    }).catch(() => { clearTimeout(timer); fallback(); });
  });
}
async function trim(cache) {
  const keys = await cache.keys();
  if (keys.length > MAX_IMG) await Promise.all(keys.slice(0, keys.length - MAX_IMG).map(k => cache.delete(k)));
}
const NGROK = /\.ngrok(-free)?\.(dev|app|io)$/i;
function imageCacheFirst(req) {
  const url = new URL(req.url);
  /* Cross-origin tunnel images: ask with CORS + the bypass header, cache only real images (never the HTML warning page). */
  const upstream = () => NGROK.test(url.hostname)
    ? fetch(new Request(req.url, { mode: 'cors', headers: { 'ngrok-skip-browser-warning': 'true' } }))
    : fetch(req);
  return caches.open(IMG).then(cache => cache.match(req).then(hit => {
    const net = upstream().then(res => {
      const isImage = /^image\//i.test(res.headers.get('content-type') || '');
      if (res && res.ok && res.type !== 'opaque' && isImage) cache.put(req, res.clone()).then(() => trim(cache));
      return res;
    });
    return hit || net;
  }));
}
self.addEventListener('fetch', e => {
  const req = e.request;
  if (req.method !== 'GET') return;
  const url = new URL(req.url);
  if (url.pathname.startsWith('/api/') && !/^\/api\/(uploads|files|img)/.test(url.pathname)) return;
  if (req.mode === 'navigate' || (url.origin === location.origin && (url.pathname === '/' || /\.(js|css|html|json|woff2?)$/i.test(url.pathname)))) {
    e.respondWith(networkFirst(req, 3500)); return;
  }
  if (req.destination === 'image' || /\/(uploads|media)\//.test(url.pathname) || /\.(png|jpe?g|webp|gif|avif|svg)(\?|$)/i.test(url.pathname)) e.respondWith(imageCacheFirst(req));
});
