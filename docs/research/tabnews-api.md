# TabNews Backend API — Reference for tably

> **Source of truth:** https://github.com/filipedeschamps/tabnews.com.br @ commit `11aa57b` (2026-10-19 19:50 -0300).
> Verified by reading the handler code (`pages/api/v1/**/index.js`), `models/*`, `queries/*`, `errors/index.js`, `infra/migrations/*`, `infra/stored-procedures/*`, `next.config.js`. No server was run. Anything not provable from code is marked **(unconfirmed)**.
> Newest migration at this commit: `1742688128056_alter-table-activate-account-tokens-add-column-email.js` (no schema changes since).

Framework: Next.js 16 Pages Router, every handler is a `next-connect` router. There is no `middleware.js`/`proxy.js`; cross-cutting behavior is attached per route (`controller.injectRequestMetadata`, `authentication.injectAnonymousOrUser`, `controller.logRequest`, `cacheControl.*`). All paths are prefixed `/api/v1`.

## 0. Route summary (26 handler files, 34 method+path combos)

Auth legend: `anon` = no session needed; `session` = valid `session_id` cookie; `feat:X` = requester must have feature `X` (`authorization.canRequest`); `fw` = IP firewall rule.

| # | Method | Path | Auth | Purpose |
|---|---|---|---|---|
| 1 | POST | `/sessions` | anon (`create:session`) | Log in, returns token + sets cookie |
| 2 | DELETE | `/sessions` | session, `feat:read:session` | Log out (expire current session) |
| 3 | GET | `/user` | session, `feat:read:session` | Current user (+ daily reward, session renewal) |
| 4 | GET | `/users` | `feat:read:user:list` (mod) | Paginated list of all users |
| 5 | POST | `/users` | anon only (`create:user`) + fw + Cloudflare challenge | Sign up (browser only, see below) |
| 6 | GET | `/users/[username]` | anon | Public profile |
| 7 | PATCH | `/users/[username]` | `feat:update:user` (self) / `update:user:others` | Edit profile |
| 8 | DELETE | `/users/[username]` | `feat:ban:user` (mod) | Nuke (permanent ban) |
| 9 | PATCH | `/activation` | `feat:read:activation_token` (i.e. anon / not-yet-activated) | Activate account with emailed token |
| 10 | PATCH | `/email-confirmation` | none | Confirm email change with emailed token |
| 11 | POST | `/recovery` | anon (`username` variant needs `create:recovery_token:username`) | Request password-reset email |
| 12 | PATCH | `/recovery` | none | Reset password with emailed token |
| 13 | GET | `/contents` | anon | Global feed (relevant/new/old) |
| 14 | POST | `/contents` | `feat:create:content` + root/child feature + fw | Create post/comment/ad |
| 15 | GET | `/contents/rss` | anon | RSS 2.0 of 30 newest posts |
| 16 | GET | `/contents/[username]` | anon | A user's published contents |
| 17 | GET | `/contents/[username]/[slug]` | anon | One published content (full body) |
| 18 | PATCH | `/contents/[username]/[slug]` | `feat:update:content` (owner) / `update:content:others` | Edit / publish / delete content |
| 19 | GET | `/contents/[username]/[slug]/children` | anon | Comment tree |
| 20 | GET | `/contents/[username]/[slug]/parent` | anon | Immediate parent |
| 21 | GET | `/contents/[username]/[slug]/root` | anon | Root ancestor |
| 22 | POST | `/contents/[username]/[slug]/tabcoins` | `feat:update:content` | Vote (credit/debit) |
| 23 | GET | `/contents/[username]/[slug]/thumbnail` | anon | 1200×630 PNG OG image |
| 24 | GET | `/sponsored-beta` | anon | Random published ads |
| 25 | GET | `/status` | anon | Health check |
| 26 | GET | `/status/votes` | `feat:read:votes:others` (mod) | Vote graph (last 1000 votes) |
| 27 | GET | `/swr` | anon | `{ timestamp }` ping |
| 28 | GET | `/migrations` | `feat:read:migration` (admin) | Pending migrations |
| 29 | POST | `/migrations` | `feat:create:migration` (admin) | Run migrations |
| 30 | GET | `/events/firewall/[id]` | `feat:read:firewall` (mod) | Inspect a firewall event |
| 31 | POST | `/moderations/review_firewall/[id]` | `feat:review:firewall` (mod) | Confirm/undo a firewall event |
| 32 | GET | `/analytics/child-content-published` | anon | Daily comment counts (≈2 months) |
| 33 | GET | `/analytics/root-content-published` | anon | Daily post counts (≈2 months) |
| 34 | GET | `/analytics/users-created` | anon | Daily sign-up counts (≈2 months) |

Relevant to a reader client: 1–3, 5–7, 9–23, 24, 25. The rest are moderator/admin tools.

## Conventions (apply to every route)

**Base URL.** Production is served at `https://www.tabnews.com.br` (Vercel, region `gru1` per `vercel.json`). `infra/webserver.js` builds the host from `NEXT_PUBLIC_WEBSERVER_HOST`. That variable's production value is not in the repo, so the exact host is **(unconfirmed)**. It is the host used in `Link` pagination URLs.

**Authentication = the cookie only.** No `Authorization` header or bearer token is read anywhere. The server reads `request.cookies.session_id`. An iOS client must send `Cookie: session_id=<token>`, either through `HTTPCookieStorage` or by setting it from the `token` returned by `POST /sessions`.
- No cookie: the request runs as the **anonymous user**, whose features are `['read:activation_token', 'create:session', 'create:user']`. Protected routes then fail with **403** `"Usuário não pode executar esta operação."` (not 401).
- Malformed cookie (not 96 alphanumerics): **400** ValidationError, `key: "session_id"`.
- Unknown or expired session: **401** `"Usuário não possui sessão ativa."`, plus a `Set-Cookie` that clears `session_id`.
- Valid session whose user lacks `read:session` (e.g. firewall-blocked or nuked): **403** `"Você não possui permissão para executar esta ação."`.
- Anonymous-only features: a logged-in, activated user does **not** have `create:user` or `read:activation_token`. Signing up or activating while sending a cookie therefore gets 403.

**CSRF guard (new).** It applies when a `session_id` cookie is present and the method is not GET, HEAD or OPTIONS (`authentication.rejectUnsafeCookieRequest`):
- If `Sec-Fetch-Site` is present and is not `same-origin` or `none`, or `Origin` is present and its host differs from `Host`: **403** `"Requisições autenticadas por cookie não podem ser feitas a partir de outra origem."`. URLSession sends neither header by default, so it is unaffected.
- Then `assertJsonContentType`: if a `Content-Type` is sent, or the request has a body (`Content-Length > 0` or `Transfer-Encoding`), the media type must be `application/json`, else **415** (`name: "ValidationError"`, `status_code: 415`). `POST /sessions` always runs this check, even without a cookie. **Always send `Content-Type: application/json` with bodies.**

**Request bodies and query strings** go through Joi (`models/validator.js`) with `stripUnknown: true`, so unknown keys are silently dropped. The validated object must have at least 1 key. An empty JSON body `{}` on a route that validates its body returns **400** `"Objeto enviado deve ter no mínimo uma chave."`. Query booleans accept `true`/`false` strings, and numbers are coerced.

