I have everything needed. Here is the exhaustive report.

# TabNews Backend API — Complete Map

Repository: https://github.com/filipedeschamps/tabnews.com.br (cloned to `/tmp/tabnews-analysis`)
Framework: Next.js (Pages Router), route handlers live in `pages/api/v1/**/index.js` using `next-connect`. There is NO `middleware.js`; cross-cutting behavior is wired per-route via `.use(controller.injectRequestMetadata)`, `.use(authentication.injectAnonymousOrUser)`, `.use(controller.logRequest)`, and `cacheControl` middleware. Production base URL: `https://www.tabnews.com.br` (deployed on Vercel — `infra/webserver.js` derives host from `NEXT_PUBLIC_VERCEL_ENV`/`NEXT_PUBLIC_WEBSERVER_HOST`). All API paths are prefixed with `/api/v1`.

Response envelope: success bodies are the raw filtered object/array. Errors return `{ name, message, action, type, statusCode, errorLocationCode?, key?, requestId, errorId? }` (snake_cased via `snakeize`). Pagination uses `Link` + `X-Pagination-Total-Rows` headers (see §3).

---

## 1. Routes grouped by domain

Legend for auth: `anon` = anonymous OK; `auth` = requires valid `session_id` cookie; `feature:<X>` = requires user.features contains `<X>`; `owner` = own resource only (enforced in handler).

### sessions / auth

#### POST `/api/v1/sessions` — `anon` (creates session)
- File: `pages/api/v1/sessions/index.js`
- Body: `{ email: string (email, 7–254), password: string (8–72) }` — both required.
- Behavior: Looks up user by email, compares bcrypt password. On mismatch sleeps `ENUMERATION_DELAY_MS` (+0–10ms jitter) then throws unified `UnauthorizedError "Dados não conferem."`. If user lacks `create:session` but has `read:activation_token`, sends a new activation email and returns `403 "O seu usuário ainda não está ativado."`. On success creates a session (30-day expiry), sets `Set-Cookie: session_id=<token>; HttpOnly; Path=/; Max-Age=2592000` (Secure in prod).
- Response `201`: `{ id: uuid, token: string(96 hex), expires_at: date, created_at: date, updated_at: date }` (filtered by `create:session`).
- Cache-Control: `no-cache, no-store, max-age=0, must-revalidate`.

#### DELETE `/api/v1/sessions` — `auth` + feature `read:session`
- Expires current session (sets `expires_at = created_at - 1 day`), clears cookie.
- Response `200`: `{ id, expires_at, created_at, updated_at }`.

#### GET `/api/v1/user` — `auth` + feature `read:session`
- File: `pages/api/v1/user/index.js` (note: singular `/user`, returns the *current* user).
- No params. Renewed automatically if `expires_at` < now + 3 weeks (cookie refreshed).
- Adds daily reward TabCoins via `reward(request)` (see §4).
- Response `200` (`read:user:self`): `{ id, username, email, description, notifications, features[], tabcoins, tabcash, created_at, updated_at }`.
- Cache-Control: `no-cache`.

### users

#### GET `/api/v1/users` — `auth` + feature `read:user:list` (moderation)
- File: `pages/api/v1/users/index.js`
- Query: `page: int≥1 (def 1)`, `per_page: int 1–100 (def 30)`.
- Orders by `updated_at DESC`. Each user's `description` is markdown-stripped to ≤255 chars.
- Response `200`: array of `{ id, username, description, features, tabcoins, tabcash, created_at, updated_at }` + `Link`/`X-Pagination-Total-Rows` headers.

#### POST `/api/v1/users` — `anon` (anonymous has `create:user`), then `firewall.canRequest('create:user')`
- Body: `{ username: string alphanum 3–30, email: string email 7–254, password: string 8–72 }` — all required.
- Behavior: Validates uniqueness (case-insensitive), deletes expired unactivated users colliding with the same username/email, bcrypt-hashes password, inserts with `features = ['read:activation_token']`. Creates `create:user` event. Sends activation email (token valid 15 min). If email collides with a confirmed account, returns a fake user object (id random uuid, no email) with `201` to avoid enumeration.
- Response `201` (`read:user`): `{ id, username, description, features, tabcoins, tabcash, created_at, updated_at }` (no email).
- Firewall: stored proc `firewall_create_user(ip)`; if it fails, recently created users from that IP are deactivated (`firewall:block_users` event, email notification) and `429` is returned.
- Cache-Control: `no-cache`.

#### GET `/api/v1/users/[username]` — `anon`
- File: `pages/api/v1/users/[username]/index.js`
- Query: `username` (path, required).
- Looks up by `LOWER(username)`, excluding `nuked` users; with balance.
- Response `200` (`read:user`): `{ id, username, description, features, tabcoins, tabcash, created_at, updated_at }`.
- Cache-Control: `public, s-maxage=10, stale-while-revalidate`.

