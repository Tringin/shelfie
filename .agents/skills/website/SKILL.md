---
name: website
description: Change or preview the Shelfie website in docs/ (GitHub Pages with Jekyll), following the owner's design rules. Use for any change to docs/index.html, the docs layout, CSS, JS, screenshots or the sharing image.
---

# The website

GitHub Pages builds `main` /docs with Jekyll and serves it at https://zeaiso.github.io/shelfie/.
Pushing to main deploys it (after asking). Check the build with
`gh api repos/zeaiso/shelfie/pages/builds/latest --jq .status`.

## Files

| File | What it is |
|---|---|
| `docs/index.html` | The homepage, plain HTML (Jekyll leaves it alone) |
| `docs/_layouts/default.html` | Layout for every Markdown doc page: same header and footer as the homepage, side menu |
| `docs/_config.yml` | Jekyll settings, `permalink: pretty` gives clean URLs like `/faq/` |
| `docs/assets/site.css` | All styles, homepage and docs |
| `docs/assets/site.js` | Header hide on scroll, mobile menu, active section highlight |
| `docs/assets/demo.js` | Fanned shortcut cards and the "A look inside" screenshot tabs |
| `docs/assets/screens/*.png` | Real app screenshots, rounded with transparent corners |
| `docs/assets/og.png` | 1200x630 sharing image for link previews |
| `docs/*.md` | Doc pages (see `writing-docs`) |

The docs menu is a list in `_layouts/default.html` (`pages_nav`). A new doc page needs an entry there,
in `overview.md`, a README link, and "Next:" links that keep the reading order.

## Local preview

Jekyll runs with Homebrew Ruby and a user gem install:

```bash
cd docs && PATH=/opt/homebrew/opt/ruby/bin:$PATH ~/.local/share/gem/ruby/4.0.0/bin/jekyll serve --livereload
```

Open http://localhost:4000. Restart it after changing `_config.yml`. If the gem is missing:
`brew install ruby` then `gem install --user-install jekyll jekyll-relative-links jekyll-optional-front-matter jekyll-titles-from-headings`.
Stop the server when done if you started it.

## Design rules (the owner chose these, keep them)

* Palette from colorhunt: espresso `#6F5849`, latte `#A78B71`, caramel `#E5BF89`, cream `#F6EBCE`,
  on a near white page `#fffdf9`. Dark accents roast `#3b2c23`, bean `#2a1f19`.
* Fonts: Anton (big display words), DM Sans (text), Caveat (handwritten notes), JetBrains Mono (code).
* Hero: big TYPE / LESS words with the real app screenshot tilted between them, BURGY style.
* It should feel human, with heart: handwriting, sticky notes, the real story. Not generic AI landing pages,
  and not a copy of any reference site.
* **No** hover effects that move things (no lifting buttons). Only color or opacity changes.
* **No** numbering like 01, 02 or [ 1.0 ].
* **No** pill shaped tabs for active states. Active nav link: a small caramel dot. Docs menu: bold plus a thin line.
* **No** coffee jokes (the owner doesn't drink coffee). The note says "made for everyone who forgets ♡".
* Footer always at the bottom, also on short pages. Header hides on scroll down, shows on scroll up.
* Must work on every viewport: full screen hero and a hamburger menu on phones.
* No `.html` in links. Use relative links on the homepage (`faq/`) and `relative_url` in the layout.

## Checking your work

Look at it on desktop (1440 wide) and phone (390 wide) before saying it's done; screenshots in Safari's
Responsive Design Mode or a WebKit snapshot work. Scrolling behavior can't be checked from a snapshot,
so say so and ask the owner to scroll through.

## Screenshots of the app

The owner takes them (the app can't capture itself). Process: trim and round the corners, save to
`docs/assets/screens/` with a plain name. Never use one that shows other apps' names (for example an app
picker showing a specific IDE). Retina screenshots would be sharper; current ones are about 900px wide.