**Path `username` validation.** Every `[username]` path param is validated as alphanumeric, 3–30 chars, and not a reserved name: ~190 names such as `api`, `status`, `rss`, `me`, `tabnews`, plus anything starting with `favicon` or `manifest`. In production `admin` and `user` are reserved too. Violations return **400** `key: "username"`. Unknown or nuked users return **404** `key: "username"`.

**Error envelope** (`controller.onErrorHandler`; keys snake_cased by `snakeize`):
```json
{ "name": "ValidationError", "message": "...", "action": "...", "status_code": 400,
  "error_id": "uuid", "request_id": "uuid|x-vercel-id", "error_location_code": "MODEL:...",
  "key": "slug", "type": "string.min", "context": { } }
```
- `key`, `type`, `context`, and `error_location_code` appear only when set. `UnprocessableEntityError` (422) and `TooManyRequestsError` (429) never carry `key`.
- Names and statuses: `ValidationError` 400 (also 415), `UnauthorizedError` 401, `ForbiddenError` 403, `NotFoundError` 404, `MethodNotAllowedError` 405, `UnprocessableEntityError` 422, `TooManyRequestsError` 429.
- Anything else becomes `InternalServerError` 500 (or `ServiceError` 503) with a generic message and only `name, message, action, status_code, error_id, request_id, error_location_code`.
- All messages are Portuguese and meant for humans. Branch on `status_code` + `key` + `error_location_code`, never on `message`.

**Unmatched method:** 405 `"Método \"X\" não permitido para \"/url\"."`. **OPTIONS:** 200, empty body.

**CORS** (`next.config.js`, all `/api/*`): `Access-Control-Allow-Origin: *`, methods `GET,OPTIONS,PATCH,DELETE,POST,PUT`. This does not matter for native clients.

**Cache-Control** (`models/cache-control.js`). Exactly two values exist:
- `noCache` → `no-cache, no-store, max-age=0, must-revalidate`
- `swrMaxAge(N)` → `public, s-maxage=N, stale-while-revalidate`

A storable response is forbidden from carrying `Set-Cookie` (the server throws 500 internally), so every cookie-setting route is `noCache`.

**Wire types.**
- Timestamps are JS `Date.toJSON()` ISO-8601 with milliseconds and `Z` (`2026-10-19T22:50:47.123Z`). Exception: `updated_at` in `/status` and `/status/votes` comes from date-fns `formatISO`, so it has no fractional seconds and uses the server-local offset.
- Content TabCoin sums are Postgres `BIGINT`, but every content output passes through Joi `number()`, so JSON numbers are emitted. Users' `tabcoins`/`tabcash` are SQL `integer`.
- Per the tably convention, decode every field as Optional. Several routes legitimately omit fields (see each route).

---

## 1. Routes grouped by domain

### 1.1 Sessions / current user

#### POST `/api/v1/sessions` — log in
- Pipeline: JSON content-type assert → validate body → `canRequest('create:session')` (anonymous and activated users have it) → handler. Cache `noCache`.
- Body (both required): `email` (Joi email, 7–254, lowercased, trimmed), `password` (8–72, trimmed).
- Behavior: finds a non-nuked user by `LOWER(email)` and bcrypt-compares. Any mismatch (unknown email, wrong password, nuked user) waits until `ENUMERATION_DELAY_MS` (+0–10 ms jitter) has elapsed since the request started, then returns one unified error.
- **201** body (`create:session` filter): `{ id, token, expires_at, created_at, updated_at }`. `token` is 96 hex chars (`crypto.randomBytes(48)`), and the session lasts 30 days.
- `Set-Cookie: session_id=<token>; Max-Age=2592000; Path=/; HttpOnly; SameSite=Lax`, plus `; Secure` when `NODE_ENV=production` (attribute order may differ).
- Errors:
  - 400 validation (`key: email|password`)
  - 415 non-JSON
  - 401 `"Dados não conferem."` (`CONTROLLER:SESSIONS:POST_HANDLER:DATA_MISMATCH`)
  - 403 `"O seu usuário ainda não está ativado."` (`...USER_NOT_ACTIVATED`). This also emails a **new** activation link.
  - 403 `"Você não possui permissão para fazer login."` (`...CAN_NOT_CREATE_SESSION`): the user has neither `create:session` nor `read:activation_token` (e.g. firewall-blocked).

#### DELETE `/api/v1/sessions` — log out
- `canRequest('read:session')`, so no cookie means 403. No body is needed (no `Content-Type` is required when there is no body). Cache `noCache`.
- Expires **only the current** session (`expires_at = created_at - 1 day`).
- **200** `{ id, expires_at, created_at, updated_at }` (no token).
- `Set-Cookie: session_id=invalid; Max-Age=-1; Path=/; HttpOnly; SameSite=Lax[; Secure]`.

#### GET `/api/v1/user` — current user
- User is injected **with balance**; `canRequest('read:session')`. Cache `noCache`.
- **Session renewal:** if the session expires in less than 3 weeks (i.e. it is ≥ 9 days old), `expires_at` is reset to now + 30 days and the cookie is re-sent (`Set-Cookie`, **same token**).
- **Daily reward** (§5) is computed and added to `tabcoins` before responding.
- **200** (`read:user:self`): `{ id, username, email, description, notifications, features[], tabcoins, tabcash, created_at, updated_at }`.

### 1.2 Users

#### GET `/api/v1/users` — list (moderation)
- `canRequest('read:user:list')`. Query: `page` (int ≥ 1, default 1), `per_page` (int 1–100, default 30). Cache `noCache`.
- Order `updated_at DESC`. Includes nuked and unactivated users.
- **200**: array of `{ id, username, description, features, tabcoins, tabcash, created_at, updated_at }`. `description` is markdown-stripped and truncated to 255 chars.
- Headers `Link`, `X-Pagination-Total-Rows` (§4).

#### POST `/api/v1/users` — sign up
- **Behind a Cloudflare managed challenge on production (checked 24/10/2026).** `POST https://www.tabnews.com.br/api/v1/users` answers 403 with the "Just a moment..." HTML page instead of JSON, while `POST /sessions` and `/recovery` still answer JSON. Only a browser that passes the challenge (the Turnstile checkbox on `/cadastro`) can sign up, so Tably opens `/cadastro` in the in-app browser and has no native route for this.
- Pipeline: validate body → `canRequest('create:user')` (**anonymous only**; a logged-in user gets 403) → `firewall.canRequest('create:user')` → handler. Cache `noCache`.
- Body (all required): `username` (alphanumeric 3–30, trimmed, not reserved), `email` (7–254), `password` (8–72).
- Behavior:
  - Uniqueness is case-insensitive and counts only "live" users (activated, pending with an unexpired token, nuked, or with no token row).
  - Expired unactivated users that collide on username/email are **deleted** first.
  - The password is bcrypt-hashed, the user is created with `features: ['read:activation_token']`, a `create:user` event is written, and an activation email is sent (token valid **15 min**, link `/cadastro/ativar/<token_id>`).
- **201** (`read:user`): `{ id, username, description: "", features: ["read:activation_token"], tabcoins: 0, tabcash: 0, created_at, updated_at }`.
- **Anti-enumeration:** if only the **email** is taken, the response is still 201 with a fake object (random `id`) and no email is sent.
- Errors: 400 `"O \"username\" informado já está sendo usado."` (`key: username`); 400 validation/reserved name; 403 when logged in; 429 firewall (§7).

