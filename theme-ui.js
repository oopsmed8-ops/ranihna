/* Small interaction layer for responsive navigation. Keeps existing app routing untouched. */
(()=>{
 const nav=document.querySelector('.mobile-nav');
 const drawer=document.querySelector('#sidebar');
 const menu=document.querySelector('#menuToggle');
 let lastY=window.scrollY||0, ticking=false;
 const updateNav=()=>{
  if(!nav||window.innerWidth>760)return;
  const y=window.scrollY||0,delta=y-lastY;
  if(y<90||delta<-8)nav.classList.remove('nav-hidden');
  else if(delta>10&&y>130)nav.classList.add('nav-hidden');
  lastY=y;ticking=false;
 };
 window.addEventListener('scroll',()=>{if(!ticking){ticking=true;requestAnimationFrame(updateNav)}},{passive:true});
 const syncDrawer=()=>document.body.classList.toggle('sidebar-open',!!drawer?.classList.contains('open'));
 menu?.addEventListener('click',()=>setTimeout(syncDrawer,0));
 document.addEventListener('click',e=>{
  if(drawer?.classList.contains('open')&&e.target===document.body){drawer.classList.remove('open');syncDrawer()}
  if(drawer?.classList.contains('open')&&e.target.closest('.nav-link'))syncDrawer();
 });
 document.addEventListener('keydown',e=>{if(e.key==='Escape'&&drawer?.classList.contains('open')){drawer.classList.remove('open');syncDrawer()}});
 const markActive=()=>{
  const page=(location.hash||'#home').slice(1);
  document.querySelectorAll('.mobile-nav [data-page]').forEach(b=>b.classList.toggle('active',b.dataset.page===page));
 };
 document.addEventListener('click',e=>{if(e.target.closest('[data-page]'))setTimeout(markActive,0)});
 window.addEventListener('hashchange',markActive);markActive();
})();
