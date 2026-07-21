import Foundation
import TablyDomain

/// In-memory `ContentService` for feed tests. Only `listContents` is exercised
/// by the feed; the remaining methods throw `notImplemented` so accidental use
/// fails loudly rather than silently returning a default.
final class FakeContentService: ContentService, @unchecked Sendable {
    /// The result returned by `listContents` (defaults to an empty page).
    var listResult: (items: [Content], pagination: Pagination?) = ([], nil)
    /// When set, `listContents` throws this instead of returning `listResult`.
    var listError: NebulaError?
    /// Every `listContents` query received, in order.
    private(set) var listQueries: [ListContentsQuery] = []

    func listContents(query: ListContentsQuery) async throws(NebulaError) -> (items: [Content], pagination: Pagination?) {
        listQueries.append(query)
        if let listError { throw listError }
        return listResult
    }

    func getContent(username: String, slug: String) async throws(NebulaError) -> Content { throw notImplemented }
    func createContent(_ body: CreateContentBody) async throws(NebulaError) -> Content { throw notImplemented }
    func updateContent(username: String, slug: String, body: UpdateContentBody) async throws(NebulaError) -> Content { throw notImplemented }
    func deleteContent(username: String, slug: String, mode: ContentDeleteMode) async throws(NebulaError) -> Content { throw notImplemented }

    private var notImplemented: NebulaError {
        NebulaError(code: .init(domain: "FakeContentService", code: 0), kind: .unknown, message: "not implemented")
    }
}