#### GET `/api/v1/users/[username]` — public profile
- Cache `swrMaxAge(10)` (`public, s-maxage=10, stale-while-revalidate`). No session is read.
- Case-insensitive lookup that excludes nuked users. Includes balance.
- **200** (`read:user`): `{ id, username, description, features, tabcoins, tabcash, created_at, updated_at }`.
- Errors: 400 invalid or reserved username; 404 `key: username`.

#### PATCH `/api/v1/users/[username]` — edit profile
- Pipeline: `noCache` → inject user → validate (query `username` required; body `username?`, `email?`, `password?`, `description?`, `notifications?`, at least one key) → `canRequest('update:user')` → handler.
- **Self** (`update:user` and target id == own id): all five fields are accepted, but:
  - `password` is **always discarded** (marked "TEMPORARY" in code). Change passwords via `/recovery`.
  - `email`: if it differs from the current one:
    - If the new email is taken by another live user, it is **silently dropped** (no error, no email).
    - Otherwise an email-confirmation token (15 min) is sent **to the new address** and the email is **not** changed now.
  - `username` collision → 400 `key: username`.
  - `description` ≤ 5000 chars (NUL stripped, trailing whitespace trimmed, `""` allowed); `notifications` boolean.
- **Other user**: requires `update:user:others`, else 403 `"Você não possui permissão para atualizar outro usuário."`. Only `description` is applied.
- An `update:user` event records `metadata.updatedFields` ⊂ `description|notifications|username` (+ `username: {old,new}`).
- **200**:
  - Self → `read:user:self` shape (includes `email`, `notifications`).
  - Other → `read:user` shape.
  - If nothing actually changed (e.g. only an email change was requested), the server echoes the injected user. That object was loaded **without balance**, so `tabcoins`/`tabcash` are **absent** in that case.
- Errors: 400 / 403 / 404 (target not found).

#### DELETE `/api/v1/users/[username]` — nuke
- `noCache`, `canRequest('ban:user')`. Body: `{ "ban_type": "nuke" }` (required; only value). Sent as a JSON body on DELETE.
- Writes a `ban:user` event, then `ban.nuke`:
  - removes all features and expires all sessions;
  - sets every non-deleted content to `deleted`;
  - undoes all balance operations of the user's `update:content:tabcoins` events from the last 2 weeks, plus every balance operation originated by the user id;
  - adds `nuked`.
- **200** (`read:user`): the user with `features: ["nuked"]`. `tabcoins`/`tabcash` are absent (no balance join).
- The handler's 422 "already nuked" branch is effectively unreachable, because the lookup excludes nuked users. A nuked target returns **404**.

### 1.3 Activation / email confirmation / password recovery

#### PATCH `/api/v1/activation`
- `canRequest('read:activation_token')`: passes for anonymous users; fails (403) for a logged-in activated user. Cache `noCache`.
- Body: `{ "token_id": "<uuid v4>" }` (required).
- Behavior:
  - Token not found → 404 (no `key`).
  - Token already used → **200 with the token** (idempotent).
  - Otherwise, in a transaction: the token must be unused and unexpired (else 404 `key: token_id`, "…ou expirou."); the user must still have `read:activation_token` (else 403). The user loses `read:activation_token` and gains `create:session, read:session, create:content, create:content:text_root, create:content:text_child, update:content, update:user`; the token is marked used.
- **200** (`read:activation_token`): `{ id, used, expires_at, created_at, updated_at }`.
- It does **not** create a session. Call `POST /sessions` afterwards.

#### PATCH `/api/v1/email-confirmation`
- No feature gate (anonymous OK). Cache `noCache`. Body: `{ "token_id": uuid }`.
- Atomically marks the token used, provided it is unused and unexpired (else 404 `key: token_id`). Then sets the user's email to the token's stored email. If that email has been taken meanwhile → 400 `key: email` (the token stays consumed).
- **200**: `{ id, used, expires_at, created_at, updated_at }`.

#### POST `/api/v1/recovery`
- No feature gate. Cache `noCache`. Body: `{ email? }` or `{ username? }`. Both are optional in the schema, but at least one key is required (else 400).
- `username` requires `create:recovery_token:username` (else 403). If both are sent, `username` wins.
- Behavior:
  - Unknown email → fake token, no email (anti-enumeration).
  - Unknown username → 404 `key: username`.
  - User already has ≥ 2 valid tokens → fake token, no email.
  - Otherwise a reset token is created (15 min) and emailed (`/cadastro/recuperar/<token_id>`).
- **201** (`read:recovery_token`): `{ used: false, expires_at, created_at, updated_at }`. **Never includes `id`**, real or fake.

#### PATCH `/api/v1/recovery`
- No feature gate. Cache `noCache`. Body (both required): `token_id` (uuid v4), `password` (8–72).
- An invalid, used, or expired token → 404 `key: token_id`.
- Otherwise it marks the token used, **expires all of the user's sessions**, bcrypt-updates the password, and writes an `update:user` event (`updatedFields: ['password']`).
- **200**: `{ used: true, expires_at, created_at, updated_at }`. It does not log in.

### 1.4 Contents

Content wire shape: see §2.2. Output always passes the Joi `content` schema, which strips internal columns (`path`, `total_rows`, `score`, `parent_owner_id`) and defaults `type` to `"content"` when it is missing.

#### GET `/api/v1/contents` — global feed
- Cache `swrMaxAge(10)`. Anonymous view.
- Query:
  - `page` (int ≥ 1, default 1)
  - `per_page` (1–100, default 30)
  - `strategy` ∈ `relevant` (default) | `new` | `old`
  - `with_root` (bool)
  - `with_children` (bool)
- Filter: `status='published'`, `type='content'` (ads are excluded).
  - Default (`with_children` absent/false): roots only (`parent_id IS NULL`), **no `body`**.
  - `with_children=true`: roots + comments. Comments get `body` = plain text (markdown stripped) truncated to 255; roots have `body` removed.
  - `with_children=true&with_root=false`: comments only.
- Strategies:
  - `new` = `published_at DESC`; `old` = `published_at ASC`.
  - `relevant` with roots only → the SQL ranked feed (§5.6). It is a **finite** pool: only roots with `tabcoins > 0` from the last 7 days, or with a recent reply. `X-Pagination-Total-Rows` is the pool size, and pages past the end are `[]`.
  - `relevant` with `with_children=true` → fetches the page by `published_at DESC`, then re-sorts **within the page** with the JS score (§5.6).
  - Edge case: `with_root=false` without `with_children=true` under `relevant` still returns the global ranked roots, because the ranked SQL ignores `with_root`. Under `new`/`old` it returns `[]`.
- Ranked-feed rows also lack `type` in SQL, so `type` is defaulted to `"content"` on output.
- **200**: `Content[]` with `id, owner_id, parent_id, slug, title, status, type, source_url, created_at, updated_at, published_at, deleted_at, owner_username, tabcoins, tabcoins_credit, tabcoins_debit, children_deep_count` (+ `body` as described). Headers `Link`, `X-Pagination-Total-Rows`.

