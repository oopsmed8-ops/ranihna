/* Rani Hna — mobile app download links.
   Links come from RH_CONFIG.APP_DOWNLOAD (config.js) and are accepted only if they are https://github.com/... */
(function () {
  'use strict';
  var DEFAULTS = {
    apk: 'https://github.com/oopsmed8-ops/ranihna-app/releases/latest/download/Rani_Hna.apk',
    release: 'https://github.com/oopsmed8-ops/ranihna-app/releases/latest'
  };
  var cfg = (window.RH_CONFIG && window.RH_CONFIG.APP_DOWNLOAD) || {};
  function safe(u) {
    try { var x = new URL(String(u || '').trim()); return x.protocol === 'https:' && x.hostname === 'github.com' && !x.username ? x.href : ''; }
    catch (e) { return ''; }
  }
  var links = window.RH_APP_LINKS = { apk: safe(cfg.apk) || DEFAULTS.apk, release: safe(cfg.release) || DEFAULTS.release };
  function fill() {
    var nodes = document.querySelectorAll('[data-app-dl]');
    for (var i = 0; i < nodes.length; i++) {
      var k = nodes[i].getAttribute('data-app-dl');
      if (links[k]) nodes[i].setAttribute('href', links[k]);
    }
  }
  if (document.readyState === 'loading') document.addEventListener('DOMContentLoaded', fill); else fill();
})();
