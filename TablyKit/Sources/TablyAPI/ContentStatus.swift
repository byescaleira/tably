import Foundation

public enum ContentStatus: String, Encodable, FallbackDecodable, Sendable {
    case draft, published, deleted, firewall, unknown

    public static let fallback = ContentStatus.unknown
}
