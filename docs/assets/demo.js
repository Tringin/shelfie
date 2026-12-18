// The fanned shortcut cards in "Try it": click one to see what it does.
(function () {
  const root = document.querySelector('[data-fan]');
  if (!root) return;

  const shortcuts = [
    { name: 'projects', kind: 'Go to Folder', group: 'Folders', usage: 'projects', note: 'Jump into your projects folder from anywhere.',
      code: 'projects() {\n  cd "$HOME/Projects" || return\n}', color: 'espresso' },
    { name: 'gac', kind: 'Run Command', group: 'Git', usage: 'gac "fix footer"', note: 'Add every change and commit it, in one go.',
      code: 'gac() {\n  git add -A && git commit -m "$*"\n}', color: 'caramel' },
    { name: 'killport', kind: 'Run Command', group: 'Network', usage: 'killport 3000', note: 'Stop whatever is blocking a port.',
      code: 'killport() {\n  lsof -ti tcp:"$1" | xargs kill\n}', color: 'latte' },
    { name: 'here', kind: 'Go to Folder', group: 'Finder', usage: 'here', note: 'Open the folder you are in, in Finder.',
      code: 'here() {\n  open "${1:-.}"\n}', color: 'cream' },
    { name: 'note', kind: 'Run Command', group: 'Everyday', usage: 'note buy coffee beans', note: 'Jot down a thought without leaving the terminal.',
      code: 'note() {\n  echo "$(date) $*" >> ~/notes.txt\n}', color: 'bean' },
    { name: 'update', kind: 'Run Command', group: 'System', usage: 'update', note: 'Update everything from Homebrew and tidy up.',
      code: 'update() {\n  brew update && brew upgrade && brew cleanup\n}', color: 'espresso' },
    { name: 'myip', kind: 'Run Command', group: 'Network', usage: 'myip', note: 'Show your public IP address.',
      code: 'myip() {\n  curl -s https://ifconfig.me; echo\n}', color: 'caramel' },
  ];

  const cards = root.querySelector('[data-cards]');
  const field = (k) => root.querySelector(`[data-${k}]`);

  shortcuts.forEach((s, i) => {
    const b = document.createElement('button');
    b.className = `swatch ${s.color}`;
    b.style.setProperty('--i', i);
    b.innerHTML = `<span>${s.name}</span><small>${s.group}</small>`;
    b.setAttribute('aria-label', `Show ${s.name}`);
    b.addEventListener('click', () => show(i));
    cards.appendChild(b);
  });

  function show(i) {
    const s = shortcuts[i];
    field('name').textContent = s.name;
    field('note').textContent = s.note;
    field('kind').textContent = s.kind;
    field('usage').textContent = s.usage;
    field('group').textContent = s.group;
    field('code').textContent = s.code;
    cards.querySelectorAll('.swatch').forEach((c, j) => c.classList.toggle('on', j === i));
  }

  show(0);
})();

// "A look inside": switch between the real screenshots.
(function () {
  const root = document.querySelector('[data-tour]');
  if (!root) return;
  const tabs = [...root.querySelectorAll('[data-shot]')];
  const shots = [...root.querySelectorAll('.tour-stage img')];
  function show(i) {
    tabs.forEach((t, j) => t.setAttribute('aria-selected', String(j === i)));
    shots.forEach((img, j) => img.classList.toggle('on', j === i));
  }
  tabs.forEach((t, i) => t.addEventListener('click', () => show(i)));
  root.querySelector('[role="tablist"]').addEventListener('keydown', (e) => {
    const i = tabs.findIndex((t) => t.getAttribute('aria-selected') === 'true');
    const next = e.key === 'ArrowDown' || e.key === 'ArrowRight' ? i + 1 : e.key === 'ArrowUp' || e.key === 'ArrowLeft' ? i - 1 : null;
    if (next === null) return;
    e.preventDefault();
    const n = (next + tabs.length) % tabs.length;
    show(n); tabs[n].focus();
  });
})();
