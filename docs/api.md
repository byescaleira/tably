# TabNews API client (history)

Frozen on 2026-10-29; the current truth is in [`spdd/prompt/TBL-002-202610291856-[Codify]-api-and-data-tabnews-client-and-repositories.md`](../spdd/prompt/TBL-002-202610291856-[Codify]-api-and-data-tabnews-client-and-repositories.md).

`TablyAPI` is the engine that talks to TabNews's public API: it builds each request, sends it over the network, and understands the response and the errors. It has no interface, knows nothing about SwiftData or the app's domain, and is the only piece that imports `URLSession`. The contract it implements is in [research/tabnews-api.md](research/tabnews-api.md) (official code at commit `11aa57b`); the decisions are in [decisions.md](decisions.md) and the overall plan in [roadmap.md](roadmap.md).

## Principles

- **The official code is the contract.** There is no test server, so each route follows what `tabnews-api.md` shows from the code, and the tests use responses recorded from it. When the contract changes, the document changes first.
- **Tolerant responses.** Every response field is optional and an unknown enum becomes `.unknown`, because TabNews omits fields per route and changes without notice. What is required is decided by the data layer (phase 3).
- **Explicit session.** The client does not keep the login. Each request receives the session token from the caller, and each response returns the cookie change (new or cleared `session_id`). The Keychain stays with the data layer, and `HTTPCookieStorage` is turned off.
- **Error by code, never by message.** TabNews's messages are in Portuguese and for humans; the app decides by `status_code`, `key` and `error_location_code`.
- **One route, one typed endpoint.** Each of the 34 method and path combinations becomes a function that returns `Endpoint<Resposta>`, with typed body and query.

## Where it lives

| Target | What lives in it |
| --- | --- |
| `TablyAPI` | `TabNewsServer`, `Endpoint`, `HTTPMethod`, `TabNewsTransport` and `URLSessionTransport`, `TabNewsClient`, `TabNewsResponse`, `TabNewsError` and `TabNewsProblem`, `PageInfo`, `SessionCookie`, `TabNewsCoding`, and the responses and bodies of each route (`*Payload`, `*Body`, `*Query`) |
| `TablyAPITests` | One test file per subject, with `StubTransport` (a fake of `TabNewsTransport`) and JSON fixtures recorded from the contract |
| `TablyData` (phase 3) | Uses `TablyAPI`, converts to the domain, keeps the token in the Keychain and the cache in SwiftData |

`TablyAPI` depends on no other target. Only `TablyData` and the tests import it.

## Mechanics and rules

### Request

- Base: `https://www.tabnews.com.br/api/v1` (`TabNewsServer.production`). The production host cannot be confirmed from the code; if it changes, it changes only here.
- Path by segments, each with percent-encoding (`username` and `slug` come from third-party data).
- Always `Accept: application/json`. With a body, always `Content-Type: application/json`, because TabNews answers 415 without it on every write with a cookie and on `POST /sessions`.
- Body in JSON with snake_case keys. The query goes in the order the endpoint declares it.
- With a session, `Cookie: session_id=<token>`. Automatic cookies are turned off (`httpShouldHandleCookies = false`).
- Timeout of 30 s per request.

### Response

| Situation | Result |
| --- | --- |
| 2xx with JSON | Decoded value (snake_case keys, ISO-8601 dates with or without milliseconds and with `Z` or a time zone) |
| 2xx of RSS or thumbnail | The bytes, not decoded (`Data`) |
| 401 that clears the `session_id` cookie | `TabNewsError.sessionExpired(_:)`: the session ended and the token must be deleted |
| Other non-2xx with the error envelope (including the 401 of a wrong password at login, which does not clear the cookie) | `TabNewsError.server(status:problem:)`, with `name`, `message`, `action`, `key`, `type`, `errorLocationCode`, `errorId` and `requestId` |
| Non-2xx without a readable envelope | `TabNewsError.status(_:)` |
| Response that is not HTTP | `TabNewsError.invalidResponse` |
| Network failure | `TabNewsError.transport(_:)` with the `URLError` code (no network, timeout) |
| Cancelled request | `CancellationError`, never a network error |
| Other transport failure | `TabNewsError.invalidResponse` |
| 2xx JSON that does not decode | `TabNewsError.decoding(_:)` with the field path |