#### PATCH `/api/v1/users/[username]` — `auth` + `update:user` (self) or `update:user:others`
- Query: `username` (required). Body (all optional): `{ username, email, password, description (≤5000), notifications: boolean }`.
- Behavior: If updating another user without `update:user:others` → `403`. `password` is forcibly deleted from input (temporary guard). Changing `email` triggers an email-confirmation token (15 min) and does NOT update email immediately; the email field is dropped from this update. Creates `update:user` event with `metadata.updatedFields` (∈ `description|notifications|username`).
- Response `200`: self → `read:user:self` shape (includes email, notifications); other → `read:user` shape.
- Cache-Control: `no-cache`.

#### DELETE `/api/v1/users/[username]` — `auth` + feature `ban:user`
- Query: `username` (required). Body: `{ ban_type: 'nuke' }` (only `nuke` allowed) — required.
- Behavior: Refuses if user already `nuked` (422). Creates `ban:user` event, calls `ban.nuke(userId)` which: removes all features, expires all sessions, sets all their content `status='deleted'`, undoes their rating operations from the last 2 weeks, then adds `nuked` feature.
- Response `200` (`read:user`): the nuked user.
- Cache-Control: `no-cache`.

### email confirmation / activation / recovery

#### PATCH `/api/v1/activation` — `auth` + feature `read:activation_token`
- File: `pages/api/v1/activation/index.js`
- Body: `{ token_id: uuid }` required.
- Behavior: Validates token (`used=false`, `expires_at >= now()`), in a transaction removes `read:activation_token` and adds `create:session, read:session, create:content, create:content:text_root, create:content:text_child, update:content, update:user`, marks token used.
- Response `200` (`read:activation_token`): `{ id, used, expires_at, created_at, updated_at }`.

#### PATCH `/api/v1/email-confirmation` — `auth` (handler does not gate on a feature beyond login)
- File: `pages/api/v1/email-confirmation/index.js`
- Body: `{ token_id: uuid }` required.
- Behavior: Marks email-confirmation token used (must be unused & unexpired), updates the user's `email` to the token's stored `email` (skipping the recursive confirmation).
- Response `200` (`read:email_confirmation_token`): `{ id, used, expires_at, created_at, updated_at }`.

#### POST `/api/v1/recovery` — `anon`
- File: `pages/api/v1/recovery/index.js`
- Body: `{ username?: string, email?: string }` (at least one used; both optional in schema).
- Behavior: If `username` supplied, caller needs feature `create:recovery_token:username` (admin) else `403`. Finds user by username or email. If ≥2 valid tokens already exist, returns a fake token (no id) to avoid enumeration. Otherwise creates a `reset_password_tokens` row (15-min expiry) and emails a recovery link. If user not found by email, returns fake token.
- Response `201` (`read:recovery_token`): `{ used: false, expires_at, created_at, updated_at }` (fake token has no `id`).

#### PATCH `/api/v1/recovery` — `anon`
- Body: `{ token_id: uuid, password: string 8–72 }` — both required.
- Behavior: Validates token (unused, unexpired), marks used, expires ALL of the user's sessions, updates password (bcrypt). Creates `update:user` event (`updatedFields: ['password']`).
- Response `200` (`read:recovery_token`): `{ used, expires_at, created_at, updated_at }`.

### contents (list / get / create / update)

#### GET `/api/v1/contents` — `anon`
- File: `pages/api/v1/contents/index.js`
- Query: `page (int≥1, def 1)`, `per_page (1–100, def 30)`, `strategy: 'new'|'old'|'relevant' (def 'relevant')`, `with_root: boolean`, `with_children: boolean`.
- Default returns root published `type='content'` only (`parent_id=null`, body excluded). `with_children=true` includes children (body truncated to 255 markdown-stripped; root body deleted). `with_children` makes `parent_id` filter undefined. `with_root=false` sets `$not_null: ['parent_id']`.
- Response `200`: array of content objects (see Content shape below) + pagination headers. For `relevant` strategy with no owner filter and `parent_id=null`, uses the SQL `rankedContent` query (see §5). Cache-Control: `s-maxage=10, swr`.