#### POST `/api/v1/contents` — create post / comment / ad
- Pipeline: `noCache` → inject user → validate body → `canRequest('create:content')` → firewall (`create:content:text_root` if no `parent_id`, else `create:content:text_child`) → handler.
- Body:

| field | type | rules |
|---|---|---|
| `parent_id` | uuid v4 \| null | optional; present → comment |
| `slug` | string | optional; trimmed, truncated to 160 UTF-8 bytes, trailing `-` stripped, `^[a-z0-9](-?[a-z0-9])*$`. Default: slugified `title` (lib `slug`, `%`→"por cento", `&`→"e"), or a random uuid if there is no title |
| `title` | string \| null | optional, 1–255, NUL stripped, trimmed; **required for roots** (400 `key: title`) |
| `body` | string | **required**, 1–20000, must start with a visible char, must be non-empty after markdown removal (`"Markdown deve conter algum texto."`), NUL stripped, trailing whitespace trimmed |
| `status` | `draft` \| `published` | optional, default `draft`; `deleted`/`firewall` pass the schema but are rejected with 400 `key: status` |
| `type` | `content` \| `ad` | optional, default `content`; **root only**. The JSON key is `type`; the old doc's `content_type` was the schema name, not the field. Comments are always `content` |
| `source_url` | string \| null | optional, ≤ 2000, must match `^https?://…` (lowercase-domain regex) |

- Feature checks:
  - root needs `create:content:text_root` (403 `...TEXT_ROOT:FEATURE_NOT_FOUND`);
  - comment needs `create:content:text_child` (403).
- Behavior:
  - A `create:content:text_root|child` event is written, then the content is inserted with `path = parent.path + [parent.id]`.
  - `parent_id` must exist (any status; the insert does not check the parent's status) → else 400 `key: parent_id` `"Você está tentando criar um comentário em um conteúdo que não existe."`.
  - Duplicate `(owner, slug)` among non-deleted contents → 400 `key: slug` `"O conteúdo enviado parece ser duplicado."`.
  - `published` sets `published_at` and runs the TabCoin logic (§5.2).
  - `type: "ad"` always costs 100 TabCash at creation (§5.3), draft or not.
  - A **published** comment on someone else's content triggers a reply email to the parent owner (skipped if the owner's `notifications === false`).
- **201** (`read:content`): `{ id, owner_id, parent_id, slug, title, body, status, type, source_url, created_at, updated_at, published_at, deleted_at, owner_username, tabcoins, tabcoins_credit, tabcoins_debit }`, plus `tabcash` for ads. **No `children_deep_count`**.
- **NDJSON:** for a comment with `Accept: application/x-ndjson`, the response is `Content-Type: application/x-ndjson`, line 1 = the created content. If the reply email then fails, a second line carries the error object (the status is already 201).
- Errors:
  - 400 validation/title/slug/parent
  - 403 features, or 403 `"Não é possível publicar porque há outras publicações mal avaliadas…"` (negative prestige, §5.2)
  - 422 `"Não foi possível criar a publicação."` (needs 100 TabCash)
  - 429 firewall

#### GET `/api/v1/contents/[username]` — a user's contents
- Cache `swrMaxAge(10)`. Query: `page`, `per_page`, `strategy` (default `relevant`), `with_root`, `with_children`.
- Filter: owner = `username`, `status='published'`, **no `type` filter**, so the user's **ads are included** (`type: "ad"`).
  - Default returns **roots and comments**: `with_children=false` → roots only; `with_root=false` → comments only.
- Body is always post-processed: roots have `body` removed; comments get plain-text `body` ≤ 255.
- `relevant` here is page-local JS re-ranking of a `published_at DESC` page (never the global SQL).
- **200** `Content[]` + `Link` / `X-Pagination-Total-Rows`. 404 if the user is unknown or nuked.

#### GET `/api/v1/contents/[username]/[slug]`
- Cache `swrMaxAge(10)`. Only `status='published'` (drafts are not retrievable through any GET).
- **200** (`read:content`): full Content including `body` (raw markdown) and `children_deep_count`.
- **404** `key: slug` `"O conteúdo informado não foi encontrado no sistema."`, or 404 `key: username`.

#### PATCH `/api/v1/contents/[username]/[slug]`
- Pipeline: `noCache` → inject user → validate (body: `slug?`, `title?`, `body?`, `status?`, `source_url?`, at least one key; same rules as POST; `type` and `parent_id` cannot be changed) → `canRequest('update:content')` → handler.
- Steps:
  1. Looks up the content with status `draft` or `published`. Deleted and firewall contents → **404** `key: slug`.
  2. Owner, or `update:content:others`, else 403.
  3. The root/child creation feature is also required (403).
- Rules:
  - `status: "firewall"` → 400.
  - published → `draft` → 400 `"Não é possível alterar para rascunho um conteúdo já publicado."`.
  - Root without title after merge → 400.
  - First publish sets `published_at` (kept forever afterwards).
  - `deleted` sets `deleted_at`. **Delete = PATCH `{ "status": "deleted" }`.**
  - TabCoin credit/debit runs (§5.2). Duplicate slug → 400 `key: slug`.
- **200** (`read:content`): updated Content (no `children_deep_count`).
  - If the result is not `published` and the requester is **not the owner** (e.g. a moderator deleting), then `title, body, slug, source_url, owner_id, owner_username, tabcoins, tabcoins_credit, tabcoins_debit` are removed from the output.

#### GET `/api/v1/contents/[username]/[slug]/children` — comment tree
- Cache `swrMaxAge(10)`. The target must be published (else 404 `key: slug`).
- **200**: array of the target's direct children, each node `Content & { body (full markdown), children: Node[], children_deep_count }`.
  - Only published descendants are fetched.
  - Siblings are sorted by the JS relevance score (§5.6).
  - `children_deep_count` = number of published descendants of that node.
- **Placeholder nodes:** if an intermediate comment is not published but has published descendants, the tree contains a synthetic node with only `{ id, parent_id, children, children_deep_count }` (+ defaulted `type: "content"`). Decode everything as optional.

#### GET `/api/v1/contents/[username]/[slug]/parent`
- Cache `swrMaxAge(10)`. The target must be published (404 `key: slug`). A root target → 404 `key: parent_id` `"O conteúdo requisitado é um conteúdo raiz."`.
- **200** (`read:content`): the parent, fetched **without a status filter**. If the parent is not published, the anonymous filter strips `title, body, slug, source_url, owner_id, owner_username, tabcoins*`, leaving `{ id, parent_id, status, type, created_at, updated_at, published_at, deleted_at, children_deep_count }`.

#### GET `/api/v1/contents/[username]/[slug]/root`
- Same as `/parent`, but returns `path[0]` (the root post). Same 404s and the same stripping rule.

#### GET `/api/v1/contents/[username]/[slug]/thumbnail`
- Cache `swrMaxAge(60)`. Published content of any type. **200** `Content-Type: image/png`, 1200×630 (satori + resvg).
- 404 `key: slug` `"Este conteúdo não está disponível."`.

#### GET `/api/v1/contents/rss`
- Cache `swrMaxAge(60)`. `Content-Type: text/xml; charset=utf-8`, plus `Content-Security-Policy: default-src 'none'; style-src 'unsafe-inline'; sandbox`.
- RSS 2.0 (`feed` lib): the 30 newest published roots of `type='content'`. Item description = plain text ≤ 190 chars; `language: pt`.
- Also reachable at `/recentes/rss` (rewrite); `/rss` and `/rss.xml` redirect there.

