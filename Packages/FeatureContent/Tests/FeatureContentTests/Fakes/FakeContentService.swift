import Foundation
import TablyDomain

/// In-memory `ContentService` for content detail tests. `getContent`,
/// `createContent`, and `deleteContent` are exercised by the feature; the
/// remaining methods throw `notImplemented` so accidental use fails loudly
/// rather than silently returning a default.
final class FakeContentService: ContentService, @unchecked Sendable {
    /// Result returned by `getContent(username:slug:)`.
    var getResult: Content?
    /// When set, `getContent` throws this instead of returning `getResult`.
    var getError: NebulaError?
    private(set) var getCalls: [(username: String, slug: String)] = []

    /// Result returned by `createContent(_:)`.
    var createResult: Content?
    /// When set, `createContent` throws this instead of returning `createResult`.
    var createError: NebulaError?
    private(set) var createCalls: [CreateContentBody] = []

    /// When set, `deleteContent` throws this.
    var deleteError: NebulaError?
    private(set) var deleteCalls: [(username: String, slug: String, mode: ContentDeleteMode)] = []

    func listContents(query: ListContentsQuery) async throws(NebulaError) -> (items: [Content], pagination: Pagination?) {
        throw notImplemented
    }

    func getContent(username: String, slug: String) async throws(NebulaError) -> Content {
        getCalls.append((username, slug))
        if let getError { throw getError }
        guard let getResult else { throw notImplemented }
        return getResult
    }

    func createContent(_ body: CreateContentBody) async throws(NebulaError) -> Content {
        createCalls.append(body)
        if let createError { throw createError }
        guard let createResult else { throw notImplemented }
        return createResult
    }

    func updateContent(username: String, slug: String, body: UpdateContentBody) async throws(NebulaError) -> Content {
        throw notImplemented
    }

    func deleteContent(username: String, slug: String, mode: ContentDeleteMode) async throws(NebulaError) -> Content {
        deleteCalls.append((username, slug, mode))
        if let deleteError { throw deleteError }
        return Content(
            id: UUID(uuidString: "00000000-0000-0000-0000-000000000000")!,
            ownerId: UUID(uuidString: "22222222-2222-2222-2222-222222222222")!,
            slug: slug,
            title: nil,
            body: "",
            status: .deleted,
            type: .content,
            ownerUsername: username,
            tabcoins: 0,
            tabcoinsCredit: 0,
            tabcoinsDebit: 0,
            childrenDeepCount: 0,
            createdAt: Date(timeIntervalSince1970: 0),
            updatedAt: Date(timeIntervalSince1970: 0)
        )
    }

    private var notImplemented: NebulaError {
        NebulaError(code: .init(domain: "FakeContentService", code: 0), kind: .unknown, message: "not implemented")
    }
}