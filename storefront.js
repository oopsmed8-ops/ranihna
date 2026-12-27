/* app.js calls loadCart() but never defined it; the missing function broke the cart page and the boot sequence. */
window.loadCart = async function loadCart() {
  try {
    if (!state.user) { state.cart = []; }
    else { const d = await api(`/api/cart/${encodeURIComponent(state.user.id)}`); state.cart = d && d.success && Array.isArray(d.cart) ? d.cart : []; }
  } catch (_) { state.cart = []; }
  if (typeof updateHeader === 'function') updateHeader();
  return state.cart;
};
/* Rani Hna storefront v2 — section-first catalog, backed by the original API. */
(function() {
        'use strict';

        state.sections = [];
        state.products = [];
        state.sectionProducts = Object.create(null);
        state.selectedSection = null;
        state.currentProduct = null;
        state.productImageCache = Object.create(null);

        const sectionIdOf = s => Number(s ?.id || 0);
        const productIdOf = p => String(p ?.id ?? p ?.product_id ?? '');
        const splitMedia = value => String(value || '').split(/[,|]/).map(x => x.trim()).filter(Boolean);
        const apiBase = () => String((typeof state !== 'undefined' && state.server) || window.RH_API_BASE || location.origin).replace(/\/$/, '');
        const imageUrl = value => {
            if (!value) return '';
            let u = String(value).trim();
            if (!u) return '';
            if (u.startsWith('//')) return location.protocol + u;
            if (/^https?:\/\//i.test(u)) {
                try {
                    const parsed = new URL(u);
                    if ((parsed.hostname.endsWith('.ngrok-free.dev') || parsed.hostname.endsWith('.ngrok.io')) &&
                        /^\/(uploads|api\/uploads|media|api\/files)\//.test(parsed.pathname)) {
                        return apiBase() + parsed.pathname + parsed.search + parsed.hash;
                    }
                } catch (_) {}
                return u;
            }
            if (u.startsWith('data:')) return u;
            return apiBase() + '/' + u.replace(/^\/+/, '');
        };
        const safeImage = (url, alt, cls = '') => {
            const src = imageUrl(url);
            return src ? `<img class="${esc(cls)}" loading="lazy" decoding="async" src="${esc(src)}" alt="${esc(alt || '')}">` : '';
        };
        const sectionById = id => state.sections.find(s => String(s.id) === String(id));
        const productInCurrentStore = id => (state.sectionProducts[String(state.selectedSection)] || [])
            .find(p => productIdOf(p) === String(id));

        async function loadPublic() {
            const [sectionsRes, adsRes] = await Promise.all([
                api('/api/home/sections/active'),
                api('/api/ads/active')
            ]);
            state.sectionLoadError = sectionsRes.success === false ? (sectionsRes.message || 'تعذر الاتصال بالخادم') : null;
            state.sections = Array.isArray(sectionsRes.sections) ? sectionsRes.sections.slice() : [];
            state.sections.sort((a, b) => Number(a.display_order || 0) - Number(b.display_order || 0));
            state.ads = Array.isArray(adsRes.ads) ? adsRes.ads : [];
            // Product data is fetched lazily only after the visitor opens a specific store.
            return state.sections;
        }
        window.rhLoadPublic = loadPublic;
        window.rhSectionById = sectionById;

        async function loadSectionProducts(id, force = false) {
            const key = String(id);
            if (!force && Object.prototype.hasOwnProperty.call(state.sectionProducts, key)) return state.sectionProducts[key];
            const response = await api(`/api/home/sections/${encodeURIComponent(key)}/products`);
            if (!response.success) throw new Error(response.message || 'تعذر تحميل منتجات هذا المتجر');
            const products = Array.isArray(response.products) ? response.products : [];
            state.sectionProducts[key] = products;
            if (String(state.selectedSection) === key) state.products = products;
            // Product galleries are fetched only for the currently opened store.
            await Promise.all(products.map(async p => {
                const pid = productIdOf(p);
                if (!pid) return;
                const urls = [p.main_image_url, p.image_url, p.main_image, p.image,
                    ...(Array.isArray(p.main_images) ? p.main_images : [])
                ].filter(Boolean).map(imageUrl);
                state.productImageCache[pid] = [...new Set(urls)];
            }));
            return products;
        }

        async function loadProduct(id, sectionId) {
            const selected = sectionId ?? state.selectedSection;
            if (!selected) throw new Error('اختر متجراً أولاً لعرض تفاصيل المنتج');
            const storeProducts = await loadSectionProducts(selected);
            let product = storeProducts.find(p => productIdOf(p) === String(id));
            if (!product) throw new Error('هذا المنتج غير موجود ضمن المتجر المحدد');
            // Ask the canonical detail endpoint only after confirming section membership.
            const detail = await api(`/api/products/${encodeURIComponent(id)}`);
            if (detail.success && detail.product) product = {...product, ...detail.product };
            state.currentProduct = product;
            const gallery = await api(`/api/products/${encodeURIComponent(id)}/images`);
            const galleryUrls = [...(gallery.main || []), ...(gallery.secondary || [])]
                .map(x => x.file_url || x.url || '').filter(Boolean).map(imageUrl);
            const direct = [product.main_image_url, product.image_url, product.main_image, product.image,
                ...(Array.isArray(product.main_images) ? product.main_images : [])
            ].filter(Boolean).map(imageUrl);
            state.productImageCache[String(id)] = [...new Set([...galleryUrls, ...direct])];
            return product;
        }

        function storeProductCard(p, sectionId) {
            const id = productIdOf(p);
            const images = state.productImageCache[id] || [];
            const image = images[0] || p.main_image_url || p.image_url || p.main_image || p.image || '';
            return `<article class="product-card"><div class="product-image" data-open-product="${esc(id)}" data-product-section="${esc(sectionId)}">${safeImage(image,p.name||p.title||'منتج') || '<span class="placeholder">▧</span>'}</div><div class="product-info"><small>${esc(p.category_name||p.category||'منتج')}</small><h3>${esc(p.name||p.title||'منتج')}</h3><div class="price-row"><span class="price">${money(p.price??p.sale_price??0)}</span><button class="add-mini" data-add="${esc(id)}" title="أضف للسلة">+</button></div></div></article>`;
        }

        function storeCard(s, index) {
            const images = splitMedia(s.background_url);
            const cover = images[0] || s.logo_url || '';
            const logo = s.logo_url ? safeImage(s.logo_url, s.title, 'store-logo') : `<span class="store-emoji">${esc(s.icon || '🏬')}</span>`;
            const keywords = splitMedia(String(s.keywords || '').replace(/،/g, ',')).slice(0, 4);
            return `<button class="store-card" type="button" data-store-open="${esc(s.id)}" style="--store-index:${index}">
      <span class="store-card-cover">${cover ? safeImage(cover,s.title,'store-cover-img') : `<span class="store-cover-fallback">${esc(s.icon || '🏬')}</span>`}
      <span class="store-card-overlay"></span><span class="store-card-logo">${logo}</span></span>
      <span class="store-card-body"><span class="store-card-title">${esc(s.title || 'متجر')}</span>
      <span class="store-card-desc">${esc(s.description || 'اكتشف المنتجات المتاحة في هذا المتجر')}</span>
      ${keywords.length ? `<span class="store-keywords">${keywords.map(k=>`<i>${esc(k)}</i>`).join('')}</span>` : ''}
      <span class="store-card-foot"><span>${esc(s.icon || '🛍️')} تصفّح المتجر</span><b>←</b></span></span></button>`;
  }

  function appDownloadCard() {
    const L = window.RH_APP_LINKS || {};
    const apk = esc(L.apk || 'https://github.com/oopsmed8-ops/ranihna-app/releases/latest/download/Rani_Hna.apk');
    const rel = esc(L.release || 'https://github.com/oopsmed8-ops/ranihna-app/releases/latest');
    return `<section class="app-download" aria-label="تحميل تطبيق راني هنا">
      <div class="app-download-copy"><span class="eyebrow">تطبيق الهاتف</span><h2>حمّل تطبيق راني هنا</h2>
        <p>تجربة أسرع وإشعارات فورية ومتابعة لطلباتك من هاتفك.</p>
        <div class="app-download-actions"><a class="app-dl-btn" href="${apk}" rel="noopener noreferrer"><svg viewBox="0 0 24 24" aria-hidden="true"><path d="M12 3v12"/><path d="m7 11 5 5 5-5"/><path d="M5 20h14"/></svg>تنزيل التطبيق لأندرويد</a>
        <a class="app-dl-alt" href="${rel}" target="_blank" rel="noopener noreferrer">كل الإصدارات والنسخ الأخرى</a></div>
        <small class="app-download-note">قد يطلب منك هاتفك السماح بالتثبيت من هذا المصدر، وافق ثم أكمل التثبيت.<br>إن ظهرت رسالة «التطبيق غير مثبت» فاحذف النسخة القديمة من هاتفك أولاً ثم أعد التثبيت.</small></div>
      <div class="app-download-visual" aria-hidden="true"><img src="./assets/rani-hna-logo.png" alt=""></div>
    </section>`;
  }

  function home() {
    const activeAds = (Array.isArray(state.ads) ? state.ads : []).filter(a => a && [1, true, '1', 'true', 'True'].includes(a.is_active));
    const ad = activeAds[0] || null;
    const adTitle = ad ? esc(ad.title || ad.name || 'عرض مميز') : '';
    const adDescription = ad ? esc(ad.description || ad.content || 'اكتشف العرض من الجهة المعلنة.') : '';
    const adImage = ad ? safeImage(ad.image_url || ad.image || ad.banner_url, adTitle, 'featured-ad-image') : '';
    const adLink = ad && ad.link_url ? safeAdLink(ad.link_url) : '';
    const moreAds = activeAds.slice(1, 3);
    return `<section class="home-hero-premium" aria-label="الترحيب بمنصة راني هنا">
      <div class="home-hero-copy"><span class="home-hero-eyebrow"><i></i> منصة راني هنا</span>
        <h1>خدماتك ومتاجرك،<br><span>في مكان واحد.</span></h1>
        <p>تسوق من المتاجر المحلية، اكتشف الخدمات، وابقَ على اطلاع بكل طلباتك من تجربة واحدة سهلة.</p>
        <div class="home-hero-actions"><button class="home-primary-cta" data-page="stores">اكتشف المتاجر <span>←</span></button><button class="home-secondary-cta" data-page="repair">خدماتنا</button></div>
        <div class="home-hero-trust"><span><b>01</b> متاجر متنوعة</span><span><b>02</b> خدمات يومية</span><span><b>03</b> متابعة طلبات</span></div>
      </div>
      <div class="home-hero-visual" aria-hidden="true"><div class="hero-glow hero-glow-a"></div><div class="hero-glow hero-glow-b"></div><div class="hero-brand-frame"><img src="./assets/rani-hna-logo.png" alt="شعار راني هنا"><span class="hero-brand-caption">RANI HNA · خدمات محلية</span></div><span class="hero-visual-orbit orbit-a"></span><span class="hero-visual-orbit orbit-b"></span><span class="hero-visual-dot dot-a"></span><span class="hero-visual-dot dot-b"></span></div>
      <div class="home-hero-index">RH <span>—</span> 01</div>
    </section>
    ${appDownloadCard()}
    ${ad ? `<section class="advertising-section" aria-label="الإعلانات والعروض"><div class="advertising-heading"><div><span class="section-overline">مساحة إعلانية</span><h2>عروض قد تهمك</h2></div><span class="ad-disclosure">محتوى إعلاني</span></div><article class="featured-ad-card ${adImage ? 'has-image' : 'no-image'}" data-ad-view-id="${esc(ad.id)}">${adImage ? `<div class="featured-ad-media">${adImage}<span class="ad-media-label">إعلان</span></div>` : `<div class="featured-ad-media ad-art-fallback"><span class="ad-art-mark">RH</span><span class="ad-art-orb"></span></div>`}<div class="featured-ad-copy"><span class="featured-ad-kicker">إعلان · برعاية جهة معلنة</span><h3>${adTitle}</h3><p>${adDescription}</p>${adLink ? `<a class="featured-ad-action" data-ad-click-id="${esc(ad.id)}" href="${esc(adLink)}" target="_blank" rel="noopener noreferrer">${esc(ad.button_text || ad.cta_text || 'عرض التفاصيل')} <span>←</span></a>` : `<span class="featured-ad-no-link">${esc(ad.button_text || ad.cta_text || 'عرض مميز')}</span>`}<div class="featured-ad-foot"><span>قدّمها لك راني هنا</span><span class="ad-arrow-decoration">↗</span></div></div></article>${moreAds.length ? `<div class="secondary-ads-grid">${moreAds.map(a => {const img=safeImage(a.image_url||a.image||a.banner_url,a.title||a.name||'إعلان','secondary-ad-image');const link=a.link_url?safeAdLink(a.link_url):'';return `<article class="secondary-ad-card ${img ? 'has-image' : 'no-image'}" data-ad-view-id="${esc(a.id)}">${img?`<div class="secondary-ad-media">${img}</div>`:''}<div class="secondary-ad-copy"><span class="ad-mini-label">إعلان</span><b>${esc(a.title||a.name||'عرض مميز')}</b><p>${esc(a.description||a.content||'')}</p>${link?`<a data-ad-click-id="${esc(a.id)}" href="${esc(link)}" target="_blank" rel="noopener noreferrer">التفاصيل ←</a>`:''}</div></article>`}).join('')}</div>`:''}</section>` : ''}
      <section class="store-section"><div class="store-section-head"><div><span class="eyebrow">اختر وجهتك</span><h2>المتاجر المتاحة</h2><p>تصفّح المتاجر واختر وجهتك لعرض المنتجات الخاصة بها.</p></div><button class="text-link" data-page="stores">عرض الكل ←</button></div>
      ${state.sectionLoadError ? empty('⚠','تعذر تحميل المتاجر',esc(state.sectionLoadError)) : state.sections.length ? `<div class="store-grid">${state.sections.map(storeCard).join('')}</div>` : empty('🏬','لا توجد متاجر نشطة حالياً','ستظهر المتاجر هنا عند تفعيلها من تطبيق الهاتف.')}</section>
      <section class="home-services-premium"><div class="home-services-heading"><span class="eyebrow">خدمات المنصة</span><h2>كل يوم، أسهل.</h2><p>خدماتك الأساسية من واجهة واحدة، بخطوات واضحة.</p></div><div class="premium-service-shortcuts"><button data-page="repair"><span class="premium-service-icon repair-icon">⌁</span><span><b>الصيانة</b><small>اطلب صيانة جهازك</small></span><i>←</i></button><button data-page="delivery"><span class="premium-service-icon delivery-icon">↗</span><span><b>التوصيل</b><small>أرسل أو استقبل</small></span><i>←</i></button><button data-page="installment"><span class="premium-service-icon installment-icon">◷</span><span><b>التقسيط</b><small>خطط شراء مرنة</small></span><i>←</i></button><button data-page="flexy"><span class="premium-service-icon flexy-icon">ϟ</span><span><b>فليكسي</b><small>تعبئة الرصيد</small></span><i>←</i></button></div></section>`;
  }

  function safeAdLink(value) {
    try { const u = new URL(String(value || '').trim(), location.origin); return ['http:', 'https:'].includes(u.protocol) ? u.href : ''; }
    catch (_) { return ''; }
  }

  function trackAdEvent(kind, id) {
    const adId = Number(id);
    if (!Number.isInteger(adId) || adId <= 0) return;
    try { fetch(`${state.server}/api/ads/${kind}/${adId}`, { method: 'POST', headers: { 'Content-Type': 'application/json' }, body: '{}', credentials: 'same-origin', keepalive: true }).catch(() => {}); }
    catch (_) {}
  }

  function observeAdViews() {
    const cards = document.querySelectorAll('[data-ad-view-id]');
    if (!cards.length) return;
    const seen = new Set();
    cards.forEach(card => {
      const id = Number(card.dataset.adViewId);
      if (!Number.isInteger(id) || id <= 0) return;
      const key = `rh_ad_view_${id}`;
      try { if (sessionStorage.getItem(key)) { seen.add(id); return; } } catch (_) {}
      const mark = () => {
        if (seen.has(id)) return;
        seen.add(id);
        try { sessionStorage.setItem(key, '1'); } catch (_) {}
        trackAdEvent('view', id);
      };
      if ('IntersectionObserver' in window) {
        const observer = new IntersectionObserver(entries => {
          if (entries.some(entry => entry.isIntersecting && entry.intersectionRatio >= .45)) { mark(); observer.disconnect(); }
        }, { threshold: [.45] });
        observer.observe(card);
      } else mark();
    });
  }
  document.addEventListener('click', event => {
    const adLink = event.target.closest('[data-ad-click-id]');
    if (adLink) trackAdEvent('click', adLink.dataset.adClickId);
  });

  function stores() {
    const q = (sessionStorage.getItem('rh_search') || '').trim().toLocaleLowerCase('ar');
    const list = q ? state.sections.filter(s => `${s.title||''} ${s.keywords||''}`.toLocaleLowerCase('ar').includes(q)) : state.sections;
    return `${pageHead('المتاجر','اختر أحد المتاجر النشطة لاستعراض منتجاته.')}<section class="store-grid store-grid-page">${state.sectionLoadError ? empty('⚠','تعذر تحميل المتاجر',esc(state.sectionLoadError)) : list.map(storeCard).join('') || empty('⌕',q?'لم نعثر على متجر بهذا الاسم':'لا توجد متاجر نشطة','جرّب البحث باسم متجر آخر.')}</section>`;
  }

  async function storePage(id) {
    const s = sectionById(id);
    if (!s) return empty('🏬','المتجر غير موجود','قد يكون المتجر غير نشط أو تم حذفه.');
    state.selectedSection = Number(s.id);
    const products = await loadSectionProducts(s.id);
    const backgrounds = splitMedia(s.background_url);
    const cover = backgrounds[0] || s.logo_url || '';
    const gallery = backgrounds.length > 1 ? `<div class="store-gallery">${backgrounds.map((u,i)=>`<button data-store-gallery="${esc(u)}" class="${i===0?'active':''}">${safeImage(u,s.title)}</button>`).join('')}</div>` : '';
    const keys = splitMedia(String(s.keywords||'').replace(/،/g, ','));
    return `<button class="back-link" data-page="stores">→ العودة إلى المتاجر</button>
      <section class="store-detail-hero">${cover ? safeImage(cover,s.title,'store-detail-cover') : ''}
      <div class="store-detail-shade"></div><div class="store-detail-brand">${s.logo_url ? safeImage(s.logo_url,s.title,'store-detail-logo') : `<span>${esc(s.icon||'🏬')}</span>`}
      <div><small>متجر من راني هنا</small><h1>${esc(s.title)}</h1><p>${esc(s.description || 'تصفّح منتجات هذا المتجر')}</p></div></div></section>
      ${gallery}
      <section class="store-products-section"><div class="store-products-heading"><div><span class="eyebrow">تسوّق من هذا المتجر</span><h2>المنتجات</h2><p>${products.length} منتج متاح</p></div>
      <div class="store-local-search"><input id="storeProductQuery" placeholder="ابحث داخل ${esc(s.title)}..." aria-label="البحث داخل المتجر"><span>⌕</span></div></div>
      ${keys.length ? `<div class="store-keywords store-detail-keywords">${keys.map(k=>`<i>${esc(k)}</i>`).join('')}</div>` : ''}
      <div id="storeProductsGrid" class="product-grid">${products.map(p=>storeProductCard(p,s.id)).join('') || empty('▦','لا توجد منتجات في هذا المتجر','يمكنك العودة لاحقاً للاطلاع على المنتجات الجديدة.')}</div></section>`;
  }

  function products() {
    // There is intentionally no cross-store catalog page.
    return stores();
  }

  function productDetails(p) {
    if (!p) return empty('▦','المنتج غير موجود','');
    const images = state.productImageCache[String(productIdOf(p))] || [];
    const hero = images[0] || p.image_url || p.main_image_url || '';
    const section = sectionById(state.selectedSection);
    return `<button class="back-link" data-store-back="1">→ العودة إلى ${esc(section?.title || 'المتجر')}</button>
      <section class="product-detail-layout"><div class="product-detail-media"><div class="product-detail-main">${safeImage(hero,p.name||p.title,'product-detail-image') || '<span class="placeholder">▧</span>'}</div>
      ${images.length>1?`<div class="detail-thumbs">${images.map(u=>`<button class="detail-thumb" data-gallery-image="${esc(u)}">${safeImage(u,p.name||p.title)}</button>`).join('')}</div>`:''}</div>
      <div class="product-detail-info"><span class="eyebrow">${esc(section?.title || 'منتج')}</span><h1>${esc(p.name||p.title||'منتج')}</h1><div class="price">${money(p.price)}</div>
      <p>${esc(p.description||'لا يتوفر وصف إضافي لهذا المنتج.')}</p><div class="product-meta"><span>المخزون: ${esc(p.stock ?? '—')}</span><span>${esc(p.category_name||p.category||'')}</span></div>
      <label class="quantity-label">الكمية <input id="detailQty" type="number" min="1" max="${Math.max(1,Number(p.stock)||99)}" value="1"></label>
      <div class="product-detail-actions"><button class="btn gold" data-add="${esc(productIdOf(p))}">أضف إلى السلة</button><button class="btn light" data-wish="${esc(productIdOf(p))}">♡ المفضلة</button></div></div></section>`;
  }

  async function wishlist() {
    const ids = state.wishlist.map(String);
    const cached = [];
    for (const id of ids) {
      let p = Object.values(state.sectionProducts).flat().find(x => productIdOf(x) === id);
      if (!p) {
        const related = await api(`/api/products/${encodeURIComponent(id)}/sections`);
        const section = (related.sections || []).find(x => state.sections.some(s => String(s.id) === String(x.id)));
        if (section) {
          const products = await loadSectionProducts(section.id);
          p = products.find(x => productIdOf(x) === id);
        }
      }
      if (p) cached.push({product:p, sectionId:Object.keys(state.sectionProducts).find(k => (state.sectionProducts[k]||[]).some(x => productIdOf(x) === id)) || state.selectedSection});
    }
    return `${pageHead('المفضلة','المنتجات التي احتفظت بها من المتاجر التي تصفحتها.')}<div class="product-grid">${cached.map(x=>storeProductCard(x.product,x.sectionId)).join('') || empty('♡','قائمة المفضلة فارغة','افتح متجراً واحفظ المنتجات التي تعجبك.')}</div>`;
  }

  async function render(page, extra={}) {
    state.page = page;
    const view = $('#view');
    view.innerHTML = '<div class="loading"><span class="spinner"></span> جارٍ التحميل...</div>';
    try {
      let html = '';
      if (page === 'home') html = home();
      else if (page === 'stores') html = stores();
      else if (page === 'store') html = await storePage(extra.id);
      else if (page === 'products') html = stores();
      else if (page === 'product') {
        const p = await loadProduct(extra.id, extra.sectionId);
        html = productDetails(p);
      } else if (page === 'wishlist') html = await wishlist();
      else if (page === 'cart') { await loadCart(); html = cart(); }
      else if (page === 'checkout') html = checkout();
      else if (page === 'orders') html = await orders();
      else if (page === 'repair') html = await repair();
      else if (['flexy','delivery','installment'].includes(page)) html = genericService(page);
      else if (page === 'payments') html = await payments();
      else if (page === 'notifications') html = await notifications();
      else if (page === 'profile') html = profile();
      else if (page === 'login') html = login();
      else html = home();
      view.innerHTML = html;
      bindPage();
      if (page === 'home') observeAdViews();
      $$('#mainNav [data-page]').forEach(a => a.classList.toggle('active', a.dataset.page === (page==='store'||page==='product'?'stores':page)));
      if (page === 'store') $('#storeProductQuery')?.addEventListener('input', filterStoreProducts);
    } catch (error) {
      view.innerHTML = empty('!','تعذر تحميل المحتوى',esc(error.message || 'حدث خطأ غير متوقع'));
    }
  }

  function filterStoreProducts() {
    const q = ($('#storeProductQuery')?.value || '').trim().toLocaleLowerCase('ar');
    const list = state.sectionProducts[String(state.selectedSection)] || [];
    const filtered = list.filter(p => `${p.name||p.title||''} ${p.description||''} ${p.category||''}`.toLocaleLowerCase('ar').includes(q));
    $('#storeProductsGrid').innerHTML = filtered.map(p=>storeProductCard(p,state.selectedSection)).join('') || empty('⌕','لا توجد نتائج','جرّب البحث بكلمات أخرى داخل هذا المتجر.');
  }

  function go(page, extra={}) {
    if (page === 'products') page = state.selectedSection ? 'store' : 'stores';
    if (page === 'store') state.selectedSection = Number(extra.id);
    if (page === 'product') {
      extra.sectionId = extra.sectionId ?? state.selectedSection;
      if (!extra.sectionId) { toast('اختر متجراً أولاً'); page='stores'; }
    }
    state.page = page;
    const hash = page === 'store' ? `store/${extra.id}` : page === 'product' ? `product/${extra.id}/${extra.sectionId}` : page;
    if (location.hash.slice(1) !== hash) history.pushState(null,'','#'+hash);
    $('#sidebar')?.classList.remove('open');
    render(page,extra);
    window.scrollTo({top:0,behavior:'smooth'});
  }

  // Replace the previous route handler; all old non-catalog customer features remain.
  window.addEventListener('hashchange', () => {
    const route = location.hash.slice(1) || 'home';
    let m;
    if ((m = route.match(/^store\/(\d+)$/))) go('store',{id:Number(m[1])});
    else if ((m = route.match(/^product\/(\d+)\/(\d+)$/))) go('product',{id:Number(m[1]),sectionId:Number(m[2])});
    else if (route === 'home' || route === 'stores') { /* skeleton stays until data arrives */ }
    else render(route);
  });

  document.addEventListener('click', e => {
    const store = e.target.closest('[data-store-open]');
    if (store) { go('store',{id:Number(store.dataset.storeOpen)}); return; }
    const detail = e.target.closest('[data-open-product]');
    if (detail) { go('product',{id:detail.dataset.openProduct,sectionId:Number(detail.dataset.productSection || state.selectedSection)}); return; }
    if (e.target.closest('[data-store-back]')) { go('store',{id:state.selectedSection}); return; }
    const productThumb = e.target.closest('[data-gallery-image]');
    if (productThumb) {
      const main = $('.product-detail-main');
      if (main) main.innerHTML = safeImage(productThumb.dataset.galleryImage, state.currentProduct?.name || 'صورة المنتج', 'product-detail-image');
      return;
    }
    const gallery = e.target.closest('[data-store-gallery]');
    if (gallery) {
      const hero = $('.store-detail-cover');
      if (hero) hero.src = imageUrl(gallery.dataset.storeGallery);
      $$('.store-gallery button').forEach(b=>b.classList.toggle('active',b===gallery));
      return;
    }
    const wish = e.target.closest('[data-wish]');
    if (wish) {
      const id = String(wish.dataset.wish);
      state.wishlist = state.wishlist.includes(id) ? state.wishlist.filter(x=>x!==id) : [...state.wishlist,id];
      localStorage.setItem('rh_wishlist',JSON.stringify(state.wishlist));
      toast('تم تحديث المفضلة');
    }
  });

  // Fast first paint: render the requested route immediately, then fetch data in the background.
  // This prevents a slow/unavailable API request from leaving the page stuck on the loading screen.
  async function initialRouteRender() {
    if (window.RH_SERVER) { await window.RH_SERVER.ready; state.server = window.RH_API_BASE; }   // same discovery as the mobile app
    const route = location.hash.slice(1) || 'home';
    let m;
    if ((m=route.match(/^store\/(\d+)$/))) render('store',{id:Number(m[1])});
    else if ((m=route.match(/^product\/(\d+)\/(\d+)$/))) render('product',{id:Number(m[1]),sectionId:Number(m[2])});
    else render(route);

    // Fetch storefront data without blocking the initial view.
    const publicTask = loadPublic().then(() => {
      const current = location.hash.slice(1) || 'home';
      if (current === 'home' || current === 'stores') render(current);
      else if ((m=current.match(/^store\/(\d+)$/))) render('store',{id:Number(m[1])});
      else if ((m=current.match(/^product\/(\d+)\/(\d+)$/))) render('product',{id:Number(m[1]),sectionId:Number(m[2])});
    }).catch(error => {
      state.sectionLoadError = error?.message || 'تعذر تحميل بيانات المتاجر';
      const current = location.hash.slice(1) || 'home';
      if (current === 'home' || current === 'stores') render(current);
    });
    loadCart().catch(() => {}).finally(() => updateHeader());
    await publicTask;
    window.dispatchEvent(new CustomEvent('rh:data-ready', { detail: { ok: !state.sectionLoadError } }));
  }
  if (document.readyState !== 'loading') initialRouteRender();
  else document.addEventListener('DOMContentLoaded', initialRouteRender, {once:true});

  // Expose the route helpers for existing controls.
  window.go = go;
  window.render = render;
  window.normalizeImageUrl = imageUrl;
  window.productImage = p => state.productImageCache[productIdOf(p)]?.[0] || imageUrl(p.image_url||p.main_image_url||'');
})();