### 1.5 TabCoins (voting)

#### POST `/api/v1/contents/[username]/[slug]/tabcoins`
- Inject user → `noCache` → validate (query `username`, `slug`; body `transaction_type` required ∈ `credit|debit`) → `canRequest('update:content')`.
- Behavior:
  - Content must be published (any type, root or comment) → else 404 `key: slug`.
  - Own content → **422** `"Você não pode realizar esta operação em conteúdos de sua própria autoria."` (no `key`).
  - Rate guard: counts `update:content:tabcoins` events for this content in the last **72 h**. If the count for this **IP > 2** or for this **user > 2**, it returns **400** `"Você está tentando qualificar muitas vezes o mesmo conteúdo."` (no key). Up to **3** votes per user/IP per content per 72 h succeed; the 4th fails. Credit and debit share the counter. There is no "unvote".
  - Writes the event and calls `balance.rateContent` (§5.1) in a SERIALIZABLE transaction, with up to 5 retries on serialization failure.
- **201** (`read:content:tabcoins`): `{ tabcoins, tabcoins_credit (≥0), tabcoins_debit (≤0) }`. These are the content's new totals.
- Errors:
  - 422 `"Não foi possível adicionar TabCoins nesta publicação."` (voter would go below 0; needs ≥ 2)
  - 422 `"Muitos votos ao mesmo tempo."` (retries exhausted)

### 1.6 Ads (TabCash)

#### GET `/api/v1/sponsored-beta`
- Cache `swrMaxAge(10)`. Query (all optional):
  - `per_page` (1–100, **default 30**)
  - `owner_id` (uuid v4)
  - `ignore_id` (uuid v4)
  - `flexible` (bool, default false)
- `ORDER BY RANDOM()` over published `type='ad'`. If `owner_id` yields nothing and `flexible=true`, it retries without the owner filter (keeping `ignore_id`).
- **200** (`read:ad:list`): `[{ id, slug, title, source_url, owner_username, type: "markdown" }]`.
  - Correction: the SQL selects `ad_type`, but the output schema maps the ad type to key **`type`** (default `"markdown"`) and strips `ad_type`. This is based on Joi `stripUnknown` + `default` semantics, not on a running server.
- No body, no tabcoins. Ad creation is `POST /contents` with `type: "ad"`.

### 1.7 Health / status

#### GET `/api/v1/status`
- Cache `swrMaxAge(5)`. **200**, or **503** if the DB check failed:
```jsonc
{ "updated_at": "2026-10-19T22:50:47Z",          // date-fns formatISO, no ms
  "dependencies": {
    "database": { "status": "healthy", "max_connections": 97, // max_connections − superuser_reserved
                  "opened_connections": 12, "latency": { "first_query": 1.2, "second_query": 0.8, "third_query": 0.5 }, // ms floats
                  "version": "14.17" },            // unhealthy → only { "status": "unhealthy" }
    "webserver": { "status": "healthy", "provider": "vercel|local", "environment": "production|preview|local",
                   "aws_region", "vercel_region", "timezone", "last_commit_author",
                   "last_commit_message", "last_commit_message_sha", "version": "v24.x" } } }
```
(Webserver fields come from env vars and may be absent.)

#### GET `/api/v1/status/votes` (mod)
- `noCache`, `canRequest('read:votes:others')`. **200** `{ updated_at, votesGraph: { nodes, edges } }` built from the last 1000 `update:content:tabcoins` events:
  - user nodes `{ id: 7-char md5 hash, group: "users"|"nuked", username, votes }`;
  - IP nodes `{ id: int, group: "IPs" }` for IPs shared by more than one voter;
  - vote edges `{ id, from, to, type: "credit"|"debit", value }`;
  - network edges `{ id, from, to: ipId, type: "network" }`.
- (A `shared: true` flag is set on user nodes and then overwritten during username enrichment, so it does not survive in this mode.)

#### GET `/api/v1/swr`
- `noCache`. **200** `{ "timestamp": <ms epoch> }`.

### 1.8 Migrations (admin)
- **GET** `/api/v1/migrations`: `canRequest('read:migration')`, **200** array of pending migrations.
- **POST** `/api/v1/migrations`: `canRequest('create:migration')`, **201** if any ran (array of run migrations), **200** with `[]` if none.
- Both `noCache`. Item shape comes from node-pg-migrate (likely `{ path, name, timestamp }`), not defined in this repo **(unconfirmed)**.

### 1.9 Firewall / moderation

#### GET `/api/v1/events/firewall/[id]`
- `noCache`, validates `id` (uuid v4) → `canRequest('read:firewall')`.
- Collects all events transitively linked by shared `metadata.users` / `metadata.contents`. **404** `key: id` if `id` is not a `firewall:*` event.
- **200** (`read:firewall`, Joi `firewall_event`):
  - `affected.users` (required): `[{ id, username, description, features, tabcoins, tabcash, created_at, updated_at }]`
  - `affected.contents?`: `Content[]`
  - `events`: `[{ id, type, originator_user_id, metadata, created_at }]` (`originator_ip` removed)

#### POST `/api/v1/moderations/review_firewall/[id]`
- `noCache`, validates `id` + body `{ "action": "confirm" | "undo" }` (required; the schema key is named `firewall_review_action` but the field is `action`) → `canRequest('review:firewall')`.
- Errors: 404 if there are no related events; 400 `key: id` `"…evento que já foi analisado."` if a `moderation:*` event is already related.
- In one transaction it creates the `moderation:*` event:
  - **confirm users** → add `nuked`.
  - **confirm contents** → `status='deleted'` (keeps an existing `deleted_at`).
  - **undo users** → users with other features get `create:session, read:session` back; users with none (or only `nuked`) get `read:activation_token`.
  - **undo contents** → status `published` if `deleted_at IS NULL`, else `deleted`. All balance operations originated by the related events are undone.
- **200** (`read:firewall`): `{ affected: { users, contents? }, events: [...related, newEvent] }`.

### 1.10 Analytics (public)
All three: cache `swrMaxAge(300)`, **200** array of one row per day from `date_trunc('day', now() − 2 months)` to today (~62 rows), `date` formatted `"dd/mm"` (DB timezone). Counts are by **`created_at`, for all statuses** (drafts and deleted included), not only published.
- `/analytics/child-content-published` → `[{ date, respostas }]` (contents with `parent_id`).
- `/analytics/root-content-published` → `[{ date, conteudos }]` (roots, any type).
- `/analytics/users-created` → `[{ date, cadastros }]`.

---

## 2. Data models

### 2.1 Wire shapes (what the API actually emits)

