# tably

A multiplatform TabNews client built on [Nebula](https://github.com/byescaleira/nebula) (foundation + architecture kit) and [Cosmos](https://github.com/byescaleira/cosmos) (SwiftUI design system). TabNews is [filipedechsamps/tabnews.com.br](https://github.com/filipedeschamps/tabnews.com.br) — a Brazilian tech content/forum platform.

This is the foundation: full API surface mapped, dev (Docker) + production environments, and an SPM monorepo where features depend only on domain protocols (never on Nebula/Networking directly). UI with Cosmos comes next.

## Architecture

```
App target Tably ─ composition root / DI, Cosmos root
        │
        ▼
Features ─ reducer / view-model / use-cases   (FeatureAuth · FeatureFeed · FeatureContent · FeatureProfile · FeatureSettings)
        │  deps: TablyDomain (+ Cosmos for UI) · NEVER import Nebula / TablyNetworking
        ▼
TablyDomain ─ protocols, value types, TablyEnvironment   (re-exports NebulaError)
        ▲
TablyNetworking ─ TablyEndpoint, TablyHTTPClient, interceptors, TabNews*Service   (Nebula-backed)
TablyInfra ─ KeychainSessionTokenStore, SwiftDataContentCache, TablyModelContainer   (Nebula + SwiftData)
```

Direction: **App → Features → Domain ← Networking/Infra**. Features depend only on `TablyDomain` protocols; the app injects concrete Nebula-backed implementations at the composition root. No feature names `Nebula`, `URLSession`, or `TablyNetworking` — that seam keeps features testable with fakes and lets the engine be swapped without touching feature code.

`NebulaError` is the single error type across all layers. `TablyDomain` re-exports Nebula (`@_exported import Nebula`) so features use `NebulaError` via `import TablyDomain` without naming Nebula.

## SPM layout

Eight local packages + one Xcode app target, all `// swift-tools-version: 6.2`, platforms iOS/macOS/tvOS/watchOS/visionOS `.v26`, Swift language mode v6.

| Package | Role |
|---|---|
| `TablyDomain` | Protocols (`AuthService`, `UserService`, `ContentService`, `ContentTreeService`, `TabCoinService`, `ActivationService`, `EmailConfirmationService`, `RecoveryService`, `AdvertisementService`, `HealthService`, `SessionTokenStore`, `ContentCacheStore`) + value types (`User`, `Session`, `Content`, `Token`, `Advertisement`, `HealthStatus`, `AnalyticsPoint`, `Pagination`, queries/bodies) + `TablyEnvironment`. |
| `TablyNetworking` | `TablyEndpoint` (one case per route), `TablyHTTPClient` (Nebula-backed transport), `TablySessionInterceptor` (cookie auth), `TabNews*Service` impls, TabNews error → `NebulaError` mapping, tolerant ISO8601 codec. |
| `TablyInfra` | `KeychainSessionTokenStore` (NebulaKeychain), `SwiftDataContentCache` + `CachedContent`/`CachedUser` models, `TablyModelContainer` factory. |
| `FeatureAuth` · `FeatureFeed` · `FeatureContent` · `FeatureProfile` · `FeatureSettings` | One per screen: pure reducer + `@Observable` view-model + use-cases + SwiftUI stub. Depends only on `TablyDomain` (+ Cosmos for the later UI phase). |

## Setup

### Prerequisites

- Xcode 26+ (Swift 6.2 toolchain)
- [XcodeGen](https://github.com/yonaskolb/XcodeGen) — `brew install xcodegen`
- Node.js LTS v22+ and Docker (Engine + Compose v1.29.2+) — only for the local TabNews backend

### Generate the Xcode project

The `.xcodeproj` is gitignored and regenerated from `project.yml`:

```sh
xcodegen generate
```

### Local backend (Docker)

```sh
scripts/dev/tabnews-up.sh      # clone + .env + npm install + npm run dev (blocking)
```

This brings up the TabNews stack on localhost: `postgres_dev` :54320, `mailcatcher` :1025/:1080, `umami` :3001, Next.js :3000 (API at `/api/v1`).

**Seed users (activated):** `admin@admin.com` / `password` (admin, all features) · `user@user.com` / `password` (regular). Register a new user at `http://localhost:3000/cadastro`; activation emails appear at `http://localhost:1080`.

Re-seed the database (e.g. after wiping the postgres volume):

```sh
scripts/dev/tabnews-reset.sh
```

## Schemes

| Scheme | Config | Environment |
|---|---|---|
| `Tably (Local)` | Debug → `Config/Secrets.local.xcconfig` | `http://localhost:3000/api/v1` (ATS localhost exception) |
| `Tably (Production)` | Release → `Config/Secrets.prod.xcconfig` | `https://www.tabnews.com.br/api/v1` (HTTPS-only) |

`Config/Secrets.local.xcconfig` is gitignored (machine-local). `Config/Secrets.prod.xcconfig` is checked in. Values flow into `Info.plist` via `$(TABNEWS_API_BASE)` / `$(TABNEWS_WEB_BASE)` / `$(TABNEWS_ENV_NAME)`, which the app reads at launch to construct a `TablyEnvironment`.

## Build & test the packages

```sh
for p in TablyDomain TablyNetworking TablyInfra FeatureAuth FeatureFeed FeatureContent FeatureProfile FeatureSettings; do
  (cd "Packages/$p" && swift test)
done
```

## Feature isolation invariant

Features must never name the networking/infra layers:

```sh
grep -rn "import Nebula"        Packages/Feature*/Sources   # must be empty
grep -rn "import TablyNetworking" Packages/Feature*/Sources # must be empty
grep -rn "import TablyInfra"    Packages/Feature*/Sources   # must be empty
```

## Research

The exhaustive TabNews API map and architecture notes live in `docs/research/` (`tabnews-api.md`, `architecture.md`, `nebula.md`, `cosmos.md`) — the source of truth for the wire format and route behavior.