### Pagination

- TabNews paginates by page number (`page`, `per_page` from 1 to 100, default 30), with no cursor and no field in the body.
- `PageInfo` comes from the headers: `X-Pagination-Total-Rows` (total) and `Link` with `rel="first"`, `"prev"`, `"next"` and `"last"`. Each becomes the page number (`page` of the URL). `prev` and `next` are missing when they do not exist.
- Without `Link` and without `X-Pagination-Total-Rows`, the response has no `PageInfo`. With only the total, `PageInfo` carries the total and no page.

### Session

| Response header | `SessionCookie` |
| --- | --- |
| `Set-Cookie: session_id=<token>; Max-Age=2592000` | `.set(token:expiresAt:)` |
| `Set-Cookie: session_id=invalid; Max-Age=-1` | `.cleared` |
| No `session_id` | `nil` |

The 401 of an invalid session ("Usuário não possui sessão ativa.") comes with the cookie cleared and becomes `sessionExpired`; the data layer deletes the token. The 401 of a wrong password (`CONTROLLER:SESSIONS:POST_HANDLER:DATA_MISMATCH`) does not clear the cookie and stays `server`. The cookie's lifetime is computed from `Max-Age` using the injected clock.

### Routes

Each route is a `TabNewsRoutes` function that returns the typed `Endpoint`; the client sends it with `send(_:session:)`.