#### POST `/api/v1/contents` — `auth` + `create:content` + firewall (`create:content:text_root` or `create:content:text_child`)
- Body: `{ parent_id?: uuid, slug?: string (1–160 utf8, pattern `^[a-z0-9](-?[a-z0-9])*$`), title?: string (1–255), body: string (1–20000) required, status?: 'draft'|'published' (def 'draft'), content_type?: 'content'|'ad' (def 'content') [mapped to `type`], source_url?: string URL ≤2000 }`.
- Behavior: Root content requires `create:content:text_root` and `title` is mandatory. Child content requires `create:content:text_child` and `parent_id`. Cannot create with `status='deleted'|'firewall'`. Allocates new uuid, inserts with `path = parent.path + [parent.id]` (or `[]`). On `published`, sets `published_at=now()`, runs TabCoin credit/debit logic (§4) and TabCash budget for `type='ad'` (costs 100 TabCash, throws 422 if insufficient). If parent owner is the same user, no user earnings. If body has <6 runs of 5+ letters, no earnings. Sends reply email to parent owner if child & published. If `Accept: application/x-ndjson` and child, streams the created content as NDJSON.
- Firewall: stored procs `firewall_create_content_text_root(ip)` / `firewall_create_content_text_child(ip)`; on fail, recent contents from that IP are flipped to `deleted` (`firewall:block_contents:text_*` event), tabcoin operations undone, owner notified, returns 429.
- Response `201` (`read:content`): full content object. Cache-Control: `no-cache`.

#### GET `/api/v1/contents/[username]` — `anon`
- File: `pages/api/v1/contents/[username]/index.js`
- Query: `username` (path required), `page`, `per_page`, `strategy`, `with_root`, `with_children`.
- Lists published content owned by `username`. `with_children=false` filters `parent_id=null`. `with_root=false` ⇒ `$not_null: ['parent_id']`. Child bodies are markdown-truncated to 255; root bodies deleted.
- Response `200`: array of content objects + pagination headers. Cache: `s-maxage=10, swr`.

#### GET `/api/v1/contents/[username]/[slug]` — `anon`
- File: `pages/api/v1/contents/[username]/[slug]/index.js`
- Query: `username`, `slug` (both required). Looks up published.
- Response `200` (`read:content`): full content object (id, owner_id, parent_id, slug, title, body, status, type, source_url, created_at, updated_at, published_at, deleted_at, owner_username, tabcoins, tabcoins_credit, tabcoins_debit, children_deep_count). `404` if not published. Cache: `s-maxage=10, swr`.

#### PATCH `/api/v1/contents/[username]/[slug]` — `auth` + `update:content` (owner or `update:content:others`)
- Body (all optional): `{ slug, title, body, status, source_url }`. `status` cannot be set to `firewall`. Cannot change `published`→`draft`. Cannot edit a `deleted` content. Changing to `published` from `draft` sets `published_at`; changing to `deleted` sets `deleted_at`. Re-runs TabCoin credit/debit logic (§4).
- Response `200` (`read:content`): updated content. Cache: `no-cache`.

### content children / parent / root

#### GET `/api/v1/contents/[username]/[slug]/children` — `anon`
- Returns the published children tree of a published content (`content.findTree`, recursively nested). Each node has `children[]` sorted by relevance and `children_deep_count`. Cache: `s-maxage=10, swr`.

#### GET `/api/v1/contents/[username]/[slug]/parent` — `anon`
- Returns the immediate parent of a content. `404` if the content is itself a root (`"O conteúdo requisitado é um conteúdo raiz."`).

#### GET `/api/v1/contents/[username]/[slug]/root` — `anon`
- Returns the root ancestor (`path[0]`) of a content. `404` if already root.

#### GET `/api/v1/contents/[username]/[slug]/thumbnail` — `anon`
- Returns a `200` `image/png` (1200×630) generated via satori+resvg from the content title/owner. Cache: `s-maxage=60, swr`.

### tabcoins transactions

#### POST `/api/v1/contents/[username]/[slug]/tabcoins` — `auth` + `update:content`
- File: `pages/api/v1/contents/[username]/[slug]/tabcoins/index.js`
- Body: `{ transaction_type: 'credit'|'debit' }` required.
- Behavior: Content must be published. Cannot vote on own content (422, key `tabcoins`). Rate-limit guard: in the last 72h, ≤2 votes per IP and ≤2 votes per user on the same content, else `400 "Você está tentando qualificar muitas vezes o mesmo conteúdo."`. Runs in a SERIALIZABLE transaction with up to 5 retry attempts (on serialization failure throws 422 `"Muitos votos ao mesmo tempo."`). Creates `update:content:tabcoins` event. Calls `balance.rateContent`: debits 2 TabCoins from voter, credits 1 TabCash to voter, credits/debits 1 TabCoin to content and 1 TabCoin to content owner (credit→+1, debit→−1). Throws 422 `"Não foi possível adicionar TabCoins..."` if voter balance would go negative.
- Response `201` (`read:content:tabcoins`): `{ tabcoins: int (content balance), tabcoins_credit: int (≥0), tabcoins_debit: int (≤0) }`. Cache: `no-cache`.

