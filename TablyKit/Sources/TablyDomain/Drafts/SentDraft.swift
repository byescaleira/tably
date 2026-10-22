import Foundation

public struct SentDraft: Codable, Hashable, Identifiable, Sendable {
    public var reference: PublicationReference
    public var title: String
    public var body: String
    public var sourceURL: String
    public var savedAt: Date

    public init(
        reference: PublicationReference, title: String, body: String, sourceURL: String,
        savedAt: Date
    ) {
        self.reference = reference
        self.title = title
        self.body = body
        self.sourceURL = sourceURL
        self.savedAt = savedAt
    }

    public var id: PublicationReference { reference }
}
