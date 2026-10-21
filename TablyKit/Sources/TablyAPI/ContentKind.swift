import Foundation

public enum ContentKind: String, Encodable, FallbackDecodable, Sendable {
    case content, ad, unknown

    public static let fallback = ContentKind.unknown
}