### tabcash / ads / sponsored-beta

#### GET `/api/v1/sponsored-beta` — `anon`
- File: `pages/api/v1/sponsored-beta/index.js`
- Query: `per_page?: int 1–100, owner_id?: uuid, ignore_id?: uuid, flexible?: boolean (def false)`.
- Returns random published ads (`type='ad'`) via `advertisement.getRandom`. Each row: `{ id, slug, title, source_url, owner_username, ad_type: 'markdown' }`. If `owner_id` filter yields nothing and `flexible=true`, retries without owner filter. Filtered through `read:ad:list`.
- Cache: `s-maxage=10, swr`.

### health / status

#### GET `/api/v1/status` — `anon`
- File: `pages/api/v1/status/index.js`
- Response `200` (or `503` if DB unhealthy): `{ updated_at: ISO date, dependencies: { database: { status: 'healthy'|'unhealthy', max_connections: int, opened_connections: int, latency: { first_query, second_query, third_query (ms) }, version: string }, webserver: { status:'healthy', provider: 'vercel'|'local', environment, aws_region, vercel_region, timezone, last_commit_author, last_commit_message, last_commit_message_sha, version } } }`. Cache: `s-maxage=5, swr`.

#### GET `/api/v1/status/votes` — `auth` + feature `read:votes:others`
- Returns `{ updated_at, votesGraph }` from `analytics.getVotesGraph({ limit: 1000, showUsernames: true })` (last 1000 `update:content:tabcoins` events with from/to/transaction_type/ip/created_at). Cache: `no-cache`.

### migrations (admin)

#### GET `/api/v1/migrations` — `auth` + `read:migration`
- Returns pending migrations list. Cache: `no-cache`.

#### POST `/api/v1/migrations` — `auth` + `create:migration`
- Runs pending migrations. `201` if any ran, `200` if none. Cache: `no-cache`.

### requests / rate-limit / firewall

#### GET `/api/v1/events/firewall/[id]` — `auth` + `read:firewall`
- File: `pages/api/v1/events/firewall/[id]/index.js`
- Query: `id` (event uuid, required). Returns `{ affected: { contents?: Content[], users: User[] (min 1) }, events: Event[] }` with `originator_ip` stripped from each event. `404` if the id is not a firewall event. Cache: `no-cache`.

#### POST `/api/v1/moderations/review_firewall/[id]` — `auth` + `review:firewall`
- File: `pages/api/v1/moderations/review_firewall/[id]/index.js`
- Query: `id` (required). Body: `{ action: 'confirm'|'undo' }` (schema is `firewall_review_action`, validates field `action`).
- Behavior: `confirm` → applies the firewall block permanently (users get `nuked` feature, or contents flipped to `deleted` via `confirmFirewallStatus`). `undo` → reverses it (un-nukes users restoring `create:session`/`read:session` or `read:activation_token` depending on whether they had other features; contents restored via `undoFirewallStatus`; all related balance operations undone). `404` if not found, `400` if already reviewed.
- Response `200` (`read:firewall`): `{ affected, events }`. Cache: `no-cache`.

### rankings / feed strategies

The strategies used by `GET /api/v1/contents` and `GET /api/v1/contents/[username]`:
- `new` — `ORDER BY published_at DESC`.
- `old` — `ORDER BY published_at ASC`.
- `relevant` (default) — for global root contents uses the SQL `rankedContent` query (`queries/rankingQueries.js`); otherwise `rankContentListByRelevance` JS scoring (Hacker-News-like, see §4).

### analytics

#### GET `/api/v1/analytics/child-content-published` — `anon`
- Daily counts of child contents published over the last ~2 months. Returns array of `{ date: 'dd/mm', respostas: int }`. Cache: `s-maxage=300, swr`.

#### GET `/api/v1/analytics/root-content-published` — `anon`
- Same shape, `{ date, conteudos: int }` for root contents. Cache: `s-maxage=300, swr`.

#### GET `/api/v1/analytics/users-created` — `anon`
- Same shape, `{ date, cadastros: int }` for new users. Cache: `s-maxage=300, swr`.

### misc

#### GET `/api/v1/contents/rss` — `anon`
- File: `pages/api/v1/contents/rss/index.js`
- Returns `200` `text/xml; charset=utf-8` RSS 2.0 of the 30 newest root published `type='content'`. Cache: `s-maxage=60, swr`.

#### GET `/api/v1/swr` — `anon`
- Returns `{ timestamp: <Date.now()> }` — health/ping for SWR. Cache: `no-cache`.

---

