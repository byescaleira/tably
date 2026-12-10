# Tably site

The public site at `https://tably.byescaleira.com`: the page that sells the app, the documentation, the legal pages and support. It follows `launch-site-and-support.md` from byescaleira-sdd, with the Cashly site as the reference. Source in `site/`, no build: hand-written HTML, CSS and JS.

## Pages

| URL | File | Content |
| --- | --- | --- |
| `/` | `index.html` | Landing page that sells the app (below) |
| `/docs` and `/docs/<slug>` | `docs/index.html` and `docs/<slug>.html` | GitBook-style documentation, 19 pages |
| `/privacy` | `privacy.html` | "Data Not Collected" and every network exit of the app |
| `/terms` | `terms.html` | Standard Apple EULA plus Tably's notes (unofficial client, TabNews content, subscription) |
| `/support` | `support.html` | `support@byescaleira.com` and the most common questions |

Tably has no Web companion: the template's `/app` and `/link` pages, the `web-*.js`, `web.css`, `web-crypto*` and the `vendor/qrcode` are gone.

## Landing (`index.html`)

In the order of the reference:

1. Fixed navigation with Features, Devices, Tips, Pricing, Docs and "Get Tably".
2. Hero: "TabNews, native on every Apple screen.", the supporting line (unofficial and transparent), App Store and "See how it works", the price note and the chips for the 5 platforms, all in 1.0. The iPhone in CSS shows the real Feed (title with the TabNews/Sources menu, rows with author, title, source, ▲ tabcoins and comments, the tab bar Home, Feed, Library, Settings and the separate Search).
3. Numbers strip: 0 servers of ours, free to read, rate, comment and publish, 5 platforms, 10 languages.
4. "Every screen" (`#devices`): Mac with the Feed and the post in the wide column, iPad with the Library (Read, with progress) and a translated post, and Apple TV reading in two pages ("Pages 1–2 of 6").
5. Tabbed explorer (`#features`, `role="tab"`, arrows, Home and End): Feed and reading, Taking part with TabCoins, Library and Home, Sources (RSS), Trending and Translate, each with the app's Lottie animation and a piece of a real screen.
6. Comparison with the site in Safari, an RSS reader and the other TabNews apps (the competitor table from `brief.md`, only with what already exists; widgets and Shortcuts stay out until phase 12).
7. Tips taken from the app's guides, filterable (Reading, Joining in, Your feed).
8. Free × Pro (`#pricing`): the two cards, with R$ 14.90 per month or R$ 99.90 per year and 7 days free, and the table with the same rows as the paywall (`PaywallComparison`). Listen stays out of the table while the `voices` flag is off; in the docs it appears as "Coming soon".
9. Frequently asked questions (unofficial, account, privacy, cancel, Apple TV, offline, languages).
10. Final call and footer with "© 2026 Rafael Escaleira", Docs, Support, Privacy, Terms and the language selector. No video, no music credit, no reviews.

The post content in the mockups stays in Portuguese, as on TabNews; only the interface texts are translated.

## Documentation (`docs/`)

