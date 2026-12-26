/* Rani Hna — authentication & session layer for the website.
   Loaded AFTER app.js / storefront.js. It replaces: api, saveUser, logout, requireLogin, updateHeader,
   login (page), profile (page) and saveProfile with versions that
     - always talk to the live server address (waits for server discovery, like the mobile app),
     - keep a real, expiring session (token + minimal user), never a "user without token",
     - follow the server's signup rules (/api/settings/public) and rate limits,
     - return the visitor to the page they asked for after signing in,
     - sync sign-out between tabs and expire sessions automatically. */
(function () {
  'use strict';

  var W = window;
  var TOKEN_KEY = 'rh_token', USER_KEY = 'rh_user', RETURN_KEY = 'rh_return', REMEMBER_KEY = 'rh_remember';
  var USER_FIELDS = ['id', 'name', 'phone', 'email', 'address', 'bio', 'company', 'company_code', 'account_type',
    'role', 'avatar_url', 'is_verified', 'profession', 'workplace'];
  var TYPE_LABELS = { employee: 'موظف', student: 'طالب', freelancer: 'عامل حر', other: 'أخرى', customer: 'عميل', company: 'شركة' };
  var DEFAULT_CFG = {
    name_limits: { min: 3, max: 50 },
    phone_config: { pattern: '^(0[567][0-9]{8}|\\+213[567][0-9]{8}|213[567][0-9]{8}|00213[567][0-9]{8})$', hint: 'مثال: 0550000000', example: '0550000000' },
    password_config: { min: 6, max: 32, require_digit: false, require_letter: false, require_special: false },
    account_types: ['employee', 'student', 'freelancer', 'other'],
    registration_allowed: true
  };
  var cfgState = { value: DEFAULT_CFG, loaded: false, promise: null };

  /* ---------------- small helpers ---------------- */
  function q(s, r) { return (r || document).querySelector(s); }
  function qa(s, r) { return Array.prototype.slice.call((r || document).querySelectorAll(s)); }
  function E(s) { return String(s == null ? '' : s).replace(/[&<>"']/g, function (c) { return ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' })[c]; }); }
  function ls() { try { return W.localStorage; } catch (e) { return null; } }
  function ss() { try { return W.sessionStorage; } catch (e) { return null; } }
  function rd(store, k) { try { return (store && store.getItem(k)) || ''; } catch (e) { return ''; } }
  function wr(store, k, v) { try { if (store) store.setItem(k, v); return true; } catch (e) { return false; } }
  function rm(store, k) { try { if (store) store.removeItem(k); } catch (e) { /* ignore */ } }
  function say(msg) { if (typeof toast === 'function') toast(msg); }
  function lang() { var l = rd(ls(), 'rh_language'); return l === 'en' || l === 'fr' ? l : 'ar'; }
  function tr(ar, en, fr) { var l = lang(); return l === 'en' ? en : (l === 'fr' ? fr : ar); }
  function cleanMsg(m) { return String(m || '').replace(/^[^\p{L}\p{N}]+/u, '').trim(); }

  function normDigits(s) {
    return String(s == null ? '' : s)
      .replace(/[\u0660-\u0669]/g, function (d) { return String(d.charCodeAt(0) - 0x0660); })
      .replace(/[\u06F0-\u06F9]/g, function (d) { return String(d.charCodeAt(0) - 0x06F0); });
  }
  function normPhone(s) { return normDigits(s).trim().replace(/[\s\-().]/g, ''); }

  function tokenInfo(t) {
    try {
      var p = String(t || '').split('.');
      if (p.length !== 3 || p[0] !== 'rani1') return null;
      var b = p[1].replace(/-/g, '+').replace(/_/g, '/');
      while (b.length % 4) b += '=';
      var j = JSON.parse(atob(b));
      var exp = Number(j.exp) * 1000;
      return exp > 0 ? { exp: exp, uid: Number(j.uid) } : null;
    } catch (e) { return null; }
  }
  function pickUser(u) {
    var o = {};
    if (u && typeof u === 'object') USER_FIELDS.forEach(function (k) { if (u[k] !== undefined && u[k] !== null) o[k] = u[k]; });
    return o;
  }

  /* ---------------- session storage ---------------- */
  function readStored(key) { return rd(ls(), key) || rd(ss(), key); }
  function activeStore() { return rd(ls(), TOKEN_KEY) ? ls() : (rd(ss(), TOKEN_KEY) ? ss() : null); }
  function clearStored() { [ls(), ss()].forEach(function (s) { rm(s, TOKEN_KEY); rm(s, USER_KEY); }); }
  function persist(user, token, remember) {
    var main = remember ? ls() : ss(), other = remember ? ss() : ls();
    rm(other, TOKEN_KEY); rm(other, USER_KEY);
    if (!wr(main, TOKEN_KEY, token) || !wr(main, USER_KEY, JSON.stringify(user))) {
      /* storage blocked (private mode): the session lives in memory until the tab closes */
    }
    wr(ls(), REMEMBER_KEY, remember ? '1' : '0');
  }
  function persistUser() {
    var s = activeStore(); if (s && state.user) wr(s, USER_KEY, JSON.stringify(pickUser(state.user)));
  }
  function loggedIn() { return !!(state.user && state.token); }

  function startSession(user, token, remember) {
    var u = pickUser(user);
    state.user = u; state.token = token;
    persist(u, token, remember !== false);
    refreshHeader();
  }
  function endSession(reason) {
    var had = loggedIn() || !!readStored(TOKEN_KEY);
    clearStored(); state.user = null; state.token = ''; state.cart = [];
    refreshHeader();
    if (reason === 'expired' && had) {
      say('انتهت الجلسة، يرجى تسجيل الدخول من جديد');
      rememberReturn();
      setTimeout(function () { if (!loggedIn()) go('login'); }, 0);
    }
  }
  function refreshHeader() { try { W.updateHeader(); } catch (e) { /* ignore */ } }

  /* boot: drop broken / expired sessions before the first render */
  var expiredAtBoot = false;
  (function init() {
    var t = readStored(TOKEN_KEY), u = null;
    try { u = JSON.parse(readStored(USER_KEY) || 'null'); } catch (e) { u = null; }
    if (t) {
      var info = tokenInfo(t);
      if (!info || info.exp <= Date.now() + 5000) { clearStored(); t = ''; u = null; expiredAtBoot = true; }
    }
    if (!t || !u || !u.id) { clearStored(); t = ''; u = null; }   // a user without a token (or the reverse) is a broken session
    state.token = t; state.user = u ? pickUser(u) : null;
  })();

  /* ---------------- server base + api() ---------------- */
  async function apiBase() {
    try {
      if (W.RH_SERVER && W.RH_SERVER.ready) {
        await Promise.race([W.RH_SERVER.ready, new Promise(function (r) { setTimeout(r, 9000); })]);
      }
    } catch (e) { /* ignore */ }
    var b = W.RH_API_BASE || state.server || location.origin;
    state.server = b;
    return String(b).replace(/\/$/, '');
  }
  var STATUS_TEXT = { 400: 'طلب غير صالح', 401: 'يجب تسجيل الدخول', 403: 'لا تملك صلاحية', 404: 'العنصر غير موجود', 429: 'محاولات كثيرة، حاول لاحقاً', 500: 'خطأ في الخادم', 502: 'الخادم غير متاح حالياً', 503: 'الخادم غير متاح حالياً', 504: 'الخادم غير متاح حالياً' };

  async function api(path, method, body) {
    method = method || 'GET'; body = body || null;
    var base = await apiBase();
    var headers = { 'Accept': 'application/json', 'ngrok-skip-browser-warning': 'true' };
    if (state.token) headers.Authorization = 'Bearer ' + state.token;
    if (body) headers['Content-Type'] = 'application/json';
    var ctl = new AbortController(), timer = setTimeout(function () { ctl.abort(); }, 30000);
    try {
      var r = await fetch(base + path, { method: method, headers: headers, body: body ? JSON.stringify(body) : undefined, signal: ctl.signal });
      var d = await r.json().catch(function () { return { success: false, message: 'استجابة غير مفهومة' }; });
      if (!d || typeof d !== 'object' || Array.isArray(d)) { if (!r.ok) d = { success: false }; else return d; }
      if (!r.ok) {
        d.success = false; d.status_code = r.status;
        if (!d.message) d.message = STATUS_TEXT[r.status] || ('خطأ (' + r.status + ')');
      }
      var isAuthCall = path === '/api/login' || path === '/api/register';
      if (r.status === 401 && state.token && !isAuthCall) endSession('expired');
      return d;
    } catch (e) {
      return { success: false, network: true, message: e && e.name === 'AbortError' ? 'انتهت مهلة الاتصال بالخادم.' : 'تعذر الاتصال بالخادم. تحقق من اتصالك بالإنترنت ثم أعد المحاولة.' };
    } finally { clearTimeout(timer); }
  }

  /* ---------------- sign-in required flow ---------------- */
  function rememberReturn(route) {
    var r = String(route || location.hash.slice(1) || state.page || 'home');
    if (!/^[a-z]+(\/\d+){0,2}$/.test(r) || r === 'login') return;
    wr(ss(), RETURN_KEY, r);
  }
  function takeReturn() {
    var r = rd(ss(), RETURN_KEY); rm(ss(), RETURN_KEY);
    return /^[a-z]+(\/\d+){0,2}$/.test(r) && r !== 'login' ? r : 'home';
  }
  function navigate(route) {
    if (/^[a-z]+$/.test(route)) { go(route); return; }
    state.page = route; location.hash = route;
  }
  function requireLogin() {
    if (loggedIn()) return true;
    if (state.user && !state.token) endSession();
    rememberReturn();
    say('يرجى تسجيل الدخول أولاً');
    /* deferred: the page being rendered must finish first, otherwise it overwrites the login form */
    setTimeout(function () { if (!loggedIn() && state.page !== 'login') go('login'); }, 40);
    return false;
  }
  function logout(show) {
    endSession('logout');
    if (show !== false) say('تم تسجيل الخروج');
    go('home');
  }

  /* ---------------- signup / password rules ---------------- */
  function loadConfig() {
    if (cfgState.promise) return cfgState.promise;
    cfgState.promise = api('/api/settings/public').then(function (d) {
      if (d && d.success) {
        var v = {};
        Object.keys(DEFAULT_CFG).forEach(function (k) { v[k] = d[k] !== undefined && d[k] !== null ? d[k] : DEFAULT_CFG[k]; });
        v.registration_allowed = d.registration_allowed !== false;
        cfgState.value = v; cfgState.loaded = true;
      } else { cfgState.promise = null; }
      return cfgState.value;
    }).catch(function () { cfgState.promise = null; return cfgState.value; });
    return cfgState.promise;
  }
  function phoneHint() {
    var ex = ((cfgState.value.phone_config || {}).example) || '0550000000';
    return tr('مثال: ', 'Example: ', 'Exemple : ') + ex;
  }
  function phoneOk(p) {
    var pat = (cfgState.value.phone_config || {}).pattern || DEFAULT_CFG.phone_config.pattern;
    try { return new RegExp(pat).test(p); } catch (e) { return new RegExp(DEFAULT_CFG.phone_config.pattern).test(p); }
  }
  function passwordIssue(pw) {
    var c = cfgState.value.password_config || DEFAULT_CFG.password_config;
    if (!pw) return tr('كلمة المرور مطلوبة', 'Password is required', 'Le mot de passe est obligatoire');
    if (pw.length < (c.min || 6)) return tr('كلمة المرور قصيرة، الحد الأدنى ' + (c.min || 6) + ' أحرف', 'Password is too short (minimum ' + (c.min || 6) + ' characters)', 'Mot de passe trop court (minimum ' + (c.min || 6) + ' caractères)');
    if (c.max && pw.length > c.max) return tr('كلمة المرور طويلة، الحد الأقصى ' + c.max + ' حرفاً', 'Password is too long (maximum ' + c.max + ' characters)', 'Mot de passe trop long (maximum ' + c.max + ' caractères)');
    if (c.require_digit && !/\d/.test(pw)) return tr('كلمة المرور يجب أن تحتوي على رقم', 'Password must contain a digit', 'Le mot de passe doit contenir un chiffre');
    if (c.require_letter && !/[A-Za-z\u0600-\u06FF]/.test(pw)) return tr('كلمة المرور يجب أن تحتوي على حرف', 'Password must contain a letter', 'Le mot de passe doit contenir une lettre');
    if (c.require_special && !/[!@#$%^&*(),.?":{}|<>_\-]/.test(pw)) return tr('كلمة المرور يجب أن تحتوي على رمز خاص', 'Password must contain a special character', 'Le mot de passe doit contenir un caractère spécial');
    return '';
  }
  function passwordHint() {
    var c = cfgState.value.password_config || DEFAULT_CFG.password_config;
    var p = [tr('من ' + (c.min || 6) + ' إلى ' + (c.max || 32) + ' حرفاً', (c.min || 6) + ' to ' + (c.max || 32) + ' characters', 'de ' + (c.min || 6) + ' à ' + (c.max || 32) + ' caractères')];
    if (c.require_digit) p.push(tr('رقم', 'a digit', 'un chiffre'));
    if (c.require_letter) p.push(tr('حرف', 'a letter', 'une lettre'));
    if (c.require_special) p.push(tr('رمز خاص', 'a special character', 'un caractère spécial'));
    return p.join(' · ');
  }
  function strength(pw) {
    var s = 0; if (pw.length >= 8) s++; if (pw.length >= 12) s++;
    if (/[a-z]/.test(pw) && /[A-Z]/.test(pw)) s++; if (/\d/.test(pw)) s++; if (/[^A-Za-z0-9]/.test(pw)) s++;
    return Math.min(4, s);
  }
  function rateMessage(d) {
    if (!d) return '';
    var sec = Number(d.retry_after_seconds || 0);
    if (d.status_code === 429 || d.blocked) {
      var min = Math.max(1, Math.ceil(sec / 60));
      var unit = min === 1 ? 'دقيقة' : (min === 2 ? 'دقيقتين' : (min <= 10 ? min + ' دقائق' : min + ' دقيقة'));
      return sec ? tr('محاولات كثيرة. يرجى المحاولة بعد ' + unit + '.', 'Too many attempts. Try again in ' + min + ' min.', 'Trop de tentatives. Réessayez dans ' + min + ' min.') : tr('محاولات كثيرة، حاول لاحقاً.', 'Too many attempts. Please try again later.', 'Trop de tentatives. Réessayez plus tard.');
    }
    var rem = Number(d.remaining_attempts);
    if (isFinite(rem) && rem > 0 && rem <= 3) return ' ' + tr('المحاولات المتبقية', 'Attempts left', 'Tentatives restantes') + ': ' + rem + '.';
    return '';
  }

  /* ---------------- login / register page ---------------- */
  function eye() { return '<button type="button" class="rh-eye" data-rh-eye aria-label="إظهار كلمة المرور" aria-pressed="false">إظهار</button>'; }
  function typeOptions() {
    var list = cfgState.value.account_types || DEFAULT_CFG.account_types;
    return '<option value="">اختر نوع الحساب (اختياري)</option>' + list.map(function (t) { return '<option value="' + E(t) + '">' + E(TYPE_LABELS[t] || t) + '</option>'; }).join('');
  }
  function loginPage(notice) {
    var c = cfgState.value, nl = c.name_limits || DEFAULT_CFG.name_limits, ph = c.phone_config || DEFAULT_CFG.phone_config;
    var remember = rd(ls(), REMEMBER_KEY) !== '0';
    return '<div class="rh-auth" data-mode="login"><aside class="rh-auth-brand"><div class="rh-auth-logo"><img src="./assets/rani-hna-logo.png" alt="" width="64" height="64"></div>' +
      '<h2>أهلاً بك في راني هنا</h2><p>حسابك الواحد يجمع طلباتك ومفضلتك وخدماتك في مكان واحد.</p>' +
      '<ul><li>تابع طلباتك وإشعاراتك لحظة بلحظة</li><li>احفظ المنتجات المفضلة</li><li>اطلب الخدمات والمدفوعات بسهولة</li></ul></aside>' +
      '<section class="rh-auth-card" aria-labelledby="rhAuthTitle"><div class="rh-auth-tabs" role="tablist">' +
      '<button type="button" role="tab" id="rhTabLogin" aria-selected="true" aria-controls="rhLoginForm" data-rh-tab="login">تسجيل الدخول</button>' +
      '<button type="button" role="tab" id="rhTabRegister" aria-selected="false" aria-controls="rhRegisterForm" data-rh-tab="register" tabindex="-1">إنشاء حساب</button></div>' +
      '<h1 id="rhAuthTitle" class="rh-sr">تسجيل الدخول أو إنشاء حساب</h1>' +
      (notice ? '<div class="rh-auth-note">' + E(notice) + '</div>' : '') +
      '<div class="rh-auth-alert" role="alert" aria-live="assertive" hidden></div>' +
      '<form id="rhLoginForm" role="tabpanel" aria-labelledby="rhTabLogin" novalidate>' +
      '<label class="rh-field"><span>رقم الهاتف</span><input class="rh-input" name="phone" type="tel" inputmode="tel" autocomplete="username" dir="ltr" maxlength="20" placeholder="' + E(ph.example || '0550000000') + '" required></label>' +
      '<label class="rh-field"><span>كلمة المرور</span><span class="rh-pass"><input class="rh-input" name="password" type="password" autocomplete="current-password" maxlength="64" required>' + eye() + '</span></label>' +
      '<label class="rh-check"><input type="checkbox" name="remember"' + (remember ? ' checked' : '') + '><span>تذكرني على هذا الجهاز</span></label>' +
      '<button class="btn gold rh-submit" type="submit">تسجيل الدخول</button></form>' +
      '<form id="rhRegisterForm" role="tabpanel" aria-labelledby="rhTabRegister" novalidate hidden>' +
      '<label class="rh-field"><span>الاسم الكامل</span><input class="rh-input" name="name" autocomplete="name" minlength="' + nl.min + '" maxlength="' + nl.max + '" required></label>' +
      '<label class="rh-field"><span>رقم الهاتف</span><input class="rh-input" name="phone" type="tel" inputmode="tel" autocomplete="username" dir="ltr" maxlength="20" placeholder="' + E(ph.example || '0550000000') + '" required><small class="rh-hint" data-rh-phone-hint>' + E(phoneHint()) + '</small></label>' +
      '<label class="rh-field"><span>كلمة المرور</span><span class="rh-pass"><input class="rh-input" name="password" type="password" autocomplete="new-password" maxlength="64" required>' + eye() + '</span><span class="rh-meter" data-level="0" aria-hidden="true"><i></i><i></i><i></i><i></i></span><small class="rh-hint" data-rh-pass-hint>' + E(passwordHint()) + '</small></label>' +
      '<label class="rh-field"><span>تأكيد كلمة المرور</span><span class="rh-pass"><input class="rh-input" name="confirm" type="password" autocomplete="new-password" maxlength="64" required>' + eye() + '</span></label>' +
      '<label class="rh-field"><span>نوع الحساب</span><select class="rh-input" name="account_type" data-rh-types>' + typeOptions() + '</select></label>' +
      '<label class="rh-field"><span>كود الشركة <em>(اختياري)</em></span><input class="rh-input" name="company_code" autocomplete="off" dir="ltr" maxlength="30"></label>' +
      '<button class="btn gold rh-submit" type="submit">إنشاء الحساب</button></form></section></div>';
  }

  function setBusy(btn, busy, text) {
    if (!btn) return;
    if (busy) { btn.dataset.label = btn.textContent; btn.textContent = text || 'جارٍ المعالجة...'; btn.disabled = true; btn.classList.add('is-busy'); }
    else { btn.textContent = btn.dataset.label || btn.textContent; btn.disabled = false; btn.classList.remove('is-busy'); }
  }
  function showAlert(root, msg, kind) {
    var a = q('.rh-auth-alert', root); if (!a) return;
    if (!msg) { a.hidden = true; a.textContent = ''; return; }
    a.textContent = msg; a.dataset.kind = kind || 'error'; a.hidden = false;
  }
  function failMessage(d, fallback) {
    var m = cleanMsg(d && d.message) || fallback;
    var extra = rateMessage(d);
    if (d && (d.status_code === 429 || d.blocked)) return extra || m;
    return extra && extra.charAt(0) === ' ' ? m + extra : m;
  }

  async function afterLogin() {
    try { if (typeof loadCart === 'function') await loadCart(); } catch (e) { /* ignore */ }
    refreshHeader();
    navigate(takeReturn());
  }

  function bindAuth(root) {
    root.setAttribute('data-bound', '1');
    var loginForm = q('#rhLoginForm', root), regForm = q('#rhRegisterForm', root);

    function switchTab(mode, focus) {
      root.dataset.mode = mode;
      qa('[data-rh-tab]', root).forEach(function (b) { var on = b.dataset.rhTab === mode; b.setAttribute('aria-selected', on ? 'true' : 'false'); b.tabIndex = on ? 0 : -1; });
      loginForm.hidden = mode !== 'login'; regForm.hidden = mode !== 'register';
      showAlert(root, '');
      if (focus !== false) { var f = q('input,select', mode === 'login' ? loginForm : regForm); if (f) f.focus(); }
    }
    qa('[data-rh-tab]', root).forEach(function (b) {
      b.addEventListener('click', function () { switchTab(b.dataset.rhTab); });
      b.addEventListener('keydown', function (e) {
        if (e.key === 'ArrowLeft' || e.key === 'ArrowRight') { switchTab(root.dataset.mode === 'login' ? 'register' : 'login'); var s = q('[data-rh-tab][aria-selected="true"]', root); if (s) s.focus(); }
      });
    });
    qa('[data-rh-eye]', root).forEach(function (b) {
      b.addEventListener('click', function () {
        var inp = b.parentNode.querySelector('input'), show = inp.type === 'password';
        inp.type = show ? 'text' : 'password'; b.textContent = show ? 'إخفاء' : 'إظهار';
        b.setAttribute('aria-pressed', show ? 'true' : 'false'); b.setAttribute('aria-label', show ? 'إخفاء كلمة المرور' : 'إظهار كلمة المرور');
      });
    });
    var pw = q('[name=password]', regForm), meter = q('.rh-meter', regForm);
    if (pw) pw.addEventListener('input', function () { meter.dataset.level = pw.value ? String(Math.max(1, strength(pw.value))) : '0'; });

    /* refresh rules from the server (types, phone/password rules, registration open?) */
    loadConfig().then(function () {
      if (!root.isConnected) return;
      var sel = q('[data-rh-types]', regForm); if (sel) { var cur = sel.value; sel.innerHTML = typeOptions(); sel.value = cur; }
      var ph = q('[data-rh-phone-hint]', regForm); if (ph) ph.textContent = phoneHint();
      var ps = q('[data-rh-pass-hint]', regForm); if (ps) ps.textContent = passwordHint();
      var nm = q('[name=name]', regForm), nl = cfgState.value.name_limits || {}; if (nm && nl.max) { nm.maxLength = nl.max; nm.minLength = nl.min || 0; }
      if (cfgState.value.registration_allowed === false) {
        var tab = q('[data-rh-tab=register]', root); if (tab) { tab.disabled = true; tab.title = 'التسجيل مغلق حالياً'; }
        if (root.dataset.mode === 'register') switchTab('login', false);
      }
    });

    loginForm.addEventListener('submit', async function (e) {
      e.preventDefault(); showAlert(root, '');
      var btn = q('.rh-submit', loginForm), phone = normPhone(loginForm.phone.value), pass = loginForm.password.value;
      if (!phone) { showAlert(root, tr('أدخل رقم هاتفك', 'Enter your phone number', 'Saisissez votre numéro de téléphone')); loginForm.phone.focus(); return; }
      if (!pass) { showAlert(root, tr('أدخل كلمة المرور', 'Enter your password', 'Saisissez votre mot de passe')); loginForm.password.focus(); return; }
      setBusy(btn, true, 'جارٍ تسجيل الدخول...');
      var d = await api('/api/login', 'POST', { phone: phone, password: pass, device_info: 'web' });
      setBusy(btn, false);
      if (d && d.success) {
        var user = d.user || d.data;
        if (!d.access_token || !user || !user.id) { showAlert(root, 'تعذّر إنشاء جلسة آمنة من الخادم. حاول لاحقاً أو تواصل مع الدعم.'); return; }
        startSession(user, d.access_token, !!loginForm.remember.checked);
        loginForm.password.value = '';
        say('مرحباً بك ' + (user.name || ''));
        await afterLogin();
      } else {
        loginForm.password.value = ''; loginForm.password.focus();
        showAlert(root, failMessage(d, 'رقم الهاتف أو كلمة المرور غير صحيحة'));
      }
    });

    regForm.addEventListener('submit', async function (e) {
      e.preventDefault(); showAlert(root, '');
      var btn = q('.rh-submit', regForm), c = cfgState.value, nl = c.name_limits || DEFAULT_CFG.name_limits;
      var name = regForm.name.value.trim().replace(/\s+/g, ' '), phone = normPhone(regForm.phone.value), pass = regForm.password.value;
      if (c.registration_allowed === false) { showAlert(root, tr('التسجيل مغلق حالياً', 'Registration is currently closed', 'Les inscriptions sont actuellement fermées')); return; }
      if (name.length < nl.min) { showAlert(root, tr('الاسم قصير، الحد الأدنى ' + nl.min + ' أحرف', 'Name is too short (minimum ' + nl.min + ' characters)', 'Nom trop court (minimum ' + nl.min + ' caractères)')); regForm.name.focus(); return; }
      if (name.length > nl.max) { showAlert(root, tr('الاسم طويل، الحد الأقصى ' + nl.max + ' حرفاً', 'Name is too long (maximum ' + nl.max + ' characters)', 'Nom trop long (maximum ' + nl.max + ' caractères)')); regForm.name.focus(); return; }
      if (!phoneOk(phone)) { showAlert(root, tr('رقم الهاتف غير صحيح. ', 'Invalid phone number. ', 'Numéro de téléphone invalide. ') + phoneHint()); regForm.phone.focus(); return; }
      var pi = passwordIssue(pass); if (pi) { showAlert(root, pi); regForm.password.focus(); return; }
      if (pass !== regForm.confirm.value) { showAlert(root, tr('كلمتا المرور غير متطابقتين', 'Passwords do not match', 'Les mots de passe ne correspondent pas')); regForm.confirm.focus(); return; }
      setBusy(btn, true, 'جارٍ إنشاء الحساب...');
      var d = await api('/api/register', 'POST', { name: name, phone: phone, password: pass, account_type: regForm.account_type.value, company_code: regForm.company_code.value.trim(), device_info: 'web' });
      if (!(d && d.success)) { setBusy(btn, false); showAlert(root, failMessage(d, 'تعذر إنشاء الحساب')); return; }
      /* signed up: sign in right away with the same credentials */
      var l = await api('/api/login', 'POST', { phone: phone, password: pass, device_info: 'web' });
      setBusy(btn, false);
      regForm.password.value = ''; regForm.confirm.value = '';
      var user = l && l.success && (l.user || l.data);
      if (user && l.access_token && user.id) {
        startSession(user, l.access_token, true); say('تم إنشاء حسابك، أهلاً ' + (user.name || '')); await afterLogin();
      } else {
        switchTab('login', false); loginForm.phone.value = phone; loginForm.password.focus();
        showAlert(root, 'تم إنشاء الحساب. سجّل الدخول الآن.', 'ok');
      }
    });
  }

  /* ---------------- profile page ---------------- */
  function profilePage() {
    if (!loggedIn()) { rememberReturn('profile'); return loginPage('سجّل الدخول للوصول إلى حسابك'); }
    var u = state.user, info = tokenInfo(state.token), initial = (u.name || '؟').trim().charAt(0);
    var typeLabel = u.account_type ? (TYPE_LABELS[u.account_type] || u.account_type) : '';
    var until = info ? new Date(info.exp).toLocaleDateString('ar-DZ', { year: 'numeric', month: 'long', day: 'numeric' }) : '';
    return '<div class="rh-profile" data-profile>' +
      '<header class="rh-pcard rh-phead"><div class="rh-avatar" aria-hidden="true">' + E(initial) + '</div><div class="rh-pwho"><h1>' + E(u.name) + '</h1>' +
      '<p dir="ltr">' + E(u.phone || '') + '</p><div class="rh-chips">' + (typeLabel ? '<span>' + E(typeLabel) + '</span>' : '') + (u.company ? '<span>' + E(u.company) + '</span>' : '') + '</div></div>' +
      '<button class="btn danger" id="logoutBtn" type="button">تسجيل الخروج</button></header>' +
      '<section class="rh-pcard"><h2>معلومات الحساب</h2><form id="profileForm" novalidate><div class="rh-grid">' +
      '<label class="rh-field"><span>الاسم</span><input class="rh-input" name="name" value="' + E(u.name) + '" maxlength="60" required></label>' +
      '<label class="rh-field"><span>رقم الهاتف</span><input class="rh-input" name="phone" type="tel" inputmode="tel" dir="ltr" value="' + E(u.phone) + '" maxlength="20" required></label>' +
      '<label class="rh-field"><span>البريد الإلكتروني</span><input class="rh-input" name="email" type="email" dir="ltr" value="' + E(u.email || '') + '" maxlength="120"></label>' +
      '<label class="rh-field"><span>العنوان</span><input class="rh-input" name="address" value="' + E(u.address || '') + '" maxlength="200"></label>' +
      '<label class="rh-field rh-full"><span>نبذة</span><textarea class="rh-input" name="bio" rows="3" maxlength="500">' + E(u.bio || '') + '</textarea></label></div>' +
      '<div class="rh-actions"><button class="btn gold" type="submit">حفظ التغييرات</button></div></form></section>' +
      '<section class="rh-pcard"><h2>الأمان</h2><form id="rhPasswordForm" novalidate><div class="rh-grid">' +
      '<label class="rh-field rh-full"><span>كلمة المرور الحالية</span><span class="rh-pass"><input class="rh-input" name="current" type="password" autocomplete="current-password" maxlength="64" required>' + eye() + '</span></label>' +
      '<label class="rh-field"><span>كلمة المرور الجديدة</span><span class="rh-pass"><input class="rh-input" name="next" type="password" autocomplete="new-password" maxlength="64" required>' + eye() + '</span><small class="rh-hint">' + E(passwordHint()) + '</small></label>' +
      '<label class="rh-field"><span>تأكيد كلمة المرور الجديدة</span><span class="rh-pass"><input class="rh-input" name="confirm" type="password" autocomplete="new-password" maxlength="64" required>' + eye() + '</span></label></div>' +
      '<div class="rh-actions"><button class="btn" type="submit">تغيير كلمة المرور</button></div></form>' +
      (until ? '<p class="rh-session">جلستك الحالية صالحة حتى ' + E(until) + '. تغيير كلمة المرور يُنهي جلسات الأجهزة الأخرى.</p>' : '') + '</section></div>';
  }

  async function saveProfile(f) {
    if (!requireLogin()) return;
    var name = String(f.get('name') || '').trim(), phone = normPhone(f.get('phone')), email = String(f.get('email') || '').trim();
    var nl = cfgState.value.name_limits || DEFAULT_CFG.name_limits;
    if (name.length < nl.min) { say(tr('الاسم قصير، الحد الأدنى ' + nl.min + ' أحرف', 'Name is too short (minimum ' + nl.min + ' characters)', 'Nom trop court (minimum ' + nl.min + ' caractères)')); return; }
    if (!phone) { say('رقم الهاتف مطلوب'); return; }
    if (phone !== normPhone(state.user.phone) && !phoneOk(phone)) { say('رقم الهاتف غير صحيح'); return; }
    if (email && !/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(email)) { say('البريد الإلكتروني غير صحيح'); return; }
    var fields = { name: name, phone: phone, email: email, address: String(f.get('address') || '').trim(), bio: String(f.get('bio') || '').trim() };
    var d = await api('/api/users/update/' + encodeURIComponent(state.user.id), 'POST', Object.assign({ user_id: state.user.id }, fields));
    if (d && d.success) { state.user = pickUser(Object.assign({}, state.user, fields)); persistUser(); refreshHeader(); say('تم تحديث الملف الشخصي'); }
    else say(cleanMsg(d && d.message) || 'تعذر تحديث البيانات');
  }

  function bindProfile(root) {
    root.setAttribute('data-bound', '1');
    qa('[data-rh-eye]', root).forEach(function (b) {
      b.addEventListener('click', function () {
        var inp = b.parentNode.querySelector('input'), show = inp.type === 'password';
        inp.type = show ? 'text' : 'password'; b.textContent = show ? 'إخفاء' : 'إظهار'; b.setAttribute('aria-pressed', show ? 'true' : 'false');
      });
    });
    var form = q('#rhPasswordForm', root);
    form.addEventListener('submit', async function (e) {
      e.preventDefault();
      var btn = q('button[type=submit]', form), cur = form.current.value, nxt = form.next.value;
      if (!cur) { say('أدخل كلمة المرور الحالية'); form.current.focus(); return; }
      var pi = passwordIssue(nxt); if (pi) { say(pi); form.next.focus(); return; }
      if (nxt !== form.confirm.value) { say('كلمتا المرور الجديدتان غير متطابقتين'); form.confirm.focus(); return; }
      if (nxt === cur) { say('كلمة المرور الجديدة يجب أن تختلف عن الحالية'); return; }
      setBusy(btn, true, 'جارٍ الحفظ...');
      var d = await api('/api/users/update/' + encodeURIComponent(state.user.id), 'POST', { user_id: state.user.id, password: nxt, current_password: cur });
      setBusy(btn, false);
      form.current.value = ''; form.next.value = ''; form.confirm.value = '';
      if (d && d.success) {
        if (d.access_token) { var s = activeStore() || ls(); wr(s, TOKEN_KEY, d.access_token); state.token = d.access_token; say('تم تغيير كلمة المرور'); render('profile'); }
        else { endSession(); say('تم تغيير كلمة المرور، سجّل الدخول من جديد'); go('login'); }
      } else say(failMessage(d, 'تعذر تغيير كلمة المرور'));
    });
  }

  /* ---------------- wiring ---------------- */
  function scan() {
    var a = q('.rh-auth:not([data-bound])'); if (a) bindAuth(a);
    var p = q('.rh-profile:not([data-bound])'); if (p) bindProfile(p);
  }
  function updateHeader() {
    var b = q('#accountBtn');
    if (b) {
      var n = loggedIn() ? String(state.user.name || '').trim() : '';
      b.textContent = loggedIn() ? (n || 'حسابي') : 'دخول / حسابي';
      b.setAttribute('aria-label', loggedIn() ? 'حسابي: ' + n : 'تسجيل الدخول أو إنشاء حساب');
    }
    var c = q('#cartCount'); if (c) c.textContent = (state.cart && state.cart.length) || 0;
  }

  W.api = api; W.logout = logout; W.requireLogin = requireLogin; W.updateHeader = updateHeader;
  W.saveUser = function (u, t) { if (u && t) startSession(u, t, true); };
  W.login = function () { return loginPage(''); };
  W.profile = profilePage; W.saveProfile = saveProfile;
  W.RH_AUTH = { isLoggedIn: loggedIn, logout: logout, tokenExpiresAt: function () { var i = tokenInfo(state.token); return i ? i.exp : 0; } };

  var root = document.getElementById('view');
  if (root && W.MutationObserver) new MutationObserver(scan).observe(root, { childList: true });

  /* expiry watchdog + cross-tab sign-out */
  function check() { if (state.token) { var i = tokenInfo(state.token); if (!i || i.exp <= Date.now()) endSession('expired'); } }
  setInterval(check, 60000);
  document.addEventListener('visibilitychange', function () { if (!document.hidden) check(); });
  W.addEventListener('storage', function (e) {
    if (e.key !== TOKEN_KEY) return;
    if (!e.newValue && state.token) { endSession(); say('تم تسجيل الخروج من تبويب آخر'); go('home'); }
    else if (e.newValue && e.newValue !== state.token) {
      var u = null; try { u = JSON.parse(readStored(USER_KEY) || 'null'); } catch (x) { u = null; }
      if (u && u.id) { state.token = e.newValue; state.user = pickUser(u); refreshHeader(); }
    }
  });

  refreshHeader();
  if (expiredAtBoot) setTimeout(function () { say('انتهت الجلسة، يرجى تسجيل الدخول من جديد'); }, 1200);
  scan();
})();
