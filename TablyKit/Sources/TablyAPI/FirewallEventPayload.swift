import Foundation

public struct FirewallEventPayload: Decodable, Equatable, Sendable {
    public let affected: Affected?
    public let events: [EventPayload]?

    public struct Affected: Decodable, Equatable, Sendable {
        public let users: [UserPayload]?
        public let contents: [ContentPayload]?
    }
}
