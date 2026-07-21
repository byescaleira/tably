import Foundation
import TablyDomain

// MARK: - Load content (root + children in parallel)

/// Loads the root post and its direct replies in parallel. Returns the two
/// result actions (``ContentAction/contentLoaded`` and
/// ``ContentAction/childrenLoaded``) for the view-model to dispatch, or a single
/// ``ContentAction/failed`` if either call fails — the use-case performs the
/// domain calls but never touches state directly.
public struct LoadContentUseCase: Sendable {
    private let contents: any ContentService
    private let tree: any ContentTreeService

    public init(contents: any ContentService, tree: any ContentTreeService) {
        self.contents = contents
        self.tree = tree
    }

    public func execute(username: String, slug: String) async -> [ContentAction] {
        async let rootResult = contents.getContent(username: username, slug: slug)
        async let childrenResult = tree.children(username: username, slug: slug)
        do {
            let rootContent = try await rootResult
            let children = try await childrenResult
            return [.contentLoaded(rootContent), .childrenLoaded(children)]
        } catch let error as NebulaError {
            return [.failed(error)]
        } catch {
            return [.failed(NebulaError(code: .init(domain: "LoadContentUseCase", code: 0), kind: .unknown, message: "unexpected"))]
        }
    }
}

// MARK: - Vote

/// Submits a TabCoin vote and returns the ``ContentAction/voteResult`` (or
/// ``ContentAction/failed``) for the view-model to dispatch.
public struct VoteUseCase: Sendable {
    private let tabcoins: any TabCoinService

    public init(tabcoins: any TabCoinService) {
        self.tabcoins = tabcoins
    }

    public func execute(username: String, slug: String, transaction: TransactionType) async -> ContentAction {
        do {
            let result = try await tabcoins.vote(username: username, slug: slug, transaction: transaction)
            return .voteResult(username: username, slug: slug, result)
        } catch {
            return .failed(error)
        }
    }
}

// MARK: - Compose (create a reply)

/// Creates a new content (a reply when `parentId` is set on the body) and
/// returns the ``ContentAction/composeDone`` (or ``ContentAction/failed``) for
/// the view-model to dispatch.
public struct CreateContentUseCase: Sendable {
    private let contents: any ContentService

    public init(contents: any ContentService) {
        self.contents = contents
    }

    public func execute(body: CreateContentBody) async -> ContentAction {
        do {
            let created = try await contents.createContent(body)
            return .composeDone(created)
        } catch {
            return .failed(error)
        }
    }
}

// MARK: - Delete

/// Deletes a content (soft or cascade) and returns ``ContentAction/failed`` on
/// error, or `nil` on success — deletion has no state payload to apply beyond
/// clearing the submitting phase, which the view-model does by reloading.
public struct DeleteContentUseCase: Sendable {
    private let contents: any ContentService

    public init(contents: any ContentService) {
        self.contents = contents
    }

    public func execute(username: String, slug: String, mode: ContentDeleteMode) async -> ContentAction? {
        do {
            _ = try await contents.deleteContent(username: username, slug: slug, mode: mode)
            return nil
        } catch {
            return .failed(error)
        }
    }
}