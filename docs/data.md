# TabNews domain and data (history)

Frozen on 2026-10-29; the current truth is in [`spdd/prompt/TBL-002-202610291856-[Codify]-api-and-data-tabnews-client-and-repositories.md`](../spdd/prompt/TBL-002-202610291856-[Codify]-api-and-data-tabnews-client-and-repositories.md).

What the app knows about TabNews: content, comments, people, the signed-in account and the errors, already in the app's format. `TablyDomain` defines the entities and the protocols; `TablyData` implements them with the API client ([api.md](api.md)), keeps the login in the Keychain and a cache for reading without internet. The decisions are in [decisions.md](decisions.md) and the general plan in [roadmap.md](roadmap.md).

## Principles

- **The domain decides what is required.** The API sends everything as optional; on conversion, content without `id`, `slug` or owner, or a person without `id` or name, is discarded and never reaches a screen. That way the screens do not need to handle a missing field.
- **Features only see protocols.** No feature imports `TablyAPI` or `TablyData`; they ask `Repositories`, as in Cashly.
- **The login has a single owner.** `SessionStore` (an actor in `TablyData`) is the only one that reads and writes the token in the Keychain, applies each cookie change and deletes the token when the session expires.
- **Reading offline is cache, not sync.** What came from TabNews stays in a local database, outside iCloud, separate from the synced database that will hold what belongs to the person (saved, blocks). Deleting the cache never loses anything.
- **A TabNews error becomes an app error.** Each `TabNewsError` becomes a `TablyError` with text in the 10 languages; only the server validations, which have no known case, show its message (in Portuguese, like TabNews itself).

## Where it lives

| Target | What lives in it |
| --- | --- |
| `TablyDomain` | `Publication`, `PublicationReference`, `CommentNode`, `Person`, `Account`, `Capability`, `TabcoinTotals`, `Page`, `FeedQuery`, `PublicationDraft` (with `status`), `ComposeTarget`, `LocalDraft`, `SentDraft`, the protocols `DraftStore`, `PublicationRepository`, `PersonRepository` and `AccountRepository`, and the new cases of `TablyError` |
| `TablyData` | `TabNewsConversion` (payload → domain), `TabNewsFailure` (`TabNewsError` → `TablyError`), `TabNewsGateway` (sending, token, cookie and session expiry, through `SessionAccess`), `TabNewsPublicationRepository`, `TabNewsPersonRepository`, `TabNewsAccountRepository`, `SessionStore`, `KeychainCredentialStore`, the cache (`CacheStore`, `CachedPublicationEntity`, `CachedListEntity`, `CachedPublicationRepository`) |
| `TablyDataTests` | Conversion, errors, repositories over a fake transport, session with a fake vault and in-memory cache |

`TablyData` now depends on `TablyAPI`. The template's `Item` left in phase 5 (2026-10-21), together with the synced SwiftData database that only it used; the iCloud database returns in phase 11, with the Pro saved posts.

## Mechanics and rules

### Entities

| Entity | Fields | Required on conversion |
| --- | --- | --- |
| `PublicationReference` | `username`, `slug` | both |
| `Publication` | `id`, `reference`, `ownerID`, `parentID`, `title`, `body`, `status`, `kind`, `sourceURL`, `createdAt`, `publishedAt`, `updatedAt`, `tabcoins` (`TabcoinTotals`), `commentCount` | `id`, `slug`, `ownerUsername` |
| `CommentNode` | `.comment(Publication, replies:)` or `.hidden(id:replies:)` for the middle comment that is not published | `.comment` follows `Publication`; `.hidden` only needs `id` |
| `Person` | `id`, `username`, `bio`, `tabcoins`, `tabcash`, `createdAt` | `id`, `username` |
| `Account` | `person`, `email`, `notifications`, `capabilities` | those of `Person` |
| `Page<Item>` | `items`, `page`, `nextPage`, `totalCount`, `source` (`.network` or `.cache(Date)`) | — |

- `title` is optional (comments have none); `body` is missing in lists and comes complete on reading and in the tree.
- `status` and `kind` have `.unknown`; `.unknown` content remains visible, but does not accept actions.
- A parent or root that is not published arrives without owner and without slug, so it becomes `TablyError.missingRecord`: the screen shows "unavailable post" instead of a broken link.
- `Capability` translates the TabNews permissions into what the app does: `post` (`create:content:text_root`), `comment` (`create:content:text_child`), `edit` (`update:content`), `vote` (`update:content`), `editProfile` (`update:user`), `moderate` (`update:content:others`, `ban:user`, `review:firewall`), `nuked`. An unknown permission is ignored.