## 2. Data models / TS interfaces

PostgreSQL tables (from `infra/migrations/*`). Application models layer on top.

### User (`users` table; model `models/user.js`)
```ts
interface User {
  id: UUID;            // pk, gen_random_uuid()
  username: string;    // varchar(30), unique (case-insensitive lookup), alphanum 3–30
  email: string;       // varchar(254), unique, lowercase stored/compared
  password: string;    // varchar(60) bcrypt hash (input 8–72)
  features: string[];  // varchar[] default '{}'
  description: string; // text, ≤5000, default ''
  notifications: boolean; // default true
  rewarded_at: Date;   // timestamptz, default now()
  created_at: Date;
  updated_at: Date;
  // Computed (CROSS JOIN LATERAL):
  tabcoins: number;    // get_user_current_tabcoins(id)
  tabcash: number;     // get_user_current_tabcash(id)
}
```

### Session (`sessions`)
```ts
interface Session {
  id: UUID; user_id: UUID; token: string(96 hex);
  expires_at: Date; created_at: Date; updated_at: Date;
}
```
30-day expiry (`SESSION_EXPIRATION_IN_SECONDS = 2592000`).

### Content (`contents`)
```ts
interface Content {
  id: UUID; parent_id: UUID | null; owner_id: UUID;
  slug: string;        // ≤256, pattern ^[a-z0-9](-?[a-z0-9])*$, unique per (owner_id, slug) where deleted_at IS NULL
  title: string | null;   // ≤256, required for root
  body: string;        // text ≤20000, required
  status: 'draft'|'published'|'deleted'|'firewall';
  type: 'content'|'pitch'|'ad';   // DB enum content_types_enum; validator only allows 'content'|'ad', default 'content'
  source_url: string | null;  // ≤2000, http(s) URL
  published_at: Date | null;
  deleted_at: Date | null;
  path: UUID[];        // ancestor ids, default '{}', GIN-indexed
  created_at: Date; updated_at: Date;
  // Joined / computed:
  owner_username: string;
  tabcoins: number; tabcoins_credit: number; tabcoins_debit: number;  // get_content_balance_credit_debit(id)
  children_deep_count: number;  // count of published descendants
  children?: Content[];          // only in tree responses
  tabcash?: number;              // ad budget
}
```

### Event (`events`)
```ts
interface Event {
  id: UUID; type: EventType; originator_user_id: UUID | null;
  originator_ip: string (inet) | null; metadata: object (jsonb); created_at: Date;
}
```

### Balance operation tables
- `user_tabcoin_operations`: `{ id, sequence (serial), recipient_id, amount (int), originator_type, originator_id, created_at }`.
- `user_tabcash_operations`: same shape.
- `content_tabcoin_operations`: adds `balance_type: 'credit'|'debit'|'initial'`.
- `ad_tabcash_operations`: `{ balance_type: 'budget' }`.

SQL functions: `get_user_current_tabcoins(uuid)`, `get_user_current_tabcash(uuid)`, `get_content_current_tabcoins(uuid)`, `get_content_balance_credit_debit(uuid)` → `(total_balance, total_credit, total_debit)`, `get_ad_current_tabcash(uuid)`.

### Tokens
- `activate_account_tokens`: `{ id, user_id, used: boolean, expires_at, created_at, updated_at, email (varchar 254, added later) }` — 15-min expiry.
- `reset_password_tokens`: `{ id, user_id, used, expires_at, created_at, updated_at }` — 15-min expiry.
- `email_confirmation_tokens`: `{ id, user_id, email, used, expires_at, created_at, updated_at }` — 15-min expiry.

### Advertisement (read shape from `models/advertisement.js`)
```ts
interface Ad { id: UUID; slug: string; title: string; source_url: string;
  owner_username: string; ad_type: 'markdown'; }
```

---

## 3. Enums & string-literal unions

