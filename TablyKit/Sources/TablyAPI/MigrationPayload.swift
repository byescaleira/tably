import Foundation

public struct MigrationPayload: Decodable, Equatable, Sendable {
    public let name: String?
    public let path: String?
    public let timestamp: FlexibleValue?
}
