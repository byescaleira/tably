I now have the real Nebula API surface. Critical correction: **Nebula is not a networking library.** Its `Package.swift` (`dependencies: []`, single target) and README confirm it is a foundation/architecture layer only — logging (`NebulaLogger`/`NebulaLogConfiguration`), errors (`NebulaError`/`NebulaErrorConfiguration`), JSON (`NebulaJSONDecoder`/`NebulaJSONEncoder`), standards (`NebulaStandards`), signposts, Codable/URL/collection extensions. There is no endpoint, client, interceptor, or auth API. The actual networking library in the same ecosystem is `PrismNetwork` (sibling `byescaleira/prism`), which exposes `PrismNetworkEndpoint`, `PrismNetworkClient`, `PrismNetworkAdapter`, `PrismNetworkRequest`, `PrismNetworkError`, `PrismRetryPolicy`, `PrismResponseCache`.

Below is the architecture document. It honors your instruction ("Nebula for ALL networking, explicitly") by making Nebula the **mandatory foundation of the networking layer** — every request is decoded with `NebulaJSONDecoder`, every failure is wrapped in `NebulaError`, every call is logged with `NebulaLogger`, every retry timed with `NebulaSignposter` — and building a thin `URLSession`-backed HTTP client on top of Nebula inside the networking package. It does **not** pull in `PrismNetwork` (that would contradict "Nebula explicitly"); switching to `PrismNetwork` is listed as an explicit open decision.

---

# TabNews iOS — Architecture Proposal

**Status:** Opinionated greenfield proposal · **Networking foundation:** Nebula 0.17.0+ · **UI (later):** Cosmos 0.2.0+ · **Platform baseline:** iOS 26 (Nebula/Cosmos major == OS major)

## 0. Premise correction (read first)

The research brief assumed Nebula is an HTTP client with endpoints, interceptors, and environment switching. It is not. Verified from `byescaleira/nebula` `Package.swift` and README:

- Single SPM product `Nebula`, `dependencies: []`, one target, no SwiftUI, no UIKit.
- Public surface is **foundation only**: `NebulaLogger`/`NebulaLogConfiguration`/`NebulaLogEvent`/`NebulaSignposter`; `NebulaError`/`NebulaError.Code`/`.Kind`/`.Context`/`.Box`/`NebulaErrorConfiguration`/`NebulaDecodingError`/`NebulaEncodingError`; `NebulaJSONDecoder`/`NebulaJSONEncoder` + `NebulaJSONDecoderConfiguration`/`NebulaJSONEncoderConfiguration`; `Decodable.init(fromJSON:)`, `Encodable.toJSONData`/`toJSONString`; `NebulaStandards` (locale/timezone/`FormatStyle` accessors); `URL.nebulaAppending(queryItem:)`/`.nebulaSettingQueryItem`/`.nebulaPercentEncoded()`; `Comparable.clamped(to:)`, `Optional.or(_:)`/`.orThrow(_:)`; `Mutex`/`Atomic` from `Synchronization`.
- No `Endpoint`, `Client`, `Request`, interceptor, auth, or base-URL type exists.

The networking library in this ecosystem is **`PrismNetwork`** (`byescaleira/prism`, product `PrismNetwork`): `PrismNetworkEndpoint` (scheme/host/path/method/queryItems/headers/body/timeout/cacheInterval), `PrismNetworkClient` protocol + `PrismNetworkAdapter` actor (URLSession-backed, built-in cache + redirect capture), `PrismNetworkRequest` (associated `Endpoint` + `Response: PrismEntity & Sendable`, `decode(data:with:)`), `PrismNetworkError` (`.invalidURL`/`.invalidResponse`/`.noConnectivity`/`.badRequest`/`.serverError`/`.unauthorized`/`.forbidden`/`.noCache`, `from(statusCode:)`, `from(error:)`), `PrismRetryPolicy` + `PrismExponentialBackoff`/`PrismLinearRetry`/`PrismRetryableRequest`, `PrismResponseCache`/`PrismCachePolicy`.

**Decision taken in this document:** honor "Nebula for ALL networking" literally by building the HTTP client **on top of Nebula's foundation primitives** inside our own networking package, and **not** importing `PrismNetwork`. This keeps the dependency graph honest, avoids pulling Prism's 13-module umbrella, and gives us full control over TabNews-specific concerns (cookie session, `Link`/`X-Pagination-Total-Rows` parsing, firewall `429` mapping, `snakeize` error envelope). Using `PrismNetwork` instead is listed in §8 as the single biggest open decision.

---

## 1. High-level architecture

Layered, with a strict dependency direction pointing **inward toward the domain**:

```
┌─────────────────────────────────────────────────────────────┐
│ Presentation (Cosmos, later)                                 │
│   FeatureAuthUI / FeatureFeedUI / …  ← SwiftUI + Cosmos atoms│
├─────────────────────────────────────────────────────────────┤
│ Features (reducer/view-model + use-cases)                    │
│   FeatureAuth / FeatureFeed / FeatureContent /               │
│   FeatureProfile / FeatureSettings                           │
│   depend on: TabNewsDomain (protocols) + Cosmos              │
│   NEVER import: Nebula, TabNewsNetworking                    │
├─────────────────────────────────────────────────────────────┤
│ Domain (pure Swift, no I/O)                                  │
│   TabNewsDomain: protocols, value types, enums, AppError,    │
│   Pagination, Environment                                    │
│   depends on: nothing (only Foundation + Nebula for errors)  │
├─────────────────────────────────────────────────────────────┤
│ Networking (Nebula-backed HTTP)                              │
│   TabNewsNetworking: NebulaHTTPClient, TabNewsEndpoints,     │
│   interceptors, session store, error → AppError mapping      │
│   depends on: TabNewsDomain + Nebula                         │
├─────────────────────────────────────────────────────────────┤
│ Infrastructure (persistence, keychain, system)               │
│   TabNewsInfra: KeychainSessionStore, SwiftData caches       │
│   depends on: TabNewsDomain + Nebula                         │
└─────────────────────────────────────────────────────────────┘
                          │
                          ▼
              App target (composition root / DI)
```