- **Content status** (`status`): `'draft' | 'published' | 'deleted' | 'firewall'`. Cannot create/update *to* `deleted` or `firewall` directly via API (enforced in `validateCreateSchema`/`validateUpdateSchema`).
- **Content type** (`type`): DB enum `content_types_enum = ['content', 'pitch', 'ad']`; API validator only accepts `'content' | 'ad'`, default `'content'`.
- **Transaction type** (`transaction_type`): `'credit' | 'debit'` (used by POST tabcoins).
- **Balance type** (internal): `'user:tabcoin' | 'user:tabcash' | 'ad:budget' | 'content:tabcoin:credit' | 'content:tabcoin:debit' | 'content:tabcoin:initial'`. `content_tabcoin_operations.balance_type` ∈ `'credit' | 'debit' | 'initial'`; ad budget = `'budget'`.
- **Ban type** (`ban_type`): `'nuke'` (only allowed value).
- **Firewall review action** (`action`): `'confirm' | 'undo'`.
- **Strategy** (`strategy`): `'new' | 'old' | 'relevant'` (default `'relevant'`).
- **Order** (internal): `'created_at DESC' | 'created_at ASC' | 'published_at DESC' | 'published_at ASC'`.
- **Ad type**: `'markdown'` (only value).
- **Event types** (validated in `schemas.event`): `create:user`, `update:user`, `ban:user`, `create:content:text_root`, `create:content:text_child`, `update:content:text_root`, `update:content:text_child`, `update:content:tabcoins`, `firewall:block_users`, `firewall:block_contents:text_root`, `firewall:block_contents:text_child`, `moderation:block_users`, `moderation:block_contents:text_root`, `moderation:block_contents:text_child`, `moderation:unblock_users`, `moderation:unblock_contents:text_root`, `moderation:unblock_contents:text_child`, `reward:user:tabcoins`, `system:update:tabcoins`.
- **User features** (full set, `models/user-features.js`):
  - User: `create:user`, `read:user`, `read:user:self`, `update:user`.
  - Migration: `read:migration`, `create:migration`.
  - Activation token: `read:activation_token`.
  - Recovery token: `read:recovery_token`, `create:recovery_token:username`.
  - Email confirmation: `read:email_confirmation_token`.
  - Session: `create:session`, `read:session`.
  - Content: `read:content`, `update:content`, `create:content`, `create:content:text_root`, `create:content:text_child`, `read:content:list`, `read:content:tabcoins`.
  - Moderation: `read:user:list`, `read:votes:others`, `update:content:others`, `update:user:others`, `ban:user`, `read:firewall`, `review:firewall`.
  - Banned: `nuked`.
  - Advertisement: `read:ad:list`.

Anonymous user (from `user.createAnonymous()`) has features `['read:activation_token', 'create:session', 'create:user']`. Newly registered users get `['read:activation_token']` until activated; activation adds `create:session, read:session, create:content, create:content:text_root, create:content:text_child, update:content, update:user`.

---

## 4. Pagination strategy

Offset-based (not cursor). Query params: `page` (int ≥1, default 1), `per_page` (int 1–100, default 30); `strategy`, `with_root`, `with_children` for content lists.

Implementation (`models/pagination.js`, `models/controller.js#injectPaginationHeaders`): total rows computed via `COUNT(*) OVER()` window in the same query (or a follow-up count query). Response has NO pagination body field — instead the controller sets:
- `Link` header with `rel="first"`, `rel="prev"`, `rel="next"`, `rel="last"` URLs (only pages that exist), preserving `strategy, with_root, with_children, page, per_page` query params. Base URL is `${webserver.host}${endpoint}` (e.g. `/api/v1/contents`).
- `X-Pagination-Total-Rows` header = total row count.

The pagination object internally is `{ currentPage, totalRows, perPage, firstPage:1, nextPage, previousPage, lastPage }` (`nextPage`/`previousPage` are `null` at boundaries).

---

## 5. TabCoin & TabCash economics (from code)

**Voting on content** (`models/balance.js#rateContent`, `pages/api/v1/contents/[username]/[slug]/tabcoins`):
- Voter pays **2 TabCoins** (debit from `user_tabcoin_operations`).
- Voter receives **1 TabCash** (credit to `user_tabcash_operations`).
- Content receives **+1** (credit) or **−1** (debit) TabCoin (`content_tabcoin_operations`, `balance_type='credit'`/`'debit'`).
- Content *owner* receives **+1** or **−1** TabCoin (`user_tabcoin_operations`).
- Throws `422` if voter's resulting TabCoin balance would be negative.
- Rate limit: ≤2 votes per IP and ≤2 votes per user per content in 72h (`canUpdateContentTabCoins`); serializable transaction with 5 retries.
- Cannot vote on own content.

**Publishing content** (`models/content.js#creditOrDebitTabCoins`):
- On first publish (`draft→published` or created as `published`):
  - Content gets an initial `content:tabcoin:initial` credit of **+1** TabCoin (`balance_type='initial'`, amount 1, originator = user).
  - User earns TabCoins based on **prestige** (`prestige.getByUserId`): a prestige level 0–7 (or −1) computed from the average tabcoins of their last ~20 published contents (with a 2-day offset window), with separate thresholds for root vs child content. Earnings are skipped if: user prestige is negative (throws `403 "Não é possível publicar porque há outras publicações mal avaliadas..."`), content `type !== 'content'`, body has fewer than 6 runs of 5+ letters, or the parent content is owned by the same user.
