<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/readme/header-dark.svg">
  <img src="docs/readme/header-light.svg" alt="Tably. TabNews, native on every Apple screen" width="100%">
</picture>

<p align="center">
<img alt="Status" src="https://img.shields.io/badge/status-under%20construction-D9480F?labelColor=232227">
<img alt="Platforms" src="https://img.shields.io/badge/platforms-iOS%20%7C%20iPadOS%20%7C%20macOS%20%7C%20tvOS%20%7C%20visionOS-D9480F?labelColor=232227">
<img alt="Swift" src="https://img.shields.io/badge/swift-6-F05138?labelColor=232227&logo=swift&logoColor=white">
<img alt="Languages" src="https://img.shields.io/badge/languages-10-D9480F?labelColor=232227">
<img alt="License" src="https://img.shields.io/badge/license-MIT-D9480F?labelColor=232227">
</p>

<p align="center">
Tably is an unofficial TabNews client, native on every Apple screen.<br>
Read, vote and post on TabNews from iPhone, iPad, Mac, Apple TV and Apple Vision Pro, without the browser.
</p>

<p align="center">
<a href="#-what-it-is-for">What it is for</a> · <a href="#-status">Status</a> · <a href="#-running-it">Running it</a> · <a href="#-operations">Operations</a> · <a href="#-documents">Documents</a>
</p>

## <picture><source media="(prefers-color-scheme: dark)" srcset="docs/readme/mark-dark.svg"><img src="docs/readme/mark-light.svg" alt="" width="24"></picture> What it is for

[TabNews](https://www.tabnews.com.br) is a Brazilian tech community that lives on a website. Tably is for people who already read it and want a native app: the session stays in the Keychain, posts stay readable offline, and the same app runs on five Apple platforms. Tably reads and writes TabNews only through its public API.

- **Read.** The Feed by Relevant or Recent, posts in Tably's own Markdown reader, comment trees and public profiles. TabNews links open inside the app.
- **Take part, for free.** Sign in, vote with TabCoins, comment, publish, edit and delete. New accounts are created on the TabNews website, inside the app.
- **Five tabs.** Home, Feed, Library, Settings and Search, with Trending topics in Search.
- **Sources.** RSS and Atom feeds next to TabNews, with OPML import. Free includes 3 sources.
- **Translate and stay safe.** Posts and comments translate on the device with Apple's Translation framework. Hide posts and block people.
- **Apple TV reads only.** It signs in through a nearby iPhone or iPad. Voting, commenting and publishing stay on iPhone, iPad and Mac.
- **Tably Pro.** Monthly or yearly, with a one-week free trial: saved posts to read offline, the Library in iCloud, muted words and topics, exclusive icons and reading themes, and unlimited sources. Listening to posts is built but stays behind the `voices` flag, off by default.

## <picture><source media="(prefers-color-scheme: dark)" srcset="docs/readme/mark-dark.svg"><img src="docs/readme/mark-light.svg" alt="" width="24"></picture> Status

Under construction. Not on the App Store yet.

| | |
| --- | --- |
| Version | 1.0.0, tagged `v1.0.0`. The app record exists in App Store Connect, but the build has not been sent for review |
| Platforms | iOS, iPadOS, macOS, tvOS and visionOS 26, from one app target. iOS 27 features sit behind `#available` |
| Built with | Swift 6, SwiftUI, SwiftData, CloudKit, StoreKit, Translation, [byescaleira-kit](https://github.com/byescaleira/byescaleira-kit) |
| Languages | English, Portuguese (Brazil), Spanish, German, French, Italian, Japanese, Korean, Simplified Chinese, Russian |
| Website | Source in `site/`, for tably.byescaleira.com |
| Owner | byescaleira |
| License | [MIT](LICENSE) |

## <picture><source media="(prefers-color-scheme: dark)" srcset="docs/readme/mark-dark.svg"><img src="docs/readme/mark-light.svg" alt="" width="24"></picture> Running it

1. Open `Tably.xcworkspace` in Xcode 27.
2. Run the `Production` scheme for the app, with local purchases from `Tably.storekit`. `Sandbox` uses the App Store sandbox. `TablyKitTests`, `TablyStoreTests` and `TablyUITests` run the package, StoreKit and interface tests.
3. byescaleira-kit is a private package. The scripts fetch it with the `byescaleira` GitHub account through `scripts/kit-access.sh`.
4. Before a commit, run the checks:

```sh
scripts/verify.sh --quick       # build for iOS and the affected tests
scripts/verify.sh --full        # lint, every platform, all tests and the audit
scripts/build.sh Debug          # ios, macos, tvos and visionos, or name one
scripts/test.sh --affected      # only the targets your changes touch
scripts/format.sh
scripts/lint.sh
node scripts/site-server.mjs    # the site on port 4173
```

## <picture><source media="(prefers-color-scheme: dark)" srcset="docs/readme/mark-dark.svg"><img src="docs/readme/mark-light.svg" alt="" width="24"></picture> Operations

- **App builds.** Xcode Cloud builds the app with the hooks in `ci_scripts/`. `MARKETING_VERSION` is the `CHANGELOG.md` version, and each build sent to the store gets a `vX.Y.Z` tag.
- **Site.** Static HTML, CSS and JavaScript in `site/`, with no build step. Caddy serves it from the VPS ([docs/site.md](docs/site.md)).
- **Admin.** A Node 22 panel in `admin/` edits the remote flags and the minimum app versions in the public CloudKit database. It runs in Docker on the VPS, behind Caddy at `/admin` ([admin/README.md](admin/README.md)).
- **Secrets.** Only on the VPS (`.env` and `secrets/`). Never in the repository.
- **Data.** The session token stays in the Keychain and the reading cache in SwiftData on the device. The `iCloud.tably` container holds the public flags and minimum versions, and, with Tably Pro, the Library in the person's private iCloud. Nothing the person does goes to a server of ours.

## <picture><source media="(prefers-color-scheme: dark)" srcset="docs/readme/mark-dark.svg"><img src="docs/readme/mark-light.svg" alt="" width="24"></picture> Documents

| Document | What it holds |
| --- | --- |
| [All documents](docs/README.md) | The index of `docs/` |
| [Brief](docs/brief.md) | The problem, the audience, the promise and the store name |
| [Roadmap](docs/roadmap.md) | The phases up to 1.0 |
| [Architecture](docs/architecture.md) | The app target, the `TablyKit` package and its modules |
| [Decisions](docs/adr/README.md) | Architecture decision records; the history before them is in [decisions.md](docs/decisions.md) |
| [Tably Pro](docs/pro.md) | The Pro spec, kept as history; canvas TBL-013 in `spdd/` is current |
| [Validation](docs/validation.md) | The checks before a release, automatic and on devices |
| [Backlog](docs/backlog.md) | What is left, by priority |
| [Changes](spdd/README.md) | Analyses, canvases and reviews |
| [Changelog](CHANGELOG.md) | Every version |
| [Agents](AGENTS.md) | Rules for coding agents |

The documents in `docs/` are in English. The change history in `spdd/`, the research and evidence records and `AGENTS.md` stay in Portuguese, as they were written.

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/readme/footer-dark.svg">
  <img src="docs/readme/footer-light.svg" alt="byescaleira" width="100%">
</picture>

<p align="center"><sub>Part of <a href="https://byescaleira.com">byescaleira</a></sub></p>
