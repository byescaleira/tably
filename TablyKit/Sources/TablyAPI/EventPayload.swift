import Foundation

public struct EventPayload: Decodable, Equatable, Sendable {
    public let id: String?
    public let type: EventKind?
    public let originatorUserId: String?
    public let metadata: JSONValue?
    public let createdAt: Date?
}
