/* Rani Hna — UI behaviours: theme, scroll state, reveal animations, connectivity. No API logic here. */
(function(){
'use strict';
var THEME_KEY='rh_theme', root=document.documentElement;
var stored=localStorage.getItem(THEME_KEY);
var theme=stored||(window.matchMedia&&matchMedia('(prefers-color-scheme: dark)').matches?'dark':'light');
function applyTheme(){
  root.dataset.theme=theme;
  var b=document.getElementById('themeToggle'); if(b){b.textContent=theme==='dark'?'☀':'☾';b.setAttribute('aria-pressed',String(theme==='dark'));}
  var m=document.querySelector('meta[name="theme-color"]'); if(m)m.content=theme==='dark'?'#0b1118':'#071b2b';
}
applyTheme();
document.addEventListener('DOMContentLoaded',function(){
  applyTheme();
  var b=document.getElementById('themeToggle');
  if(b)b.addEventListener('click',function(){theme=theme==='dark'?'light':'dark';localStorage.setItem(THEME_KEY,theme);applyTheme();});

  /* Modal close button (no inline handlers: keeps a strict Content-Security-Policy possible). */
  document.addEventListener('click', function (e) { if (e.target.closest('[data-close-modal]') && typeof closeModal === 'function') closeModal(); });

  /* On phones the language + theme controls live in the drawer so the header stays on one row. */
  var side=document.getElementById('sidebar'), sel=document.getElementById('languageSelect'), tb=document.getElementById('themeToggle'), acts=document.querySelector('.top-actions');
  if(side&&sel&&tb&&acts){
    var prefs=document.createElement('div'); prefs.className='drawer-prefs'; side.insertBefore(prefs,side.firstChild);
    var mq=matchMedia('(max-width:760px)');
    var place=function(){ if(mq.matches){prefs.appendChild(tb);prefs.appendChild(sel);} else {acts.insertBefore(sel,acts.firstChild);acts.insertBefore(tb,acts.firstChild);} };
    place(); (mq.addEventListener?mq.addEventListener('change',place):mq.addListener(place));
  }

  /* Header shadow once the page scrolls. */
  var tick=false;
  addEventListener('scroll',function(){if(!tick){tick=true;requestAnimationFrame(function(){document.body.classList.toggle('scrolled',scrollY>8);tick=false;});}},{passive:true});

  /* Staggered reveal for cards when they enter the viewport. */
  var reduce=matchMedia('(prefers-reduced-motion: reduce)').matches;
  var SEL='.store-card,.product-card,.service-card,.stat-card,.panel,.form-card,.featured-ad-card,.secondary-ad-card,.section-head,.store-detail-hero,.product-detail-layout,.empty';
  var io=('IntersectionObserver' in window&&!reduce)?new IntersectionObserver(function(es){
    es.forEach(function(e){if(e.isIntersecting){e.target.classList.add('in');io.unobserve(e.target);}});
  },{rootMargin:'0px 0px -6% 0px',threshold:.08}):null;
  function tag(scope){
    var els=scope.querySelectorAll?scope.querySelectorAll(SEL):[];
    var i=0; els.forEach(function(el){
      if(el.dataset.rh)return; el.dataset.rh='1';
      if(!io){return;}
      el.style.setProperty('--rh-delay',Math.min(i++,10)*55+'ms'); el.classList.add('rh-reveal'); io.observe(el);
    });
  }
  var view=document.getElementById('view');
  if(view){tag(view);new MutationObserver(function(){tag(view);}).observe(view,{childList:true,subtree:true});}
  /* Safety net: never leave content invisible if the observer misses something. */
  setTimeout(function(){document.querySelectorAll('.rh-reveal:not(.in)').forEach(function(el){var r=el.getBoundingClientRect();if(r.top<innerHeight*1.2)el.classList.add('in');});},1200);

  /* Connectivity feedback (uses the app's own toast). */
  function say(ar){if(typeof toast==='function')toast(ar);}
  addEventListener('offline',function(){say('تعذر الاتصال بالخادم');});
});
})();
