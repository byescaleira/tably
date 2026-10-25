import Foundation

public struct LocalDraft: Codable, Hashable, Sendable {
    public var title: String
    public var body: String
    public var sourceURL: String
    public var updatedAt: Date
    public var key: String?
    public var target: ComposeTarget?

    public init(
        title: String = "", body: String = "", sourceURL: String = "", updatedAt: Date,
        key: String? = nil, target: ComposeTarget? = nil
    ) {
        self.title = title
        self.body = body
        self.sourceURL = sourceURL
        self.updatedAt = updatedAt
        self.key = key
        self.target = target
    }

    public var isEmpty: Bool {
        [title, body, sourceURL].allSatisfy {
            $0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        }
    }
}