### Errors

| `TabNewsError` | `TablyError` |
| --- | --- |
| `transport` without a network or timed out | `.offline` |
| `sessionExpired` | `.sessionExpired` (and `SessionStore` deletes the token) |
| 401 `CONTROLLER:SESSIONS:POST_HANDLER:DATA_MISMATCH` | `.invalidCredentials` |
| 403 `...USER_NOT_ACTIVATED` | `.accountNotActivated` |
| other 403 | `.notAllowed` |
| 404 | `.missingRecord` |
| 429 | `.tooManyRequests` |
| 400 or 422 with a message | `.rejected(mensagem do servidor)` |
| 5xx or `status` without an envelope | `.serverUnavailable` |
| `decoding`, `invalidResponse`, `invalidRequest` | `.onFetch` (read) or `.onSave` (write) |

### Session

- Keychain: service `com.byescaleira.tably.session`, account `session_id`, `kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly` and `kSecUseDataProtectionKeychain` (to also apply on Mac), without iCloud Keychain (each device has its own session, as on the site). The login state comes from what is stored: if the Keychain refuses the write, the account appears as signed out.
- It stores the token and the expiry. `SessionCookie.set` writes; `.cleared` and `TablyError.sessionExpired` delete.
- A token past the stored expiry is not sent (counts as signed out), is deleted and the state stream announces the sign-out.
- An expired session only deletes the token if it is still the one that was sent in the request; an old request does not bring down a new login made in the meantime.
- If reading the account fails right after signing in, the login is undone, so no session is left without an account.
- `SessionStore` publishes the changes (`AccountRepository.sessionStates()`, an `AsyncStream<SessionState>` that starts with the current state and only repeats when it changes), for `SessionModel` to react in phase 6.
- Signing in stores the response cookie; if it comes without a cookie, it stores the `token` from the body. Then it reads `/user` to return the account.
- Signing out tries to end the session on the server and **always** deletes the local login, even without internet.
- Resetting the password also deletes the local login, because TabNews ends all of the account's sessions.
- Editing the profile reads the current account to know the username for the path, and returns the updated account.

### Cache

- Its own local database (`CacheStore`, a `@ModelActor` over a `ModelContainer` "TablyCache", without CloudKit), opened by `TablyDatabase` and in memory in the tests. It stays outside CloudKit and, when the synced database returns in phase 11, outside the migration plan and the person's data export.
- It stores each publication read (`CachedPublicationEntity`, key `usuario/slug` with the user in lowercase) and each list or comment tree (`CachedListEntity`, key like `feed.relevant.posts.1.30`, `contents.usuario.new.everything.2.30` or `comments.usuario/slug`), in JSON, with the date it was stored.
- Reading (`CachedPublicationRepository`, a decorator of the network repository): always the network first, and each good response updates the cache. Only the `.offline` error falls back to the cache; any other error goes up, even with a stored copy. Cache lists return with `source: .cache(data)`; publication and comments return without a mark.
- Feed, a person's publications, publication and comments use the cache. Parent, root, thumbnail and writes go straight to the network; editing and deleting delete the stored copy of the publication.
- Limit: 500 publications, 50 list pages and 100 comment trees, each type with its own limit, deleting the oldest on each write; reading many posts does not push out the feed.
- Editing writes the new version of the publication to the cache. The stored lists are not rewritten: offline, a list may show the previous version until the next read with internet.
- If the cache file does not open (corrupted or from another version), it is deleted and recreated; if it still does not open, the cache stays in memory. The app never fails to open because of the cache.

## Construction

- Conversion and error mapping are pure functions, tested with the payloads of the `TablyAPI` fixtures.
- Repositories are internal `struct`s that receive the `TabNewsGateway` (client and session) and, in step 3.4, the `CacheStore`; the tests use a fake `TabNewsTransport` and a fake credential vault, without network or Keychain.

## What stays with you

- Nothing in this phase.

## Steps

| Step | Delivery |
| --- | --- |
| 3.1 | Domain: entities, `Capability`, `Page`, `FeedQuery`, `PublicationDraft`, protocols and the new `TablyError` cases with text in the 10 languages — done on 2026-10-21 |
| 3.2 | Conversion, error mapping and the content and people repositories over `TablyAPI` — done on 2026-10-21 |
| 3.3 | Session: `KeychainCredentialStore`, `SessionStore` and the account repository (sign in, sign out, current account, sign up, activation, recovery, edit profile) — done on 2026-10-21 |
| 3.4 | Offline cache: local database, reading with fallback to the cache, limits and tests — done on 2026-10-21 |
