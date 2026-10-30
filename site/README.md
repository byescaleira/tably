# Tably site

Static site for https://tably.byescaleira.com: the landing page, the docs, Privacy, Terms and Support, in 10 languages. Plain HTML, CSS and JS, no build step. Spec: `docs/site.md`.

## Run locally

```sh
node scripts/site-server.mjs          # http://127.0.0.1:4173
PORT=4183 node scripts/site-server.mjs
```

The server answers like production: `/privacy` serves `privacy.html`, `/docs` serves `docs/index.html`, and it sends the same CSP and security headers as the Caddy block. Add `?locale=pt-BR` (or `es-ES`, `de-DE`, `fr-FR`, `it-IT`, `ja-JP`, `ko-KR`, `zh-CN`, `ru-RU`) to see a language.

## Files

- `index.html`, `app.js`: the landing page, its feature tabs, tip filters and Lottie animations.
- `docs/*.html`, `docs.css`, `docs.js`: the docs, with sidebar search, drawer and "On this page".
- `privacy.html`, `terms.html`, `support.html`: legal pages and support.
- `style.css`: tokens (light and dark, Tably sky blue as `--tint`, Bricolage Grotesque as `--font-emphasis` and the system font as `--font-body`) and every shared component.
- `fonts/`: Bricolage Grotesque (`BricolageGrotesque.woff2`, SIL OFL 1.1 in `OFL.txt`), the same file as the byescaleira-workspace app template.
- `llms.txt`: a plain summary of Tably and its pages for AI assistants, written only from the store copy, the privacy page and the docs.
- `i18n.js`, `i18n/<lang>.json`: languages, number and date formatting, and the App Store link (`appStore` at the top).
- `animations/`: the app's Lottie files from `scripts/animations`.
- `vendor/lottie_light-5.12.2.min.js`: the Lottie player, served from the site itself (no third-party requests).
- `assets/`: app icon (light and dark) and favicon.

## Text and translations

1. Edit the English text in the HTML (every visible string has a `data-i18n*` key).
2. `python3 scripts/site-i18n.py extract` updates `i18n/en.json`.
3. Update the same keys in the other nine `i18n/*.json` files.
4. `python3 scripts/site-i18n.py check` must report `problems: 0`.

The docs sidebar is repeated in every `docs/*.html`; change it in all pages together.

## Publish

From the `development` branch only:

```sh
rsync -a --delete --exclude '*.test.mjs' --exclude '.DS_Store' --exclude '_upload' --exclude 'README.md' site/ root@<vps>:/opt/tably-site/public/
for u in / /docs /docs/feed /privacy /terms /support; do curl -s -o /dev/null -w "$u %{http_code}\n" https://tably.byescaleira.com$u; done
```

Caddy setup and the rest of the release checklist are in `docs/site.md`.
