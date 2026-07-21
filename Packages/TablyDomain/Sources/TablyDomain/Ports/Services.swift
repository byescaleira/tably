import Foundation
@_exported import Nebula

// MARK: - Auth

/// `POST /sessions` and `DELETE /sessions`. The implementation persists the
/// `session_id` cookie (read from `Set-Cookie` or the response body `token`)
/// into `SessionTokenStore` on create, and clears it on delete.
public protocol AuthService: Sendable {
    func createSession(email: String, password: String) async throws(NebulaError) -> Session
    func deleteSession() async throws(NebulaError)
}

// MARK: - Users

/// `/users` and `/user` endpoints (registration, profile, self, edit, ban).
public protocol UserService: Sendable {
    /// `POST /users` — register; triggers an activation email.
    func createUser(email: String, password: String, username: String) async throws(NebulaError) -> User
    /// `GET /user` — the authenticated user (requires a session).
    func currentUser() async throws(NebulaError) -> User
    /// `GET /users/[username]` — public profile.
    func getUser(username: String) async throws(NebulaError) -> User
    /// `PATCH /users/[username]` — update self (or admin ban via `banType`).
    func updateUser(_ body: UpdateUserBody, username: String) async throws(NebulaError) -> User
    /// `PATCH /users/[username]` with `ban_type: nuke` (admin only).
    func banUser(username: String, banType: BanType) async throws(NebulaError) -> User
}

// MARK: - Content

/// `/contents` flat list and CRUD.
public protocol ContentService: Sendable {
    func listContents(query: ListContentsQuery) async throws(NebulaError) -> (items: [Content], pagination: Pagination?)
    func getContent(username: String, slug: String) async throws(NebulaError) -> Content
    func createContent(_ body: CreateContentBody) async throws(NebulaError) -> Content
    func updateContent(username: String, slug: String, body: UpdateContentBody) async throws(NebulaError) -> Content
    func deleteContent(username: String, slug: String, mode: ContentDeleteMode) async throws(NebulaError) -> Content
}

/// Content tree endpoints (`/contents/[username]/[slug]/{children,parent,root,thumbnail}`).
public protocol ContentTreeService: Sendable {
    func children(username: String, slug: String) async throws(NebulaError) -> [Content]
    func parent(username: String, slug: String) async throws(NebulaError) -> Content
    func root(username: String, slug: String) async throws(NebulaError) -> Content
    /// Thumbnail image bytes (PNG; the endpoint 302-redirects to the image).
    func thumbnail(username: String, slug: String) async throws(NebulaError) -> Data
}

// MARK: - TabCoin

/// `POST /contents/[username]/[slug]/tabcoins` — vote credit/debit.
public protocol TabCoinService: Sendable {
    func vote(username: String, slug: String, transaction: TransactionType) async throws(NebulaError) -> TabCoinVoteResult
}

// MARK: - Lifecycle (activation / email confirmation / recovery)

/// `PATCH /activation` — activate a newly registered user with the emailed `token_id`.
public protocol ActivationService: Sendable {
    func activate(tokenId: UUID) async throws(NebulaError) -> Token
}

/// `PATCH /email-confirmation` — confirm an email change with the emailed `token_id`.
/// (A new confirmation email is triggered automatically by `PATCH /users` on email change.)
public protocol EmailConfirmationService: Sendable {
    func confirmEmail(tokenId: UUID) async throws(NebulaError) -> Token
}

/// `/recovery` — request a password reset email (`POST`), or reset with the
/// emailed `token_id` and a new password (`PATCH`).
public protocol RecoveryService: Sendable {
    func requestRecovery(email: String) async throws(NebulaError)
    func resetPassword(tokenId: UUID, password: String) async throws(NebulaError) -> Token
}

// MARK: - Advertisement

/// `/sponsored-beta` — random sponsored ads (returns an array).
public protocol AdvertisementService: Sendable {
    func sponsored() async throws(NebulaError) -> [Advertisement]
}

// MARK: - Health & analytics

/// `/status` and `/analytics/*` (public series; no query params).
public protocol HealthService: Sendable {
    func status() async throws(NebulaError) -> HealthStatus
    func analytics(_ resource: AnalyticsResource) async throws(NebulaError) -> [AnalyticsPoint]
}