```ts
// Session (POST /sessions → with token; DELETE /sessions → without)
interface Session { id: UUID; token?: string /*96 hex*/; expires_at: Date; created_at: Date; updated_at: Date }

// Public user — read:user / read:user:list / firewall users
interface User { id: UUID; username: string; description: string; features: Feature[];
  tabcoins?: number; tabcash?: number; created_at: Date; updated_at: Date }

// Self — read:user:self (GET /user, PATCH self)
interface SelfUser extends User { email: string; notifications: boolean }

// Tokens
interface ActivationToken      { id: UUID; used: boolean; expires_at: Date; created_at: Date; updated_at: Date }
interface EmailConfirmationToken { id: UUID; used: boolean; expires_at: Date; created_at: Date; updated_at: Date }
interface RecoveryToken        { used: boolean; expires_at: Date; created_at: Date; updated_at: Date } // never has id

// Vote result
interface TabcoinsBalance { tabcoins: number; tabcoins_credit: number /*≥0*/; tabcoins_debit: number /*≤0*/ }

// Ad (sponsored-beta)
interface Ad { id: UUID; slug: string; title: string; source_url: string | null; owner_username: string; type: 'markdown' }

// Error
interface APIError { name: string; message: string; action: string; status_code: number; error_id: UUID;
  request_id: string; error_location_code?: string; key?: string; type?: string; context?: object }
```

### 2.2 Content (Joi `content` output schema)
```ts
interface Content {
  id: UUID;
  owner_id?: UUID;            // stripped for non-published content seen by non-owner
  parent_id: UUID | null;     // null = root post
  slug?: string;              // ≤160 utf8 bytes on input (DB check ≤256)
  title?: string | null;      // ≤255; null/absent on most comments
  body?: string;              // see per-route rules (absent / 255-char plain text / full markdown)
  status: 'draft' | 'published' | 'deleted' | 'firewall';
  type: 'content' | 'ad';     // output schema only allows these; defaulted to 'content' when missing
  source_url?: string | null;
  created_at: Date; updated_at: Date;
  published_at: Date | null; deleted_at: Date | null;
  owner_username?: string;
  tabcoins?: number; tabcoins_credit?: number; tabcoins_debit?: number;
  children_deep_count?: number; // published descendants; absent on POST/PATCH responses
  tabcash?: number;             // only on POST of an ad (ad budget)
  children?: Content[];         // only in /children tree
}
```
Field presence by route: list routes have no `body` on roots; `/[slug]`, `/parent`, `/root`, and the tree have a full `body`; POST/PATCH have a full `body` and no `children_deep_count`. Slug uniqueness: unique per `(owner_id, slug)` among non-deleted rows (partial index `WHERE deleted_at IS NULL`).

### 2.3 Event (firewall routes)
```ts
interface Event { id: UUID; type: EventType; originator_user_id: UUID | null; metadata: object; created_at: Date }
```
Metadata by type:
- `create:user`: `{id}`
- `update:user`: `{id, updatedFields[], username?{old,new}}`
- `create|update:content:text_*`: `{id}`
- `update:content:tabcoins`: `{transaction_type, from_user_id, content_owner_id, content_id, amount: 2}`
- `firewall:block_users`: `{from_rule, users[]}`
- `firewall:block_contents:*`: `{from_rule, contents[]}`
- `moderation:*`: `{related_events[], users?[], contents?[]}`
- `ban:user`: `{ban_type, user_id}`
- `reward:user:tabcoins`: `{reward_type: 'daily', amount}`

### 2.4 Database tables (`infra/migrations`)
- `users`:
  - `id` uuid, `username` varchar(30), `email` varchar(254), `password` (bcrypt), `features` varchar[] default `{}`
  - `description` text ≤ 5000 default `''`, `notifications` bool default true
  - `rewarded_at` timestamptz, `created_at`, `updated_at`
  - Lower-username index.
- `sessions`: `id, token, user_id, expires_at, created_at, updated_at`.
- `contents`:
  - `id, parent_id, owner_id`, `slug` ≤ 256, `title` ≤ 256, `body` ≤ 20000, `status` CHECK ∈ draft/published/deleted/firewall, `source_url` ≤ 2000
  - `published_at, deleted_at, created_at, updated_at`, `path` uuid[] (ancestor ids, GIN-indexed)
  - `type content_types_enum('content','pitch','ad')`. `'pitch'` exists in the DB enum but is not accepted or emitted by the API validator.
- `events`: `id, type, originator_user_id, originator_ip inet, metadata jsonb, created_at`.
- Balance tables:
  - `user_tabcoin_operations` / `user_tabcash_operations`: `{id, sequence, recipient_id, amount, originator_type ('event'|'content'|'user'), originator_id, created_at}`
  - `content_tabcoin_operations` (+ `balance_type` ∈ `credit|debit|initial`)
  - `ad_tabcash_operations` (+ `balance_type 'budget'`)
- SQL functions: `get_user_current_tabcoins`, `get_user_current_tabcash`, `get_content_current_tabcoins`, `get_ad_current_tabcash` (integer); `get_content_balance_credit_debit(uuid) → (total_balance, total_credit, total_debit BIGINT)`.
- Tokens, all 15-minute expiry:
  - `activate_account_tokens {id, user_id, used, expires_at, email, created_at, updated_at}`
  - `reset_password_tokens {id, user_id, used, expires_at, created_at, updated_at}`
  - `email_confirmation_tokens {id, user_id, email, used, expires_at, created_at, updated_at}`

---

## 3. Enums

- **Content status:** `draft | published | deleted | firewall`.
  - Create accepts only `draft|published`; update accepts `draft|published|deleted` (with transition rules).
  - `firewall` is set only by the IP firewall.
  - Public GETs only ever return `published`, except a stripped parent/root.
- **Content type:** `content | ad` on the wire (DB enum also has `pitch`). Ad display type: `markdown` (only value).
- **Strategy:** `relevant` (default) | `new` | `old`.
- **transaction_type:** `credit | debit`. **ban_type:** `nuke`. **Firewall review `action`:** `confirm | undo`.
- **Internal balance types:** `user:tabcoin, user:tabcash, ad:budget, content:tabcoin:credit|debit|initial`.
- **Event types:** `create:user, update:user, ban:user, create:content:text_root, create:content:text_child, update:content:text_root, update:content:text_child, update:content:tabcoins, firewall:block_users, firewall:block_contents:text_root, firewall:block_contents:text_child, moderation:block_users, moderation:block_contents:text_root, moderation:block_contents:text_child, moderation:unblock_users, moderation:unblock_contents:text_root, moderation:unblock_contents:text_child, reward:user:tabcoins, system:update:tabcoins`.
- **User features** (`models/user-features.js`, 28 values; decode unknown values gracefully):

| Group | Features |
|---|---|
| user | `create:user`, `read:user`, `read:user:self`, `update:user` |
| migration | `read:migration`, `create:migration` |
| tokens | `read:activation_token`, `read:recovery_token`, `read:email_confirmation_token` |
| session | `create:session`, `read:session` |
| content | `read:content`, `update:content`, `create:content`, `create:content:text_root`, `create:content:text_child`, `read:content:list`, `read:content:tabcoins` |
| moderation | `read:user:list`, `read:votes:others`, `update:content:others`, `update:user:others`, `ban:user`, `create:recovery_token:username`, `read:firewall`, `review:firewall` |
| banned | `nuked` |
| ads | `read:ad:list` |

Feature sets by account state:
- **Anonymous:** `read:activation_token, create:session, create:user`.
- **New signup:** `read:activation_token`.
- **Activated:** `create:session, read:session, create:content, create:content:text_root, create:content:text_child, update:content, update:user`.
- **Firewall-blocked signup:** loses `read:activation_token, read:recovery_token, create:session, read:session`.
- **Nuked:** `nuked` only.