| Route | Function | Response |
| --- | --- | --- |
| `GET /contents` | `contents(_:)` | `[ContentPayload]` + `PageInfo` |
| `GET /contents/[username]` | `contents(of:_:)` | `[ContentPayload]` + `PageInfo` (includes the person's comments and ads) |
| `GET /contents/[username]/[slug]` | `content(username:slug:)` | `ContentPayload` with the whole markdown |
| `GET .../children` | `children(username:slug:)` | Tree of `ContentPayload` with `children`; empty nodes for middle comments that are not published |
| `GET .../parent` and `.../root` | `parent(username:slug:)`, `root(username:slug:)` | `ContentPayload`, without title, body and owner when not published |
| `GET .../thumbnail` | `thumbnail(username:slug:)` | `Data` (PNG 1200×630), `Accept: image/png` |
| `GET /contents/rss` | `rss()` | `Data` (RSS 2.0), `Accept: application/rss+xml, text/xml` |
| `POST /contents` | `createContent(_:)` | `ContentPayload` without `childrenDeepCount` (201) |
| `PATCH /contents/[username]/[slug]` | `updateContent(username:slug:_:)` | `ContentPayload`; rejects the empty body before sending, because TabNews would answer 400 |
| `PATCH` with `status: "deleted"` | `deleteContent(username:slug:)` | `ContentPayload`; there is no content `DELETE` |
| `POST .../tabcoins` | `rateContent(username:slug:_:)` | `TabcoinsPayload` with the new totals (201) |
| `POST /sessions` | `createSession(email:password:)` | `SessionPayload` with `token` (201) + `SessionCookie.set` |
| `DELETE /sessions` | `deleteSession()` | `SessionPayload` without token + `SessionCookie.cleared`; only ends the current session |
| `GET /user` | `currentUser()` | `UserPayload` with `email`, `notifications` and balance; TabNews renews the session and adds the daily reward here |
| `GET /users/[username]` | `user(username:)` | Public `UserPayload` (no e-mail) |
| `PATCH /users/[username]` | `updateUser(username:_:)` | `UserPayload`; name, e-mail, description and notifications (not password, TabNews ignores it); a new e-mail only changes after confirmation |
| `PATCH /activation` | `activate(tokenId:)` | `TokenPayload`; does not log in |
| `PATCH /email-confirmation` | `confirmEmail(tokenId:)` | `TokenPayload` |
| `POST /recovery` | `requestRecovery(_:)` with `.email` or `.username` | `TokenPayload` without `id` (201) |
| `PATCH /recovery` | `resetPassword(tokenId:password:)` | `TokenPayload`; ends all sessions and does not log in |
| `GET /sponsored-beta` | `sponsored(_:)` | `[AdPayload]` (sponsored items in random order, `type: "markdown"`) |
| `GET /status` | `status()` | `StatusPayload` (database and server); 503 becomes `TabNewsError.status(503)` |
| `GET /status/votes` | `votesGraph()` | `VotesGraphPayload` (moderation); node and edge ids in `FlexibleValue`, because they come as text or number |
| `GET /swr` | `clock()` | `ClockPayload` with the server clock in milliseconds |
| `GET /analytics/*` | `analytics(_:)` with `.comments`, `.posts` or `.signups` | `[AnalyticsPayload]`, one point per day for the last two months (`date` in `dd/mm`) |
| `GET /users` | `users(_:)` | `[UserPayload]` + `PageInfo` (moderation) |
| `DELETE /users/[username]` | `banUser(username:)` | `UserPayload` with `nuked`; the body `{"ban_type":"nuke"}` goes in the `DELETE` |
| `GET` and `POST /migrations` | `pendingMigrations()`, `runMigrations()` | `[MigrationPayload]` (administration; format not confirmed by the code) |
| `GET /events/firewall/[id]` | `firewallEvent(id:)` | `FirewallEventPayload` with the affected and the events; free-form `metadata` in `JSONValue` |
| `POST /moderations/review_firewall/[id]` | `reviewFirewall(id:_:)` with `.confirm` or `.undo` | `FirewallEventPayload` with the new event |

`ContentStatus` (`draft`, `published`, `deleted`, `firewall`), `ContentKind` (`content`, `ad`), `UserFeature` (the 28 permissions of `models/user-features.js`) and `EventKind` (the 19 event types) fall to `.unknown` on a new value, through `FallbackDecodable`.

The keys of the events' `metadata` (`JSONValue`) arrive in camelCase, because the decoder's snake_case conversion applies to the whole JSON: the server's `from_rule` is read as `metadata["fromRule"]`.

To clear a content's source link, `ContentUpdateBody(removesSourceUrl: true)` sends `"source_url": null`; the other `nil` fields simply do not go in the body.

## Build

- `TabNewsClient.send(_:session:)` is `async throws` and returns `TabNewsResponse<Valor>` (value, `status`, `PageInfo?`, `SessionCookie?`).
- `TabNewsTransport` is the only protocol, because it injects the network in the tests. The app uses `URLSessionTransport` with an ephemeral `URLSession`.
- Tests in Swift Testing, with no network: `StubTransport` records the requests and returns responses built from the fixtures.

## What stays with you

- Nothing in this phase. The first conversation with the real server happens in phase 5, on your device.

## Steps

| Step | Delivery |
| --- | --- |
| 2.1 | Transport, request building, encoding, error envelope, `PageInfo` from the headers, `SessionCookie` from `Set-Cookie` and tests — done on 2026-10-20 |
| 2.2 | Contents: list (global and per user), read, tree, parent and root, thumbnail, create, edit, delete (`status: "deleted"`), rate (TabCoins), RSS — done on 2026-10-21 |
| 2.3 | Session and users: sign in, sign out, current user, sign-up, public profile, edit profile, activation, e-mail confirmation, password recovery — done on 2026-10-21 |
| 2.4 | The rest: status, analytics, sponsored, `swr`, user list, ban, migrations and moderation (firewall) — done on 2026-10-21 |