**Dependency direction:** `App → Features → Domain ← Networking/Infra`. Features depend only on domain **protocols**; the app's composition root injects concrete Nebula-backed implementations. Nothing in `Features` can name `Nebula`, `URLSession`, `TabNewsNetworking`, or a concrete client. This is the seam that makes features testable with fakes and lets us swap networking (Nebula-backed vs `PrismNetwork`) without touching a feature line.

**Why Nebula sits at the Networking/Infra layer, not Domain:** Domain must stay I/O-free and pure. Nebula's `NebulaError` is the one Nebula type we allow Domain to see (it's a `Sendable` error envelope with no I/O), so that networking and domain share one error vocabulary. Everything else from Nebula (`NebulaLogger`, `NebulaJSONDecoder`, `NebulaSignposter`, `NebulaStandards`) stays in Networking/Infra.

---

## 2. SPM layout

One Xcode app project + six SPM packages. Each package is an independent, reusable unit.

### Dependency diagram

```
                       ┌──────────────┐
                       │  TabNews.app │  (Xcode app target, composition root)
                       └──────┬───────┘
          ┌────────────┬──────┴────────┬────────────┬─────────────┐
          ▼            ▼               ▼            ▼             ▼
   ┌────────────┐ ┌──────────┐ ┌────────────┐ ┌──────────┐ ┌────────────┐
   │FeatureAuth │ │FeatureFeed│ │FeatureContent│ │FeatureProfile│ │FeatureSettings│
   └─────┬──────┘ └─────┬─────┘ └──────┬─────┘ └─────┬────┘ └──────┬─────┘
         │              │              │             │             │
         │   Cosmos     │   Cosmos     │   Cosmos    │   Cosmos    │   Cosmos
         │              │              │             │             │
         └──────────────┴──────┬───────┴─────────────┴─────────────┘
                               │
                               ▼
                       ┌──────────────┐
                       │ TabNewsDomain│  (protocols, value types, enums, AppError,
                       │              │   Pagination, Environment; imports Nebula
                       │              │   only for NebulaError)
                       └──────┬───────┘
                              │
              ┌───────────────┼───────────────┐
              ▼               ▼               ▼
       ┌──────────────┐ ┌──────────────┐ ┌──────────────┐
       │TabNewsNetwork│ │ TabNewsInfra │ │   Nebula     │ (external)
       │   ing        │ │              │ │   Cosmos     │ (external, UI only)
       └──────┬───────┘ └──────┬───────┘ └──────────────┘
              │                │
              └────────┬───────┘
                       ▼
                   ┌────────┐
                   │ Nebula │ (external foundation)
                   └────────┘
```

### 2.1 `TabNewsDomain` (shared protocols + models)