Note: `read:user`, `read:content`, `read:content:list`, `read:content:tabcoins`, `read:ad:list`, `read:recovery_token`, and `read:email_confirmation_token` are output-filter names. They are never checked against user features.

---

## 4. Pagination

- Offset-based, with no cursor and no pagination fields in the body. Used by `GET /contents`, `GET /contents/[username]`, `GET /users`.
- Query: `page` (int, 1 … 9007199254740990, default 1), `per_page` (int 1–100, default 30).
- Totals come from `COUNT(*) OVER()` in the same query, with a count query fallback when the page is empty.
- `pagination = { currentPage, totalRows, perPage, firstPage: 1, lastPage: ceil(total/per_page) || 1, nextPage: page >= lastPage ? null : page+1, previousPage: page <= 1 ? null : (page > lastPage ? lastPage : page-1) }`.
- Headers (`controller.injectPaginationHeaders`):
  - `Link`: `<{host}{pathname}?{params}>; rel="first", …; rel="prev", …; rel="next", …; rel="last"`. `prev` and `next` are omitted when null. Params are re-emitted from the **validated** query in the order `strategy, with_root, with_children, page, per_page` (content routes) or `page, per_page` (users). Defaults are included: `strategy=relevant`, `per_page=30`; `with_*` appear only if sent.
  - `X-Pagination-Total-Rows`: integer total. It is the only `X-Pagination-*` header.
- For the global `relevant` feed, the total is the ranked pool size (§5.6), not all published posts.

---

## 5. TabCoin & TabCash economics (from code)

### 5.1 Voting (`balance.rateContent`)
Per successful vote, all in one CTE:
- voter **−2 TabCoins**, voter **+1 TabCash**;
- content **±1** (`content_tabcoin_operations`, `balance_type` = `credit`|`debit`);
- content owner **±1 TabCoin**.

If the voter's TabCoins would go below 0 → 422 and rollback. Limits: 3 votes per user and per IP per content per 72 h; no self-votes; SERIALIZABLE with 5 retries.

### 5.2 Publishing / unpublishing (`content.creditOrDebitTabCoins`)
- **First publish** (created as `published`, or `draft→published`):
  1. `prestige = prestige.getByUserId(owner, { isRoot: !parent_id })` (§5.4). If `prestige < 0` → **403**, and the content is not published.
  2. If `type !== 'content'` (ads), user earnings = 0.
  3. If the body has fewer than **5** runs of ≥ 5 ASCII letters (`body.split(/[a-z]{5,}/i, 6).length < 6`), **nothing is credited**: neither the content's initial coin nor the user's.
  4. A comment on one's own content → nothing is credited.
  5. Otherwise the user gets `+prestige` TabCoins (if > 0) and the content gets `+1` (`balance_type='initial'`).
- **Unpublish** (`published → deleted`; `→ draft` is forbidden):
  - If the content's `tabcoins > 0`, it debits the owner's total earnings tied to this content (publish reward + net ±1s received from votes).
  - Otherwise it debits only the initial publish reward. The content's own balance is untouched.
- No balance changes for never-published content or for transitions out of `deleted`/`firewall`.

### 5.3 TabCash / ads (`content.updateTabCashBalance`)
- Creating a `type: "ad"` content (on create, regardless of status) debits **100 TabCash** from the owner and credits 100 to the ad's `ad:budget`. Insufficient TabCash → 422 (`"Você precisa de pelo menos 100 TabCash…"`).
- The only TabCash source in code is voting (+1 per vote cast).

### 5.4 Prestige (`models/prestige.js`, `queries/prestigeQueries.js#byUserId`)
- Window: the owner's published `type='content'` items (roots only if `isRoot`), as the union of:
  - the 20 most recent after skipping the newest 3;
  - the 20 most recent published before *now − 2 days*.
  The oldest 20 of that union are then averaged on current TabCoins. With no items, the mean is 1.
- Levels:

| mean ≤ | −1 | 0 | 1 | 2 | 3 | 4 | 5 | 6 | 7 |
|---|---|---|---|---|---|---|---|---|---|
| root | 0.5 | 1.1 | 1.2 | 1.3 | 1.4 | 1.6 | 1.8 | 2.1 | 2.4 |
| child | 0.4 | 1.0 | 1.1 | 1.2 | 1.25 | 1.3 | 1.5 | 1.7 | 2.0 |

  Above the table: `ceil(mean + 5)`. A brand-new user therefore has prestige 0 and earns 0 TabCoins per publish.

### 5.5 Daily reward (`models/reward.js`, on `GET /user`)
- Only once per UTC day.
- Concurrency is now guarded by a conditional `UPDATE users SET rewarded_at … WHERE rewarded_at < today-UTC` (row lock). The loser of a race gets 0. `rewarded_at` is bumped even when the reward is 0.
- `prestigeFactor = prestige.getByUserId(id)` (child table, all contents).
- `tabcoinsFactor = tabcoins <= 0 ? 0 : floor((tabcoins / 20)^2)`.
- `contentAgeFactor = ceil((now − created_at of newest published type='content') / 1 week)`; 0 if none.
- `reward = prestige > tabcoinsFactor && contentAgeFactor > 0 ? ceil((prestige − tabcoinsFactor) / contentAgeFactor) : 0`.
- It writes a `reward:user:tabcoins` event plus a user TabCoin credit. The returned `tabcoins` already includes it.

### 5.6 Ranking
- **JS score** (`rankContentListByRelevance`; used for comment trees, per-user lists, and `with_children` feeds):
  - unpublished = −10;
  - `age` = now − `published_at`; `boost = age < 10 min ? 3 : 1`; `gravity = exp(−age / 6 h)`;
  - `s = (tabcoins − 0.5) × boost`; `score = tabcoins > 0 ? s × (1 + gravity) : s × (1 − gravity)`;
  - sorted descending.
- **Global relevant feed** (`queries/rankingQueries.js#rankedContent`):
  - Candidates are published non-ad roots that are either published within 7 days, or have received a published reply within 1 day from someone other than the author. They are **filtered to `tabcoins > 0`**.
  - `score = 3 × tabcoins + count(distinct other-user commenters with published replies)`.
  - Groups:
    1. ≤ 36 h & score > 16 (limit 10)
    2. ≤ 24 h & score > 8 (cumulative limit 20 with group 1)
    3. newest per owner ≤ 12 h (limit 4)
    4. ≤ 36 h & score > 11 (limit 10)
    5. ≤ 3 d & score > 8 (limit 10)
    6. the rest
  - Final order: `rank_group, score DESC, published_at DESC`, then `LIMIT per_page OFFSET (page−1)×per_page`.
  - Rows have no `body`/`type` (type defaults to `content` on output).

### 5.7 Nuke and firewall side effects
- Nuke: see §1.2.
- Firewall content block: affected contents get `status='firewall'` and their publish rewards are reversed via `creditOrDebitTabCoins`.

---

## 6. Running locally

Sources: `README.md`, `.env`, `infra/docker-compose.development.yml`, `package.json`, `infra/scripts/seed-database.js`.

