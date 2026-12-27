/* Rani Hna — connection diagnostics. Open  #diag  on the website. It tests the same path the site uses
   (config.json -> server address -> /healthz -> stores) and says which step fails and why. */
(function () {
  'use strict';
  var W = window;
  function q(s, r) { return (r || document).querySelector(s); }
  function E(s) { return String(s == null ? '' : s).replace(/[&<>"']/g, function (c) { return ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' })[c]; }); }
  async function probe(url, headers) {
    var t = Date.now(), ctl = new AbortController(), timer = setTimeout(function () { ctl.abort(); }, 12000);
    try {
      var r = await fetch(url, { headers: headers || { 'Accept': 'application/json', 'ngrok-skip-browser-warning': 'true' }, signal: ctl.signal });
      var txt = ''; try { txt = await r.text(); } catch (e) { /* ignore */ }
      return { ok: r.ok, status: r.status, ms: Date.now() - t, text: txt };
    } catch (e) { return { ok: false, status: 0, ms: Date.now() - t, err: e && e.name === 'AbortError' ? 'timeout (12s)' : (e && e.message) || 'network error' }; }
    finally { clearTimeout(timer); }
  }
  async function reachable(url) { try { await fetch(url, { mode: 'no-cors', cache: 'no-store' }); return true; } catch (e) { return false; } }
  function row(s, label, value) { return '<div class="rh-drow" data-s="' + s + '"><b>' + E(label) + '</b><span>' + E(value) + '</span></div>'; }

  async function run(box) {
    var rows = [], verdict = '', vs = 'ok', cfg = W.RH_CONFIG || {};
    var base = String(W.RH_API_BASE || (W.RH_SERVER && W.RH_SERVER.base) || '').replace(/\/$/, '');
    rows.push(row('ok', 'عنوان الموقع (Origin)', location.origin));
    rows.push(row(base ? 'ok' : 'bad', 'عنوان الخادم المستخدم', base ? base + (W.RH_SERVER && W.RH_SERVER.source ? '  (' + W.RH_SERVER.source + ')' : '') : 'غير محدد'));

    var c = await probe((cfg.CONFIG_URL || '') + ((cfg.CONFIG_URL || '').indexOf('?') < 0 ? '?' : '&') + 't=' + Date.now(), { 'Accept': 'application/json' });
    var cfgUrl = '';
    if (c.ok) { try { cfgUrl = JSON.parse(c.text).server_url || ''; } catch (e) { cfgUrl = ''; } }
    rows.push(row(c.ok && cfgUrl ? 'ok' : 'bad', 'ملف config.json على GitHub', c.ok ? (cfgUrl || 'لا يحتوي server_url') : 'فشل: ' + (c.err || 'HTTP ' + c.status)));
    if (cfgUrl && base && cfgUrl.replace(/\/$/, '') !== base) rows.push(row('warn', 'تنبيه', 'عنوان config.json (' + cfgUrl + ') يختلف عن المستخدم حالياً. أعد الاكتشاف من الزر أدناه.'));

    if (!base) { verdict = 'لم يُحدَّد عنوان الخادم. تحقق من config.json (server_url) على GitHub.'; vs = 'bad'; }
    else {
      var h = await probe(base + '/healthz');
      var up = h.ok;
      rows.push(row(up ? 'ok' : 'bad', 'اختبار /healthz', up ? 'يعمل (' + h.ms + ' ms)' : 'فشل: ' + (h.err || 'HTTP ' + h.status)));
      if (!up) {
        var reach = h.status === 0 ? await reachable(base + '/healthz') : true;
        rows.push(row('bad', 'السبب المرجّح', h.status === 0 ? (reach ? 'الخادم يعمل لكن المتصفح يحجب الطلب (CORS)' : 'الخادم أو النفق (ngrok) غير شغّال أو العنوان خاطئ') : 'الخادم رد بخطأ HTTP ' + h.status));
        vs = 'bad';
        verdict = h.status === 0 && reach
          ? 'الخادم يعمل لكنه لا يسمح لهذا الموقع. أضف السطر  ' + location.origin + '  إلى ملف web_origins.txt في مجلد الخادم ثم أعد تشغيل الخادم.'
          : (h.status === 0 ? 'تعذر الوصول إلى الخادم. شغّل الخادم على جهازك وتأكد أن ngrok يعمل بالمنفذ نفسه، وأن عنوانه في config.json هو الحالي.'
                            : 'الخادم يرد بخطأ (' + h.status + '). افتح ' + base + '/healthz في المتصفح للتأكد.');
      } else {
        var s = await probe(base + '/api/home/sections/active'), n = -1;
        if (s.ok) { try { var j = JSON.parse(s.text); n = (j.sections || j.data || []).length; } catch (e) { n = -1; } }
        rows.push(row(s.ok && n > 0 ? 'ok' : (s.ok ? 'warn' : 'bad'), 'جلب المتاجر', s.ok ? (n >= 0 ? n + ' متجر مفعّل' : 'استجابة غير مفهومة') : 'فشل: ' + (s.err || 'HTTP ' + s.status)));
        if (!s.ok) { vs = 'bad'; verdict = 'الخادم يعمل لكن جلب المتاجر فشل (' + (s.err || 'HTTP ' + s.status) + ').'; }
        else if (n === 0) { vs = 'warn'; verdict = 'الاتصال سليم، لكن لا توجد متاجر مفعّلة. فعّل المتاجر من لوحة الإدارة.'; }
        else { verdict = 'الاتصال بالخادم سليم والمتاجر تصل. إن بقيت الصفحة فارغة فاضغط «مسح كاش الموقع» ثم أعد التحميل.'; }
      }
    }
    var regs = 0; try { regs = (await navigator.serviceWorker.getRegistrations()).length; } catch (e) { regs = 0; }
    rows.push(row('ok', 'كاش الموقع (Service Worker)', regs ? 'مفعّل (' + regs + ')' : 'غير مفعّل'));
    var log = (W.RH_SERVER && W.RH_SERVER.log) || [];
    if (log.length) rows.push(row('ok', 'سجل الاكتشاف', log.slice(-6).join('  |  ')));
    box.innerHTML = '<div class="rh-verdict" data-s="' + (vs === 'warn' ? '' : vs) + '" role="status">' + E(verdict) + '</div><div>' + rows.join('') + '</div>';
  }

  function shell() {
    return '<div class="rh-diag"><section class="rh-pcard"><h1>تشخيص الاتصال بالخادم</h1><p class="rh-session">يختبر نفس مسار الموقع: config.json، ثم الخادم، ثم المتاجر.</p>' +
      '<div class="rh-actions"><button class="btn gold" type="button" data-d="run">إعادة الفحص</button><button class="btn" type="button" data-d="rediscover">إعادة اكتشاف الخادم</button><button class="btn" type="button" data-d="clear">مسح كاش الموقع</button></div></section>' +
      '<section class="rh-pcard" data-d-out><p class="rh-session">جارٍ الفحص...</p></section></div>';
  }
  function mount() {
    var v = q('#view'); if (location.hash !== '#diag' || !v || q('.rh-diag', v)) return;
    v.innerHTML = shell();
    var out = q('[data-d-out]', v);
    function go() { out.innerHTML = '<p class="rh-session">جارٍ الفحص...</p>'; run(out); }
    q('[data-d=run]', v).addEventListener('click', go);
    q('[data-d=rediscover]', v).addEventListener('click', function () { try { localStorage.removeItem('rh_server'); } catch (e) { /* ignore */ } location.reload(); });
    q('[data-d=clear]', v).addEventListener('click', async function () {
      try { (await navigator.serviceWorker.getRegistrations()).forEach(function (r) { r.unregister(); }); } catch (e) { /* ignore */ }
      try { (await caches.keys()).forEach(function (k) { caches.delete(k); }); } catch (e) { /* ignore */ }
      try { localStorage.removeItem('rh_server'); } catch (e) { /* ignore */ }
      location.reload();
    });
    go();
  }
  /* visible notice when the server cannot be reached, instead of a silently empty page */
  function netBar(show) {
    var old = document.getElementById('rhNetBar'); if (old) old.remove();
    if (!show || location.hash === '#diag') return;
    var el = document.createElement('div'); el.id = 'rhNetBar'; el.className = 'rh-netbar'; el.setAttribute('role', 'alert');
    el.innerHTML = '<span>تعذر الاتصال بالخادم، لذلك لا تظهر المتاجر والإعلانات الآن.</span><div><button type="button" data-n="retry">إعادة المحاولة</button><button type="button" data-n="diag">تشخيص المشكلة</button><button type="button" data-n="x" aria-label="إغلاق">×</button></div>';
    el.addEventListener('click', function (e) {
      var n = e.target && e.target.getAttribute && e.target.getAttribute('data-n');
      if (n === 'retry') { try { localStorage.removeItem('rh_server'); } catch (x) { /* ignore */ } location.reload(); }
      else if (n === 'diag') { el.remove(); location.hash = '#diag'; setTimeout(mount, 250); }
      else if (n === 'x') el.remove();
    });
    document.body.appendChild(el);
  }
  W.addEventListener('rh:data-ready', function (e) { netBar(!!(e.detail && e.detail.ok === false)); });
  var sd = document.getElementById('spDiag');
  if (sd) sd.addEventListener('click', function () { var c = document.getElementById('spContinue'); if (c) c.click(); location.hash = '#diag'; setTimeout(mount, 300); });
  var view = document.getElementById('view');
  if (view && W.MutationObserver) new MutationObserver(mount).observe(view, { childList: true });
  W.addEventListener('hashchange', function () { setTimeout(mount, 200); });
  setTimeout(mount, 1500);
})();
