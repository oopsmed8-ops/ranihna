/* Rani Hna — smart image fitting for store / product / slide frames.
   An image that matches its frame fills it (cover). An image that does not (portrait photo in a wide frame, a
   square product in a banner...) is shown WHOLE (contain) over a blurred copy of itself, so nothing important
   is cut off and the frame never shows empty bars. Pure presentation: no network, no data. */
(function () {
  'use strict';
  var FRAMES = '.rh-slide, .store-card-cover, .product-image, .store-detail-hero';
  var timer = 0;

  function frameOf(img) { return img.closest(FRAMES); }
  function fit(img) {
    if (!img || img.tagName !== 'IMG') return;
    var frame = frameOf(img); if (!frame) return;
    var w = img.naturalWidth, h = img.naturalHeight; if (!w || !h) return;
    var r = frame.getBoundingClientRect(); if (!r.width || !r.height) return;
    var src = img.currentSrc || img.src; if (!src) return;
    var limit = frame.classList.contains('store-detail-hero') ? 0.55 : 0.3;
    var diff = Math.abs(Math.log((w / h) / (r.width / r.height)));
    var host = frame.classList.contains('rh-slide') ? frame : frame;
    host.style.setProperty('--rh-bg', 'url("' + src.replace(/"/g, '%22') + '")');
    host.classList.add('rh-blurbg');
    img.classList.add('rh-fitted');
    img.classList.toggle('rh-contain', diff > limit);
  }
  function scan(root) {
    var list = (root || document).querySelectorAll('img');
    for (var i = 0; i < list.length; i++) { if (list[i].complete && list[i].naturalWidth) fit(list[i]); }
  }
  function later() { clearTimeout(timer); timer = setTimeout(function () { scan(); }, 60); }

  document.addEventListener('load', function (e) { if (e.target && e.target.tagName === 'IMG') fit(e.target); }, true);
  window.addEventListener('resize', later);
  window.addEventListener('rh:data-ready', later);
  var view = document.getElementById('view');
  if (view && window.MutationObserver) new MutationObserver(later).observe(view, { childList: true, subtree: true });
  later();
})();
