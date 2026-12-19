// Header: hides while you scroll down, comes back when you scroll up,
// highlights the section you are in, and opens the menu on small screens.
(function () {
  const bar = document.querySelector('[data-bar]');
  if (!bar) return;
  const button = bar.querySelector('[data-menu]');
  // Only react to real scrolling, not tiny jitters: hide after 24px down, show after 12px up.
  let lastY = window.scrollY;
  let travel = 0;
  let ticking = false;

  function update() {
    ticking = false;
    const y = Math.max(0, window.scrollY);
    const delta = y - lastY;
    lastY = y;
    bar.classList.toggle('solid', y > 20);
    if (document.body.classList.contains('menu-open')) return;
    if (y < 120) { bar.classList.remove('away'); travel = 0; return; }
    if ((delta > 0) !== (travel > 0)) travel = 0;
    travel += delta;
    if (travel > 24) bar.classList.add('away');
    else if (travel < -12) bar.classList.remove('away');
  }
  window.addEventListener('scroll', () => {
    if (!ticking) { ticking = true; requestAnimationFrame(update); }
  }, { passive: true });
  update();

  function setMenu(open) {
    document.body.classList.toggle('menu-open', open);
    button.setAttribute('aria-expanded', String(open));
    button.setAttribute('aria-label', open ? 'Close menu' : 'Open menu');
    bar.classList.remove('away');
  }
  button.addEventListener('click', () => setMenu(!document.body.classList.contains('menu-open')));
  bar.querySelectorAll('.mobile-menu a').forEach((a) => a.addEventListener('click', () => setMenu(false)));
  document.addEventListener('keydown', (e) => { if (e.key === 'Escape') setMenu(false); });
  window.matchMedia('(min-width: 901px)').addEventListener('change', (e) => { if (e.matches) setMenu(false); });

  // Highlight the section on screen. Only for links to sections on this page.
  const links = [...bar.querySelectorAll('a[href*="#"]')].filter((a) => a.pathname === location.pathname);
  const sections = [...new Set(links.map((a) => a.hash))].map((h) => document.querySelector(h)).filter(Boolean);
  if (!sections.length || !('IntersectionObserver' in window)) return;
  const visible = new Set();
  const observer = new IntersectionObserver((entries) => {
    entries.forEach((e) => (e.isIntersecting ? visible.add(e.target.id) : visible.delete(e.target.id)));
    const current = sections.find((s) => visible.has(s.id));
    links.forEach((a) => a.classList.toggle('active', !!current && a.hash === '#' + current.id));
  }, { rootMargin: '-45% 0px -50% 0px' });
  sections.forEach((s) => observer.observe(s));
})();

// On phones the docs menu scrolls sideways: bring the current page into view.
(function () {
  const side = document.querySelector('.doc-side');
  const current = side && side.querySelector('[aria-current="page"]');
  if (current && side.scrollWidth > side.clientWidth) {
    side.scrollLeft = current.offsetLeft - (side.clientWidth - current.offsetWidth) / 2;
  }
})();

// Footer: link groups are an accordion on phones (closed to start) and plain open columns elsewhere.
(function () {
  const groups = document.querySelectorAll('.foot-group');
  if (!groups.length) return;
  const phone = window.matchMedia('(max-width: 640px)');
  const apply = () => groups.forEach((g) => { g.open = !phone.matches; });
  apply();
  phone.addEventListener('change', apply);
})();
