import Foundation

public protocol FallbackDecodable: Decodable, RawRepresentable where RawValue == String {
    static var fallback: Self { get }
}

extension FallbackDecodable {
    public init(from decoder: any Decoder) throws {
        let raw = try decoder.singleValueContainer().decode(String.self)
        self = Self(rawValue: raw) ?? Self.fallback
    }
}