- **Requirements:** Node.js v24 (README: "LTS v24, v24.14.1+"; `.nvmrc` = 24; `engines.node` = `24.x`), Docker Engine 17.12+ with Compose 1.29.2+.
- `npm install` then `npm run dev`. This runs `services:seed` (kill port 3000 → `docker compose up -d` → `migration:run` (node-pg-migrate) → `migration:seed` → Umami config), then `next dev`, then stops services on exit.
- **Services:**
  - `postgres:14.17-alpine` on `localhost:54320` (user `local_user` / `local_password`, db `tabnews`);
  - mailcatcher SMTP `1025`, web UI `http://localhost:1080`;
  - Umami `http://localhost:3001`;
  - web/API on `http://localhost:3000` (`/api/v1/status`).
- **.env keys:**
  - Postgres: `POSTGRES_USER/PASSWORD/DB/HOST/PORT`, `DATABASE_URL`
  - Web: `NEXT_PUBLIC_WEBSERVER_HOST=localhost`, `NEXT_PUBLIC_WEBSERVER_PORT=3000`
  - Search: `NEXT_PUBLIC_SEARCH_ID/URL`
  - Turnstile: `NEXT_PUBLIC_CLOUDFLARE_TURNSTILE_SITE_KEY` (test key)
  - Email: `EMAIL_SMTP_HOST/PORT`, `EMAIL_HTTP_HOST/PORT`, `EMAIL_USER`, `EMAIL_PASSWORD`
  - `ENUMERATION_DELAY_MS` (empty → 0)
  - Umami: `UMAMI_DB`, `UMAMI_PORT`, `NEXT_PUBLIC_UMAMI_ENDPOINT`, `NEXT_PUBLIC_UMAMI_WEBSITE_ID`
  - Axiom: `AXIOM_DATASET`, `AXIOM_TOKEN`
- **Seed users** (password `password` for both):
  - `admin@admin.com` (username `admin`): `create:session, read:session, create:content, create:content:text_root, create:content:text_child, update:content, update:user, update:user:others, ban:user, read:migration, create:migration, update:content:others, create:recovery_token:username, read:votes:others, read:user:list, read:firewall, review:firewall`.
  - `user@user.com` (username `user`): the standard activated set.
  - `admin`/`user` are only reserved in serverless (Vercel) environments.
- The seed also installs the three `firewall_create_*` functions from `infra/stored-procedures/`. The side-effect functions come from migration `1715808011643`.
- Manual signup: `http://localhost:3000/cadastro` with any valid-format email; read the activation email at `http://localhost:1080`. For local testing from a simulator, `http://localhost:3000` works (cookie without `Secure` outside `NODE_ENV=production`).
- Tests: `npm test` (services + vitest).

---

## 7. Production notes

- **Host and runtime:** `https://www.tabnews.com.br/api/v1` (host value **unconfirmed** from code; see Conventions). Vercel, `gru1`. Session cookies are `Secure`.
- **Client IP** (`models/ip.js`): `cf-connecting-ip` when the proxy hop is a Cloudflare range, else the last entry of `x-vercel-proxied-for`. This IP drives vote and firewall limits.
- **IP firewall** (`models/firewall/rules.js`): runs on `POST /users`, and on `POST /contents` (root vs comment rules).
  - The repo's stored procedures (seeded locally) block when the IP already produced **≥ 2** events of that type in the last **5 seconds**. Production procedures are deployed out of band. If the function is missing, the rule passes (`UNDEFINED_FUNCTION`). Production thresholds are therefore **(unconfirmed)**.
  - On trigger the request returns **429** (the new resource is not created) and a side effect runs:
    - contents created from that IP in the last **10 min** → `status='firewall'` (disappear from public GETs), TabCoins reversed, owners emailed;
    - users created from that IP in the last **30 min** lose login/activation features and are emailed.
  - Moderators review via §1.9.
- **Other limits:** votes are capped at 3 per user/IP per content per 72 h. There is no generic HTTP rate limiter, request-count header, or `Retry-After` in this repo. Platform limits (Vercel/Cloudflare) are not configured here.
- **Login timing:** failures are padded to `ENUMERATION_DELAY_MS` (a warning is logged in production if processing exceeds it).
- **Caching:** public GETs are CDN-cacheable (`s-maxage` 5 status / 10 contents, users, ads / 60 rss, thumbnail / 300 analytics, all with `stale-while-revalidate`). Expect up to ~10 s staleness after your own write. Everything authenticated or mutating is `no-cache, no-store, max-age=0, must-revalidate`.
- **Response headers on everything:** HSTS, `X-Frame-Options: SAMEORIGIN`, `X-Content-Type-Options: nosniff`, `Referrer-Policy: origin-when-cross-origin`, and a joke `X-Powered-By: PHP/8.3.0`.

---

## 8. Changes vs previous version

Corrections:
1. Route count is **34** method+path combos in 26 files (the summary table is new). The previous "32" undercounted.
2. **Auth is cookie-only.** No cookie → 403 (anonymous); a bad session → 401 + cleared cookie; a malformed cookie → 400. Documented the new **CSRF guard** and the **415 JSON Content-Type** requirement (on all cookie-authenticated writes and on `POST /sessions`).
3. Cookie attributes now include **`SameSite=Lax`**; the logout cookie is `session_id=invalid; Max-Age=-1`; renewal re-sends the same token.
4. `PATCH /activation` and `PATCH /email-confirmation` do **not** require a login. Activation is anonymous-only, and an already-used token returns 200 (idempotent).
5. `POST /contents`: the body field is **`type`**, not `content_type`; `type` is honored for roots only.
6. The low-value body threshold is **5** words of ≥ 5 letters (not 6), and it also skips the content's initial +1.
7. The vote limit allows **3** votes per user/IP per content per 72 h (it was "≤ 2"). The own-content 422 carries **no `key`**. Retries are 5 (6 attempts).
8. `GET /sponsored-beta` emits **`type: "markdown"`**, not `ad_type`; `per_page` defaults to 30.
9. `GET /contents/[username]` defaults to **roots + comments** and **includes ads**. `relevant` there is page-local.
10. The global `relevant` feed is limited to roots with `tabcoins > 0` (finite pool).
11. Recovery token responses **never** include `id`. An unknown username → 404. An empty body → 400.
12. Analytics count **all statuses by `created_at`**, not only published content.
13. Daily-reward concurrency now uses a conditional `UPDATE` row lock (it was REPEATABLE READ). `rewarded_at` is updated even when the reward is 0.
14. A nuked target in `DELETE /users/[username]` → 404 (the 422 branch is unreachable). The nuke response lacks a balance.
15. The error envelope keys are snake_case (`status_code`, `error_id`, `request_id`, `error_location_code`), plus optional `type`/`context`.
16. Firewall thresholds and side-effect windows (5 s / 10 min / 30 min) are documented, with production values marked unconfirmed.

Additions:
- Full Joi rules for every field.
- Per-route field presence (no `children_deep_count` on POST/PATCH; `tabcash` only on ad creation).
- Placeholder nodes in comment trees.
- Stripping of unpublished parent/root and of moderator PATCH responses.
- PATCH self email-collision silent drop; no balance on no-op PATCH.
- NDJSON error line; reserved usernames; prestige window and level tables; ranking-group details.
- Status/votes graph shape; RSS CSP header and rewrite.
- CORS and security headers; client-IP derivation; Node 24.

Removed artifacts: the stray preamble line and the `/tmp/tabnews-analysis` references.