- **Layout:** top bar with the brand, "Docs", the search and "Get Tably"; sidebar with the sections; the article; "On this page" on the right from 1200 px; previous and next at the end. Below 960 px the sidebar becomes a drawer (menu button, Esc closes, focus returns to the button).
- **Search:** filters the sidebar in the browser by page title and section titles (kept hidden in each item, already translated), ignoring accents and case. `/` focuses the search, Enter opens the first result, ↓ goes to the list.
- **Sections and pages:** Get started (Getting started), Reading (feed, posts), Joining in (account, tabcoins, publishing), Your Tably (library, sources, trending, translation, safety), Tably Pro (pro, offline, filters, appearance), Devices (apple-tv, mac-ipad), Help (privacy, troubleshooting).
- **Static:** each page is a complete HTML file. When you change the sidebar, change all 19 pages together (each item's text is the same key in all of them). `docs.css` and `docs.js` serve only the docs.

## Brand and design

- **Tably color: sky blue.** `--sky` is `#2477B8` in light and `#5AB0EA` in dark, and `--tint` points to it. Buttons, links, selected tab, hero highlights, the "Tably" column and the `tint` layers of the Lottie files use `--tint`. Orange (`--orange`) is only a color of the retro palette, shared with the other apps in the portfolio.
- **Pro in mustard** (`--pro: var(--mustard)`), as in the app.
- **AA contrast:** white text on the light blue button (4.8:1); in dark, the `#5AB0EA` button takes near-black text (`--on-tint`). Text in an accent color uses `--tint-text` or mixes the palette color with `--label` (72%), to pass 4.5:1 in both modes.
- **Tokens** in `style.css` (`:root` and `prefers-color-scheme: dark`), Bricolage Grotesque for emphasis (`--font-emphasis`, `site/fonts/`, the same as the byescaleira-workspace template) and the system font for the body (`--font-body`), visible focus, `prefers-reduced-motion` respected and a layout that works from 360 px.
- **Devices in CSS** with `container-type` and `cqw`; no screen images.
- **Lottie** from the app (`site/animations`, a copy of `scripts/animations` plus `pro.json` from `feature/pro`), recolored by layer name (`tint`, `ink`, `paper`, `mustard`, `olive`, `denim`…) and stopped on the last frame with "Reduce Motion". `lottie_light` 5.12.2 lives in `site/vendor/lottie_light-5.12.2.min.js` and is served by the site itself (sha512 `Pe5arL9TnWlLgXT1VY0d50tfo6J9bh0qM7irYJuACQcGz7mbIahBXZmNeav+46mTQBtPY170Vi89KDa4kd4QVg==`). The site makes no request to third parties.
- **`llms.txt`:** the summary of Tably and its pages for AI assistants, with only facts from the store, privacy and the documentation.
- **Icons** in `site/assets` (`icon.png`, `icon-dark.png`, `favicon.png`), swapped by color scheme.

## Languages

- The app's 10: `en`, `pt-BR`, `es`, `de`, `fr`, `it`, `ja`, `ko`, `zh-Hans`, `ru`, one JSON per language in `site/i18n/` with the same keys (`home.*`, `mock.*`, `common.*`, `privacy.*`, `terms.*`, `support.*`, `docs.*`).
- `?locale=` wins, then the browser, then English (`i18n.js`). The HTML stays in English and works without JS. `i18n.js` also translates `placeholder`.
- `python3 scripts/site-i18n.py extract` generates `en.json` from all pages, including `docs/*.html`; `python3 scripts/site-i18n.py check` checks the other nine: keys, `{placeholders}` and whole tags with attributes, refusing `script`, `img`, `style`, `on*=` and `javascript:` in the translations.
- `<html lang>`, numbers and dates stay in English until the translation arrives; if the JSON fails, the page stays whole in `en-US` (after 800 ms it appears in English and switches when the translation arrives).
- Fixed terms: TabNews, TabCoins, TabCash, Tably Pro. Tab and button names follow the `Localizable.xcstrings` of each language. The translated legal pages state that the English version prevails.

## App Store link

App "Tably: Tech News Reader", Apple ID `6826722117`: `https://apps.apple.com/app/id6826722117`, with no parameters. The `appStore` constant at the top of `site/i18n.js` is applied to every `a[data-app-store]`; the `href`s in the HTML repeat the same address for people who open it without JS. Every page has `<meta name="apple-itunes-app" content="app-id=6826722117">` (the Safari banner on iPhone and iPad).

Prices (`data-price`) come from the language's `Intl.NumberFormat` with the BRL currency, such as `R$ 14,90` in pt-BR and `R$14.90` in English.

In `Info.plist`, `TablyWebsiteURL` = `https://tably.byescaleira.com`, `TablyHelpURL` = `…/docs`, `TablyPrivacyURL` = `…/privacy`, `TablyTermsURL` = `…/terms`, `TablyAppStoreID` = `6826722117` and `TablySupportEmail` = `support@byescaleira.com` (user's decision; today they are empty).

## Where it runs

- Static files in `/opt/tably-site/public` on the VPS, served by the host's Caddy.
- Published by `rsync` from `development` (never from a `feature/*`), without tests, `.DS_Store` or `site/README.md`:

```sh
rsync -a --delete --exclude '*.test.mjs' --exclude '.DS_Store' --exclude '_upload' --exclude 'README.md' site/ root@<vps>:/opt/tably-site/public/
for u in / /docs /docs/feed /privacy /terms /support; do curl -s -o /dev/null -w "$u %{http_code}\n" https://tably.byescaleira.com$u; done
```

- No `.well-known/apple-app-site-association`: the app has no associated domains. If it ever gets universal links, the file comes back together with `applinks:` in the app.

## Caddy block

Check the block on the VPS before editing (`vps-operations.md`). No `/bridge/*`, because Tably has no bridge. The static site sits in its own `handle`, so its headers (CSP and the rest) do not reach `/admin`. `handle /admin*` only serves when the `tably-admin` container is up (`admin/README.md`: remote flags and versions in public CloudKit); the admin's "Bridge" screen is a template leftover. Later, the admin may move to its own subdomain (for example `admin.tably.byescaleira.com`), separating its origin from the site's.

```
tably.byescaleira.com {
	encode zstd gzip
	header {
		Strict-Transport-Security "max-age=31536000; includeSubDomains"
		X-Content-Type-Options "nosniff"
		-Server
	}
	handle /admin* {
		reverse_proxy 127.0.0.1:3120
	}
	handle {
		root * /opt/tably-site/public
		try_files {path} {path}.html {path}/index.html
		file_server {
			hide .DS_Store README.md *.test.mjs
		}
		header {
			Content-Security-Policy "default-src 'none'; script-src 'self'; style-src 'self' 'unsafe-inline'; img-src 'self'; font-src 'self'; connect-src 'self'; worker-src blob:; base-uri 'none'; form-action 'none'; frame-ancestors 'none'; object-src 'none'"
			Referrer-Policy "strict-origin-when-cross-origin"
			Permissions-Policy "camera=(), microphone=(), geolocation=(), payment=(), usb=()"
			Cross-Origin-Opener-Policy "same-origin"
			X-Frame-Options "DENY"
			?Cache-Control "public, max-age=300"
		}
	}
	log {
		output file /var/log/tably-site-access.log {
			roll_size 50mb
			roll_keep 5
			roll_keep_for 720h
		}
		format json
	}
}
```

- `{path}/index.html` makes `/docs` answer directly with `docs/index.html`, without the redirect to `/docs/` from `file_server`.
- Logs are kept for 30 days at most (`roll_keep_for 720h`), as the privacy policy says.
- The local `scripts/site-server.mjs` sends the same headers (CSP included), hides the same files and follows the same URL rule, so a CSP violation shows up in the console already in the local test.