- **Targets:** `TabNewsDomain` (lib), `TabNewsDomainTests`.
- **Dependencies:** `Nebula` (only for `NebulaError` as the shared error envelope — justified because it's a pure `Sendable` `Error` with no I/O; if you want zero Nebula here, introduce a domain-local `AppError` and map at the networking boundary instead — see §8).
- **Public surface:** `AuthService`, `UserService`, `ContentService`, `ContentTreeService`, `TabCoinService`, `RecoveryService`, `ActivationService`, `EmailConfirmationService`, `AdvertisementService`, `HealthService`, `AnalyticsService` protocols; value types `User`, `Session`, `Content`, `TabCoinVoteResult`, `Token`, `Advertisement`, `HealthStatus`, `AnalyticsPoint`, `Pagination`; enums `ContentStatus`, `ContentType`, `TransactionType`, `Strategy`, `BanType`, `FirewallReviewAction`; `AppError`; `TabNewsEnvironment`.
- **Rationale:** the contract layer. Features depend on these protocols, never on implementations. Keeps the seam that lets fakes in tests and a future `PrismNetwork` swap stay feature-agnostic.

### 2.2 `TabNewsNetworking` (Nebula-backed HTTP impl)

- **Targets:** `TabNewsNetworking` (lib), `TabNewsNetworkingTests`.
- **Dependencies:** `TabNewsDomain`, `Nebula`.
- **Public surface:** `NebulaHTTPClient` (actor, `URLSession`-backed), `TabNewsAPIClient` (concrete `AuthService` & co. implementations), `TabNewsEndpoint` (enum, one case per route), `SessionTokenStore` (protocol) + `KeychainSessionTokenStore` (impl in Infra), `NebulaNetworkLogger`, `AuthInterceptor`/`LoggingInterceptor`/`RetryInterceptor` (built on `NebulaLogger` + `NebulaSignposter`).
- **Rationale:** the only place that knows HTTP, Codable-to-Nebula, and the TabNews wire format. Implements every domain protocol. Wraps Nebula primitives explicitly: `NebulaJSONDecoder` for decode, `NebulaError.wrap` for try/catch boundaries, `NebulaLogger` for every request, `NebulaSignposter` for timing.

### 2.3 `TabNewsInfra` (system services)

- **Targets:** `TabNewsInfra` (lib), `TabNewsInfraTests`.
- **Dependencies:** `TabNewsDomain`, `Nebula`.
- **Public surface:** `KeychainSessionTokenStore` (concrete `SessionTokenStore`), `SwiftDataContentCache` (optional, behind a `ContentCacheStore` protocol), `SystemHealthMonitor`.
- **Rationale:** isolates Keychain/SwiftData/`UIKit.device`-ish concerns from networking and features. Networking depends on the `SessionTokenStore` **protocol** defined in Domain (or Networking); Infra provides the concrete Keychain impl injected at the app root.

### 2.4 Feature packages (five)

Each is a self-contained SPM with the same anatomy (see §6 for the `FeatureFeed` template):

| Package | Depends on | Public surface |
|---|---|---|
| `FeatureAuth` | `TabNewsDomain`, `Cosmos` | `AuthFeature` (entry point), `AuthReducer`/`AuthViewModel`, `AuthUseCases`, `AuthView` (Cosmos, later) |
| `FeatureFeed` | `TabNewsDomain`, `Cosmos` | `FeedFeature`, `FeedReducer`, `FeedUseCases`, `FeedView` (Cosmos, later) |
| `FeatureContent` | `TabNewsDomain`, `Cosmos` | `ContentFeature` (detail + tree + compose + vote), `ContentReducer`, `ContentUseCases` |
| `FeatureProfile` | `TabNewsDomain`, `Cosmos` | `ProfileFeature` (self + public profile + edit), `ProfileReducer` |
| `FeatureSettings` | `TabNewsDomain`, `Cosmos` | `SettingsFeature` (env switch, sign-out, rewards) |

- **Rationale:** independent, parallelizable teams, per-feature tests with fakes, no transitive Nebula dependency. Each feature exposes a single `*Feature` entry type that takes domain-service protocols in its initializer — the app injects concrete Nebula-backed implementations.

### 2.5 App target

- Xcode app project `TabNews.xcodeproj` (no SPM executable). Hosts the composition root, `AppRootView`, navigation, and `.xcconfig`/schemes. Depends on all feature packages + `TabNewsNetworking` + `TabNewsInfra` + `Cosmos`. Wires DI (see §2.6).

### 2.6 Dependency injection (composition root)

No DI framework. A tiny `@MainActor @Observable` container at the app root constructs concrete services and hands them to features:

```swift
import TabNewsDomain
import TabNewsNetworking
import TabNewsInfra
import FeatureAuth
import FeatureFeed
import FeatureContent

@MainActor @Observable
final class AppContainer {
    let httpClient: NebulaHTTPClient
    let sessionStore: SessionTokenStore
    let env: TabNewsEnvironment

    // concrete services
    let auth: AuthService
    let users: UserService
    let contents: ContentService
    // …

    init(env: TabNewsEnvironment) {
        self.env = env
        self.sessionStore = KeychainSessionTokenStore(service: "br.com.tabnews.session")
        self.httpClient = NebulaHTTPClient(
            environment: env,
            decoder: NebulaJSONDecoder(.default),   // Nebula
            encoder: NebulaJSONEncoder(.default),   // Nebula
            sessionStore: sessionStore,
            logConfiguration: .default.withSubsystem("br.com.tabnews.network"),
            errorConfiguration: .default,
            standards: .default.withTimeZone(.gmt)  // TabNews uses UTC for rewards
        )
        self.auth = TabNewsAuthService(client: httpClient)
        self.users = TabNewsUserService(client: httpClient)
        self.contents = TabNewsContentService(client: httpClient)
        // …
    }
}
```

Features receive protocols only:

```swift
import FeatureFeed
let feedFeature = FeedFeature(contents: container.contents, users: container.users)
```

This is the single place that names `NebulaHTTPClient`, `TabNews*Service`, or `Nebula`. No feature can.

---

## 3. Environment management (dev vs prod)

### 3.1 Environment definition (in `TabNewsDomain`)

```swift
public struct TabNewsEnvironment: Sendable, Hashable {
    public let name: String
    public let apiBase: URL        // host + /api/v1
    public let webBase: URL        // for source_url / thumbnail / rss resolution
    public let scheme: HTTPScheme  // .https for prod, .http for local Docker

    public static let production = TabNewsEnvironment(
        name: "production",
        apiBase: URL(string: "https://www.tabnews.com.br/api/v1")!,
        webBase: URL(string: "https://www.tabnews.com.br")!,
        scheme: .https
    )

    public static let local = TabNewsEnvironment(
        name: "local",
        apiBase: URL(string: "http://localhost:3000/api/v1")!,
        webBase: URL(string: "http://localhost:3000")!,
        scheme: .http
    )
}
```

`local` points at the Docker dev stack (`postgres_dev` on 54320, `mailcatcher` on 1025/1080, Next.js on 3000 — see §7 of the API map). Use `admin@admin.com`/`password` or `user@user.com`/`password` from the seed.

### 3.2 `.xcconfig` per configuration

Two build configurations in the Xcode project: `Debug` (local) and `Release` (production). Two `.xcconfig` files:

`Config/Secrets.local.xcconfig`:
```
TABNEWS_API_BASE = http://localhost:3000/api/v1
TABNEWS_WEB_BASE = http://localhost:3000
TABNEWS_ENV_NAME = local
```

`Config/Secrets.prod.xcconfig`:
```
TABNEWS_API_BASE = https://www.tabnews.com.br/api/v1
TABNEWS_WEB_BASE = https://www.tabnews.com.br
TABNEWS_ENV_NAME = production
```

Map to Info.plist via `$(TABNEWS_API_BASE)` etc., or — preferred — read them in code through a generated `BuildConfiguration` struct so the networking package never touches `Bundle.main.infoDictionary` directly (keep it testable). The app target reads Info.plist and constructs `TabNewsEnvironment`; that env is injected into `NebulaHTTPClient` at the composition root (§2.6).

### 3.3 Schemes

Two Xcode schemes:

- **TabNews (Local)**: Run = `Debug` config, Build Configuration = `Debug`, pre-run action optionally starts Docker stack (`npm run dev` in `/tmp/tabnews-analysis`).
- **TabNews (Production)**: Run = `Release` config, Archive = `Release`.

### 3.4 How Nebula picks up the base URL

`NebulaHTTPClient` takes `environment: TabNewsEnvironment` in its init and stores it in a `let`. Every `TabNewsEndpoint` is resolved relative to `env.apiBase`:

```swift
let url = env.apiBase.appendingPathComponent(endpoint.path)
    .nebulaAppending(queryItems: endpoint.queryItems)   // Nebula URL helper
    .nebulaPercentEncoded()                             // Nebula
```

Environment switching is app-root-only: rebuild `AppContainer(env: .production)` (or `.local`) and re-inject. No feature code knows which environment is live.

### 3.5 ATS / localhost

Local Docker uses plain `http://localhost:3000`. Add an ATS exception in `Info.plist` scoped to `localhost` (NSExceptionDomains → `localhost` → `NSExceptionAllowsInsecureHTTPLoads = YES`). Production stays on default ATS (HTTPS-only).

---

## 4. Nebula networking layer design

### 4.1 Endpoint modeling — one enum, one case per route

A single `TabNewsEndpoint` enum implements an in-package `TabNewsEndpointProtocol` (NOT `PrismNetworkEndpoint`, since we're not importing Prism). This keeps TabNews route surface in one place and exhaustively switchable:

```swift
public enum TabNewsEndpoint: Sendable {
    // sessions
    case createSession(email: String, password: String)
    case deleteSession
    case currentUser
    // users
    case listUsers(page: Int, perPage: Int)
    case createUser(username: String, email: String, password: String)
    case getUser(username: String)
    case updateUser(username: String, body: UpdateUserBody)
    case banUser(username: String, banType: BanType)
    // activation / recovery / email confirmation
    case activate(tokenId: UUID)
    case confirmEmail(tokenId: UUID)
    case requestRecovery(username: String?, email: String?)
    case resetPassword(tokenId: UUID, password: String)
    // contents
    case listContents(ListContentsQuery)
    case createContent(CreateContentBody)
    case listUserContents(username: String, ListContentsQuery)
    case getContent(username: String, slug: String)
    case updateContent(username: String, slug: String, body: UpdateContentBody)
    case contentChildren(username: String, slug: String)
    case contentParent(username: String, slug: String)
    case contentRoot(username: String, slug: String)
    case contentThumbnail(username: String, slug: String)
    case voteTabCoins(username: String, slug: String, transaction: TransactionType)
    // ads
    case sponsored(perPage: Int?, ownerId: UUID?, ignoreId: UUID?, flexible: Bool)
    // health / analytics / misc
    case status
    case analyticsChildContent
    case analyticsRootContent
    case analyticsUsersCreated
    case rss
    case swr
    // moderation (admin)
    case firewallEvent(id: UUID)
    case reviewFirewall(id: UUID, action: FirewallReviewAction)
}
```

A `TabNewsEndpoint` extension computes `path`, `method`, `queryItems`, `headers`, `body`, `Accept`, and the **expected status code** (TabNews returns `201` on create, `200` on most others, `204` nowhere — no `204`s in the API). This is the one place that owns the wire shape; route changes are localized here.

### 4.2 HTTP client — `NebulaHTTPClient` (Nebula-backed)

An `actor` wrapping `URLSession` that funnels every request through Nebula primitives:

```swift
public actor NebulaHTTPClient {
    private let environment: TabNewsEnvironment
    private let session: URLSession
    private let decoder: NebulaJSONDecoder        // Nebula
    private let encoder: NebulaJSONEncoder        // Nebula
    private let sessionStore: SessionTokenStore
    private let logger: NebulaLogger              // Nebula
    private let signposter: NebulaSignposter      // Nebula
    private let errorConfig: NebulaErrorConfiguration  // Nebula
    private let interceptors: [any TabNewsInterceptor]

    public init(environment: TabNewsEnvironment,
                decoder: NebulaJSONDecoder,
                encoder: NebulaJSONEncoder,
                sessionStore: SessionTokenStore,
                logConfiguration: NebulaLogConfiguration,
                errorConfiguration: NebulaErrorConfiguration,
                standards: NebulaStandards,
                interceptors: [any TabNewsInterceptor] = []) { … }

    public func send<E: TabNewsEndpointProtocol>(
        _ endpoint: E,
        as type: (some Decodable & Sendable).Type
    ) async throws -> (value: Decodable, pagination: Pagination?) { … }
}
```

`send` does, in order:

1. Build `URLRequest` from `environment.apiBase` + endpoint, applying `URL.nebulaAppending(queryItem:)` / `.nebulaPercentEncoded()` (Nebula).
2. Run **interceptors** (`adapt`): `AuthInterceptor` injects `Cookie: session_id=<token>` from `sessionStore`; `LoggingInterceptor` emits `logger.info(.requestStart(url))` via `NebulaLogger`; `AcceptInterceptor` sets `Accept: application/json` (or `application/x-ndjson` / `text/xml` / `image/png` for the special routes).
3. Open a `NebulaSignposter` interval (`signposter.beginInterval(...)`) so every request is timed in Instruments.
4. `try await session.data(for: urlRequest)` — wrapped in `NebulaError.wrap { }` so any `URLError` becomes a `NebulaError`.
5. Validate `HTTPURLResponse.statusCode` against the endpoint's expected status. Non-2xx → decode the TabNews error envelope (`{ name, message, action, type, statusCode, errorLocationCode?, key?, requestId, errorId? }`) and map to `AppError` (§4.4).
6. Decode success body with `decoder.decode(type, from: data)` — using `NebulaJSONDecoder` so date handling is centralized. `NebulaDecodingError` is captured and rewrapped as `AppError.decoding`.
7. Parse `Link` + `X-Pagination-Total-Rows` headers into `Pagination?` (§4.5).
8. On `Set-Cookie: session_id=…` (login/refresh) hand the token to `sessionStore.store(token:)`; on session-delete clear it.
9. End the signpost interval; `logger.info(.responseEnd(...))`.

Retries are handled by a `RetryInterceptor` (or a wrapper `sendRetrying(_:max:)`) using `NebulaSignposter`/`Duration` for backoff — modeled on the real `PrismRetryPolicy` shape but implemented with Nebula timing so we don't import Prism. Retry only `408`/`429`/`5xx` and `URLError.timedOut`/`.networkConnectionLost`, max 3 with exponential backoff + jitter. **Do not retry `429` from the firewall endpoints** — TabNews firewall `429` is a definitive block (mass-deactivation already happened), retrying makes it worse.

### 4.3 Auth / session-token interceptor

TabNews auth is a **cookie**, not a bearer token. `AuthInterceptor`:

```swift
public struct AuthInterceptor: TabNewsInterceptor {
    let sessionStore: SessionTokenStore      // protocol from Domain, impl in Infra
    public func adapt(_ request: inout URLRequest) {
        guard let token = sessionStore.currentToken() else { return }
        request.setValue("session_id=\(token)", forHTTPHeaderField: "Cookie")
    }
}
```

`SessionTokenStore` is a protocol in `TabNewsDomain` (or Networking) with `currentToken() -> String?`, `store(token:)`, `clear()`. `KeychainSessionTokenStore` (Infra) persists the 96-hex-char session token. On `POST /sessions` 201, the client extracts `session_id` from the `Set-Cookie` header (and/or the response `token` field) and calls `store`. On `DELETE /sessions` 200, calls `clear`.

### 4.4 Error mapping to a typed `AppError`

`AppError` lives in `TabNewsDomain` and is the **one error type features see**. Networking maps everything to it:

```swift
public enum AppError: Error, Sendable {
    case network                       // no connectivity / timeout
    case unauthorized                  // 401 — session expired
    case forbidden(reason: ForbiddenReason)   // 403 — not activated / no feature
    case notFound                      // 404
    case conflict(key: String?)        // 409
    case unprocessable(message: String, key: String?)  // 422 — vote/rate-limit/balance
    case rateLimited(kind: RateLimitKind)  // 429 — firewall vs vote vs platform
    case server(status: Int)           // 5xx
    case decoding                      // NebulaDecodingError
    case unknown(NebulaError)          // wrapped NebulaError fallback
}
```

Mapping rules (from the API map's error envelope + `PrismNetworkError.from(statusCode:)` patterns):

- `401` → `.unauthorized` → features surface "session expired" and trigger re-login.
- `403` → `.forbidden(.notActivated)` if `errorLocationCode` indicates activation, else `.forbidden(.missingFeature)`.
- `404` → `.notFound`.
- `422` → `.unprocessable(message:, key:)` preserving TabNews `message` ("Não foi possível adicionar TabCoins…", "Muitos votos ao mesmo tempo.") and `key` (`tabcoins`).
- `429` → inspect `errorLocationCode`/`type`: firewall-origin → `.rateLimited(.firewall)`; vote-origin → `.rateLimited(.vote)`; else `.rateLimited(.platform)`. This distinction matters because the firewall `429` means the user's recent content was mass-deleted — the UI must surface a serious warning, not a retry toast.
- `5xx` / `408` → `.server(status:)`.
- `NebulaDecodingError` → `.decoding`.
- `URLError.noConnection`/`.timedOut` → `.network`.
- Fallback → `.unknown(nebulaError)`.

All `try` boundaries inside the client use `NebulaError.wrap { … }` so we get a `NebulaError` to feed into `NebulaErrorConfig.report(error)` (centralized crash-log上报) before mapping to `AppError` for the feature layer.

### 4.5 Pagination handling

TabNews uses **offset** pagination via `Link` + `X-Pagination-Total-Rows` headers (no body field). The client parses both:

```swift
public struct Pagination: Sendable, Equatable {
    public let currentPage: Int
    public let perPage: Int
    public let totalRows: Int
    public let lastPage: Int
    public let nextPage: Int?
    public let previousPage: Int?
}
```

`NebulaHTTPClient.send` returns `(value, pagination?)`. The `Link` header is parsed with `URL.nebulaAppending`/`URLComponents` to extract `rel="next|prev|first|last"` and the `page` query param; `X-Pagination-Total-Rows` → `totalRows`; `lastPage` from `rel="last"`'s `page`. `perPage` is echoed from the request. Features consume `pagination.nextPage` to drive a "load more" action — they never parse headers.

### 4.6 Request-count / rate-limit handling

TabNews exposes **no per-route request-count header**. The only rate limits are server-side (firewall stored procs `429`, vote 72h/2-vote `400`/`422`, reward REPEATABLE READ). Client strategy:

- No client-side token-bucket; respect server signals. On `429 .rateLimited(.firewall)` → do **not** retry, surface a destructive-action warning, and invalidate cached content lists for the affected user.
- On `422 "Muitos votos ao mesmo tempo."` (serialization retry) → the server already retried 5x; surface a gentle "try again" toast, single client retry allowed.
- Vote 72h limit (`400 "Você está tentando qualificar muitas vezes o mesmo conteúdo."`) → features disable the vote button for that content for the session (mark `Content.votingLocked = true` locally) — the API gives no timestamp, so a session-scoped flag is the pragmatic choice.
- Optional: a `NebulaSignposter`-backed client-side debounce on the vote button (1s) to avoid double-taps hitting the serializable transaction.

---

## 5. Data models (Swift value types, in `TabNewsDomain`)

All `Codable`, `Sendable`, `Hashable` structs. Date strategy: `.iso8601` via `NebulaJSONDecoder` configuration (TabNews returns ISO-8601 with timezone). snake_case JSON → camelCase Swift via `keyDecodingStrategy = .convertFromSnakeCase` in `NebulaJSONDecoderConfiguration`.

```swift
public struct User: Codable, Sendable, Hashable {
    public let id: UUID
    public let username: String
    public var email: String?            // only in read:user:self
    public var description: String
    public var notifications: Bool?
    public let features: [String]
    public let tabcoins: Int
    public let tabcash: Int
    public let createdAt: Date
    public let updatedAt: Date
}

public struct Session: Codable, Sendable, Hashable {
    public let id: UUID
    public let token: String            // 96 hex; also delivered via Set-Cookie
    public let expiresAt: Date
    public let createdAt: Date
    public let updatedAt: Date
}

public struct Content: Codable, Sendable, Hashable {
    public let id: UUID
    public let parentId: UUID?
    public let ownerId: UUID
    public let slug: String
    public let title: String?
    public let body: String
    public let status: ContentStatus
    public let type: ContentType
    public let sourceUrl: String?
    public let publishedAt: Date?
    public let deletedAt: Date?
    public let ownerUsername: String
    public let tabcoins: Int
    public let tabcoinsCredit: Int
    public let tabcoinsDebit: Int
    public let childrenDeepCount: Int
    public var children: [Content]?      // only in tree responses
    public let createdAt: Date
    public let updatedAt: Date
}

public enum ContentStatus: String, Codable, Sendable, CaseIterable {
    case draft, published, deleted, firewall
}
public enum ContentType: String, Codable, Sendable, CaseIterable {
    case content, pitch, ad
}
public enum TransactionType: String, Codable, Sendable {
    case credit, debit
}
public enum Strategy: String, Codable, Sendable, CaseIterable {
    case new, old, relevant
}
public enum BanType: String, Codable, Sendable { case nuke }
public enum FirewallReviewAction: String, Codable, Sendable { case confirm, undo }

public struct TabCoinVoteResult: Codable, Sendable, Hashable {
    public let tabcoins: Int
    public let tabcoinsCredit: Int
    public let tabcoinsDebit: Int
}

public struct Token: Codable, Sendable, Hashable {   // activation/recovery/email-confirmation
    public let id: UUID?
    public let used: Bool
    public let expiresAt: Date
    public let createdAt: Date
    public let updatedAt: Date
}

public struct Advertisement: Codable, Sendable, Hashable {
    public let id: UUID
    public let slug: String
    public let title: String
    public let sourceUrl: String
    public let ownerUsername: String
    public let adType: String            // "markdown"
}

public struct ListContentsQuery: Sendable, Hashable {
    public var page: Int = 1
    public var perPage: Int = 30         // clamped 1…100 via Comparable.clamped(to:)
    public var strategy: Strategy = .relevant
    public var withRoot: Bool?
    public var withChildren: Bool?
}

public struct CreateContentBody: Codable, Sendable, Hashable {
    public let parentId: UUID?
    public let slug: String?
    public let title: String?
    public let body: String
    public let status: ContentStatus     // .draft / .published
    public let contentType: ContentType  // .content / .ad  → serialized as "content_type"
    public let sourceUrl: String?
}

public struct UpdateUserBody: Codable, Sendable, Hashable {
    public var username: String?
    public var email: String?            // triggers email-confirmation flow, not immediate change
    public var password: String?         // server currently forces delete; send at your own risk
    public var description: String?      // ≤5000
    public var notifications: Bool?
}

public struct HealthStatus: Codable, Sendable, Hashable {
    public let updatedAt: Date
    public let dependencies: Dependencies
    public struct Dependencies: Codable, Sendable, Hashable {
        public let database: Database
        public let webserver: Webserver
        // …nested structs for latency/version/region
    }
}

public struct AnalyticsPoint: Codable, Sendable, Hashable {
    public let date: String              // "dd/mm"
    public let value: Int                // respostas / conteudos / cadastros
}
```

`Pagination` is in §4.5. The TabNews error envelope is decoded internally in Networking as `TabNewsErrorEnvelope` (private) and never leaks to features — features see only `AppError`.

---

## 6. Feature package anatomy — `FeatureFeed` as template

```
FeatureFeed/
├── Package.swift
├── Sources/
│   └── FeatureFeed/
│       ├── FeatureFeed.swift          // public entry point
│       ├── FeedReducer.swift          // UDF reducer (Nebula-agnostic)
│       ├── FeedViewModel.swift        // @MainActor @Observable view-model
│       ├── UseCases/
│       │   ├── LoadFeedUseCase.swift
│       │   ├── LoadMoreUseCase.swift
│       │   └── RefreshFeedUseCase.swift
│       ├── Models/
│       │   ├── FeedState.swift        // pure value type
│       │   ├── FeedAction.swift       // enum
│       │   └── FeedItem.swift         // display-ready projection of Content
│       └── UI/                        // Cosmos views (added later)
│           ├── FeedView.swift
│           └── FeedRow.swift
└── Tests/
    └── FeatureFeedTests/
        ├── FeedReducerTests.swift
        └── Fakes/
            └── FakeContentService.swift   // implements ContentService protocol
```

`Package.swift`:

```swift
.package(url: "https://github.com/byescaleira/cosmos.git", from: "0.2.0")
//…
.target(
    name: "FeatureFeed",
    dependencies: [
        .product(name: "TabNewsDomain", package: "TabNewsDomain"),
        .product(name: "Cosmos", package: "cosmos"),
    ]
)
```

Entry point — protocols in, Cosmos later:

```swift
import TabNewsDomain

public struct FeedFeature: Sendable {
    public let contents: any ContentService
    public let users: any UserService
    public init(contents: any ContentService, users: any UserService) {
        self.contents = contents; self.users = users
    }
}

@MainActor @Observable
public final class FeedViewModel {
    public private(set) var state: FeedState = .idle
    private let feature: FeedFeature
    public init(feature: FeedFeature) { self.feature = feature }

    public func load(strategy: Strategy = .relevant) async {
        state = .loading
        do {
            let (items, pagination) = try await feature.contents
                .listContents(query: .init(strategy: strategy))
            state = .loaded(items: items.map(FeedItem.init), pagination: pagination)
        } catch let e as AppError {
            state = .failed(e)
        } catch {
            state = .failed(.unknown(NebulaError.wrap { }))
        }
    }
    public func loadMore() async { /* use pagination.nextPage */ }
}
```

Key invariants for every feature package:
- `import TabNewsDomain` only — **never** `import TabNewsNetworking`, `import Nebula`, `import Foundation.URLSession`.
- Use cases call domain-service protocols (`feature.contents.listContents(...)`); they return domain value types or throw `AppError`.
- Reducer/view-model is pure Swift + `@Observable`; no Nebula, no Cosmos.
- The `UI/` folder is where Cosmos atoms land later (`CosmosList`, `CosmosCard`, `CosmosButton`, `.cosmosPadding(.large)`, `.cosmosButtonStyle(.glass)`) — added without touching the reducer.
- Tests use `FakeContentService` implementing the protocol; no network, no Nebula.

---

## 7. Project bootstrap steps (ordered)

1. **Create workspace** `TabNews.xcworkspace` (or use a folder of SPM packages + one Xcode app project).
2. **Create `TabNewsDomain` SPM** (`swift package init --type library`), set `Package.swift` platforms `.iOS(.v26)`, add Nebula dep `.package(url: "https://github.com/byescaleira/nebula.git", from: "0.17.0")` and product `Nebula`. Add the protocols, value types, enums, `AppError`, `Pagination`, `TabNewsEnvironment` from §5/§4. `swift build` to verify.
3. **Create `TabNewsNetworking` SPM**, deps `TabNewsDomain` + `Nebula`. Implement `TabNewsEndpoint`, `NebulaHTTPClient`, interceptors, `TabNewsAPIClient` + concrete `TabNews*Service` impls of every domain protocol. `swift build`.
4. **Create `TabNewsInfra` SPM**, deps `TabNewsDomain` + `Nebula`. Implement `KeychainSessionTokenStore` + optional `SwiftDataContentCache`. `swift build`.
5. **Create the five feature SPMs** (`FeatureAuth`, `FeatureFeed`, `FeatureContent`, `FeatureProfile`, `FeatureSettings`), each with deps `TabNewsDomain` + Cosmos `.package(url: "https://github.com/byescaleira/cosmos.git", from: "0.2.0")`. Scaffold the §6 anatomy for `FeatureFeed` first; replicate for the rest. `swift build` each.
6. **Create the Xcode app project** `TabNews.xcodeproj` (iOS 26 deployment target, Swift 6.3 language mode). Add all six local SPM packages + the external Nebula/Cosmos deps.
7. **Add `.xcconfig` files** (`Config/Secrets.local.xcconfig`, `Config/Secrets.prod.xcconfig`) per §3.2. Wire `Debug` → local, `Release` → prod. Add ATS exception for `localhost`.
8. **Create two schemes** `TabNews (Local)` and `TabNews (Production)` per §3.3.
9. **Implement the composition root**: `AppContainer` (§2.6) constructing `NebulaHTTPClient` with the env from Info.plist, wiring concrete services into each `*Feature`.
10. **Smoke test**: `GET /api/v1/status` against local Docker (`http://localhost:3000/api/v1/status`) and against prod. Verify `HealthStatus` decodes, `NebulaLogger` emits the request, `NebulaSignposter` shows the interval in Instruments.
11. **End-to-end auth smoke test**: `POST /sessions` with `admin@admin.com`/`password` against local; verify `Session.token` is stored in Keychain and `Cookie: session_id=…` is injected on the next `GET /api/v1/user`.
12. **Verify feature isolation**: `grep -r "import Nebula" Sources/Feature*` should return nothing; `grep -r "import TabNewsNetworking" Sources/Feature*` should return nothing.
13. **Add Cosmos to the app root**: `.cosmosConfiguration(.default)` + `.cosmosTheme(.default)` (or `CosmosThemeObservable()` for live switching) on the `WindowGroup` content per the Cosmos bootstrap snippet. Build feature `UI/` views using `Cosmos*` atoms.

---

## 8. Open decisions (consequential forks, with recommended default)

| # | Decision | Options | Recommended default | Rationale |
|---|---|---|---|---|
| 1 | **Networking engine** | (a) Build on Nebula foundation as proposed here; (b) adopt `PrismNetwork` (`byescaleira/prism` product `PrismNetwork`) which already gives `PrismNetworkEndpoint`/`PrismNetworkAdapter`/`PrismRetryPolicy`/`PrismResponseCache` | **(a) Nebula foundation.** Revisit when you outgrow it. | Honors "Nebula explicitly"; avoids Prism's 13-module umbrella and the `PrismEntity` conformance requirement; TabNews-specific concerns (cookie session, `Link` pagination, firewall `429`) are easier in a bespoke client. If you later want `PrismNetwork`, swap is contained to `TabNewsNetworking` because features depend only on domain protocols. |
| 2 | **Does Domain depend on Nebula?** | (a) Yes, only for `NebulaError` as shared error envelope; (b) No — domain-local `AppError`, map `NebulaError`→`AppError` at the networking boundary | **(b) No.** | Purest domain; `TabNewsDomain` has zero external deps, maximally testable and portable. The cost is a tiny mapping function in Networking. |
| 3 | **Platforms** | iOS-only vs multiplatform (iOS/macOS/tvOS/watchOS/visionOS) | **iOS-only first.** | TabNews is a text feed + auth + compose; watchOS/tvOS add scope with little near-term payoff. Nebula and Cosmos already support all five, so multiplatform is a flip of `platforms:` later. |
| 4 | **Min iOS version** | iOS 26 (Nebula/Cosmos baseline) vs lower with backport | **iOS 26.** | Nebula 0.17 and Cosmos 0.2 target `.iOS(.v26)`; their major == OS major. Backporting means forking both packages — not worth it for a greenfield client. |
| 5 | **Persistence** | SwiftData vs in-memory-only vs `PrismStorage` | **In-memory + Keychain (session token) for v1; SwiftData cache for content lists in v2.** | The API is cache-friendly (`s-maxage=10` swr on lists, `s-maxage=60` on thumbnail/rss, `s-maxage=300` on analytics). A SwiftData content cache is a clean v2 addition behind a `ContentCacheStore` protocol in Infra. Don't block v1 on it. |
| 6 | **DI approach** | Hand-rolled `@Observable` container (proposed) vs a DI library vs SwiftUI Environment | **Hand-rolled `@Observable AppContainer`.** | Six services is too small for a framework; Environment is awkward for actor services. The container is ~30 lines and lives at the app root. |
| 7 | **Local Docker dev env** | Ship a `docker compose up` + `npm run dev` script for the team vs prod-only with a mock networking layer in tests | **Both: local Docker for backend integration tests + prod-only for daily dev, fakes for unit tests.** | The seed (`admin@admin.com`/`user@user.com`) and `mailcatcher` on 1080 make local Docker the only way to exercise activation/recovery/email-confirmation flows end-to-end. Daily feature work uses fakes against domain protocols. |
| 8 | **Cookie vs token transport** | Send `Cookie: session_id=…` (matches backend) vs send `Authorization: Bearer <token>` using the `Session.token` field | **Cookie.** | The backend reads `session_id` from the cookie via `authentication.injectAnonymousOrUser`; the `Set-Cookie` is `HttpOnly`. Bearer is not supported by the routes. Keep `Session.token` in Keychain and synthesize the cookie header client-side. |
| 9 | **UDF vs MVVM** | `PrismArchitecture`-style `Store`/`Reducer` vs `@Observable` view-models vs hybrid | **Hybrid: `@Observable` view-model per feature + a pure reducer for the complex ones (Feed, Content tree).** | Keeps features small and idiomatic to Swift 6 `@Observable`; reducers stay where state transitions are non-trivial (feed pagination + voting lock + compose). Pulling in `PrismArchitecture` adds another dep for little gain at v1. |
| 10 | **Error envelope fidelity** | Surface TabNews `message`/`action`/`key` verbatim (pt-BR) vs map to English | **Surface pt-BR `message` verbatim; map `key`/`errorLocationCode` to typed `AppError` cases for control flow.** | TabNews is a Brazilian product; users expect pt-BR messages. Use the structured fields for logic (e.g. `key == "tabcoins"` → disable vote button), not for display. |

---

### Relevant absolute paths (on this machine)

- Working directory (currently empty, only `.claude/`): `/Users/rafael.escaleira/Documents/projects/personal/tably`
- Cloned Prism source for reference (real `PrismNetwork` APIs): `/tmp/prism-src/Sources/PrismNetwork/` — key files: `Infrastructure/PrismNetworkClient.swift`, `Infrastructure/PrismNetworkAdapter.swift`, `Infrastructure/PrismNetworkRequest.swift`, `Endpoint/PrismNetworkEndpoint.swift`, `Error/PrismNetworkError.swift`, `RetryPolicy/PrismRetryPolicy.swift`, `Cache/PrismResponseCache.swift`.