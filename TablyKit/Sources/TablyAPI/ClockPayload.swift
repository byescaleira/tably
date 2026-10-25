import Foundation

public struct ClockPayload: Decodable, Equatable, Sendable {
    public let timestamp: Double?

    public var date: Date? { timestamp.map { Date(timeIntervalSince1970: $0 / 1000) } }
}
