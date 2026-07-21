import Foundation
import TablyDomain

/// In-memory `ContentTreeService` for content detail tests. Only `children` is
/// exercised by the feature; the remaining methods throw `notImplemented` so
/// accidental use fails loudly rather than silently returning a default.
final class FakeContentTreeService: ContentTreeService, @unchecked Sendable {
    /// Result returned by `children(username:slug:)`.
    var childrenResult: [Content] = []
    /// When set, `children` throws this instead of returning `childrenResult`.
    var childrenError: NebulaError?
    private(set) var childrenCalls: [(username: String, slug: String)] = []

    func children(username: String, slug: String) async throws(NebulaError) -> [Content] {
        childrenCalls.append((username, slug))
        if let childrenError { throw childrenError }
        return childrenResult
    }

    func parent(username: String, slug: String) async throws(NebulaError) -> Content { throw notImplemented }
    func root(username: String, slug: String) async throws(NebulaError) -> Content { throw notImplemented }
    func thumbnail(username: String, slug: String) async throws(NebulaError) -> Data { throw notImplemented }

    private var notImplemented: NebulaError {
        NebulaError(code: .init(domain: "FakeContentTreeService", code: 0), kind: .unknown, message: "not implemented")
    }
}