- On unpublish (`published → deleted/draft/firewall`): debits the user's prior earnings. If `oldContent.tabcoins > 0`, debits `totalTabcoins` from prestige; else debits `initialTabcoins`. No-op for contents that were never published.

**TabCash / Ads** (`models/content.js#updateTabCashBalance`):
- Creating an `ad` (`type='ad'`) costs **100 TabCash** (debit from owner's `user_tabcash_operations`), credited to the ad's `ad:budget` (`ad_tabcash_operations`). Throws `422 "Você precisa de pelo menos 100 TabCash..."` if balance would go negative. `content` type costs nothing.

**Daily reward** (`models/reward.js`, triggered on `GET /api/v1/user`):
- Once per UTC day (`rewarded_at < utcZeroHourToday`).
- `tabcoinsFactor = floor((tabcoins / 20) ** 2)` — quadratic in current balance, base 20.
- `prestigeFactor` = user's prestige level (root content used since `isRoot` defaults false in the GET /user call path → child prestige table; note `reward` calls `prestige.getByUserId(userId)` without `isRoot`, so `isRoot=false`).
- `contentAgeFactor` = ceil(age of newest published content / 1 week).
- Reward = `ceil((prestige - tabcoinsFactor) / contentAgeFactor)` if `prestige > tabcoinsFactor` and `contentAgeFactor > 0`, else 0. Creates `reward:user:tabcoins` event and credits the user; updates `rewarded_at`. Repeatable-read transaction; on concurrent update returns 0.

**Nuke** (`models/ban.js`): removes all features, expires all sessions, deletes all content, undoes all the user's `update:content:tabcoins` operations from the last 2 weeks (and all balance operations originated by the user), then adds `nuked`.

**Relevance ranking** (JS, `models/content.js#rankContentListByRelevance` — HN/Reddit-inspired):
- `ageBase = 6h`, `boostPeriod = 10min`, `offset = 0.5`.
- `initialBoost = 3` if age < 10min else 1.
- `gravity = exp(-age / 6h)`.
- `score = (tabcoins - 0.5) * initialBoost`; if tabcoins > 0: `score * (1 + gravity)`, else `score * (1 - gravity)`. Unpublished → `-10`. Sort desc by score.

**Global relevant feed** (`queries/rankingQueries.js#rankedContent`) — used only for root, no owner filter, `parent_id=null`: builds `latest_interacted_root_contents` (published roots from last 7 days with tabcoins > 0, UNION roots that got a child reply in the last day from a different owner), scores them as `3 * tabcoins + count(distinct child owners)`, then buckets them into 6 rank groups (group 1: last 36h & score > 16, limit 10; group 2: last 24h & score > 8, limit 20; group 3: newest per owner in last 12h, limit 4; group 4: last 36h & score > 11, limit 10; group 5: last 3d & score > 8, limit 10; group 6: rest ordered by score desc). Final order: `rank_group, score DESC, published_at DESC`.

---

## 6. Running locally

Source: `README.md`, `.env`, `infra/docker-compose.development.yml`, `package.json`, `infra/scripts/seed-database.js`.

**Global deps:** Node.js LTS v22+ (engines says `24.x`), Docker Engine v17.12+ with Docker Compose v1.29.2+.

**Steps:**
```bash
npm install
npm run dev
```
`npm run dev` = `npm run services:seed && npm run next && npm run services:stop`. `services:seed` kills port 3000, brings up Docker Compose (`services:up`), runs migrations (`migration:run` → `node-pg-migrate up -m infra/migrations`), runs the seed (`migration:seed` → `infra/scripts/seed-database.js`), and configures Umami.

**Docker compose services** (`infra/docker-compose.development.yml`, env from `.env`):
- `postgres_dev` — `postgres:14.17-alpine`, exposed on **`${POSTGRES_PORT}` = 54320**, user `local_user` / pass `local_password` / db `tabnews`. Init scripts mounted from `infra/scripts`.
- `mailcatcher` — SMTP on **1025**, HTTP UI on **1080** (`EMAIL_SMTP_HOST=localhost EMAIL_SMTP_PORT=1025 EMAIL_HTTP_PORT=1080`).
- `umami` — on **3001** (`NEXT_PUBLIC_UMAMI_ENDPOINT=http://localhost:3001`).

**Web server:** Next.js dev on `http://localhost:3000` (host `localhost`, port `3000`). API at `http://localhost:3000/api/v1/status`.

**Required env vars** (`.env`): `POSTGRES_USER`, `POSTGRES_PASSWORD`, `POSTGRES_DB`, `POSTGRES_HOST=localhost`, `POSTGRES_PORT=54320`, `DATABASE_URL` (composed), `NEXT_PUBLIC_WEBSERVER_HOST`, `NEXT_PUBLIC_WEBSERVER_PORT`, `NEXT_PUBLIC_SEARCH_ID`, `NEXT_PUBLIC_SEARCH_URL`, `NEXT_PUBLIC_CLOUDFLARE_TURNSTILE_SITE_KEY`, `EMAIL_SMTP_HOST`, `EMAIL_SMTP_PORT`, `EMAIL_HTTP_HOST`, `EMAIL_HTTP_PORT`, `EMAIL_USER`, `EMAIL_PASSWORD`, `ENUMERATION_DELAY_MS` (empty → 0), `UMAMI_DB`, `UMAMI_PORT`, `NEXT_PUBLIC_UMAMI_ENDPOINT`, `NEXT_PUBLIC_UMAMI_WEBSITE_ID`, `AXIOM_DATASET`, `AXIOM_TOKEN`.

**DB/seed:** Migrations via `node-pg-migrate`. Seed inserts two activated users:
- **admin@admin.com / password** — features: `create:session, read:session, create:content, create:content:text_root, create:content:text_child, update:content, update:user, update:user:others, ban:user, read:migration, create:migration, update:content:others, create:recovery_token:username, read:votes:others, read:user:list, read:firewall, review:firewall`.
- **user@user.com / password** — features: `create:session, read:session, create:content, create:content:text_root, create:content:text_child, update:content, update:user`.

Seed also installs firewall stored procedures from `infra/stored-procedures/`. To register a new user manually: hit `http://localhost:3000/cadastro`, any valid-format email works, activation email appears at `http://localhost:1080`.

**Tests:** `npm test` (runs services + vitest), `npm run test:watch:services` for watch mode, `npm run test -- <path-filter>` to filter.

---

## 7. Production API base URL & rate-limit / request-count behavior

- **Production base URL:** `https://www.tabnews.com.br` (derived in `infra/webserver.js` from `NEXT_PUBLIC_VERCEL_ENV === 'production'` + `NEXT_PUBLIC_WEBSERVER_HOST`). API root: `https://www.tabnews.com.br/api/v1`. Deployed on Vercel (`provider: 'vercel'` reported by `/api/v1/status`).
- **Session cookies** are `Secure` in production (`process.env.NODE_ENV === 'production'`).
- **Enumeration delay:** `POST /api/v1/sessions` pads failed-login response time by `ENUMERATION_DELAY_MS` (+0–10ms jitter); if the env var is unset/low and processing already exceeded it, a warning is logged in production.
- **Firewall rate limiting** (DB stored procs, per client IP): `firewall_create_user`, `firewall_create_content_text_root`, `firewall_create_content_text_child`. When triggered, recent resources from that IP are mass-deactivated/deleted and `429 Too ManyRequestsError` is returned. (These procs are created from `infra/stored-procedures/` by the seed script and by migrations; `models/firewall/rules.js` swallows `UNDEFINED_FUNCTION` errors if a proc isn't deployed yet.)
- **Vote rate limiting:** ≤2 votes per IP and ≤2 votes per user per content within 72h (`canUpdateContentTabCoins` in the tabcoins route).
- **Voting concurrency:** SERIALIZABLE transaction with up to 5 retries on serialization failure (`422 "Muitos votos ao mesmo tempo."`).
- **Reward concurrency:** REPEATABLE READ transaction; concurrent daily-reward attempts return 0 instead of erroring.
- **HTTP-level request counting / rate limiting:** None implemented at the Next.js layer beyond the firewall stored procedures above. There is no `middleware.js`, no Vercel-edge rate limiter in this repo, and no per-route request-count header. Vercel's own platform-level limits apply in production but are not configured here.
- **Caching:** read-heavy public endpoints use `Cache-Control: public, s-maxage=N, stale-while-revalidate` (N = 5 status, 10 contents/users/ads, 60 rss/thumbnail, 300 analytics). All mutating endpoints and auth endpoints use `no-cache, no-store, max-age=0, must-revalidate`.

Key file paths (all under `/tmp/tabnews-analysis`): route handlers in `pages/api/v1/**/index.js`; cross-cutting in `models/controller.js`, `models/authentication.js`, `models/authorization.js`, `models/cache-control.js`; domain models in `models/{user,content,session,balance,prestige,reward,activation,recovery,email-confirmation,ban,advertisement,health,analytics,rss,thumbnail,notification,event}.js` and `models/firewall/*`; ranking SQL in `queries/rankingQueries.js`; prestige SQL in `queries/prestigeQueries.js`; migrations in `infra/migrations/`; seed in `infra/scripts/seed-database.js`; docker in `infra/docker-compose.development.yml`; env in `.env`.