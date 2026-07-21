import Foundation
import Nebula

/// Tolerant ISO8601 coding for TabNews dates. The API emits dates WITH
/// fractional seconds for content (`...51.997Z`) and WITHOUT for `/status`
/// (`...15Z`); this strategy accepts both. Created per-call to stay
/// thread-safe without relying on `ISO8601DateFormatter` sendability.
public enum TablyDateCoder {
    public static func decode(_ string: String) -> Date? {
        let fractional = ISO8601DateFormatter()
        fractional.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        if let date = fractional.date(from: string) { return date }
        let plain = ISO8601DateFormatter()
        plain.formatOptions = [.withInternetDateTime]
        return plain.date(from: string)
    }

    public static func encode(_ date: Date) -> String {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        return formatter.string(from: date)
    }
}

extension JSONDecoder.DateDecodingStrategy {
    /// Tolerant ISO8601 (fractional-or-not) decode strategy.
    public static var tablyISO8601: JSONDecoder.DateDecodingStrategy {
        .custom { decoder in
            let container = try decoder.singleValueContainer()
            let raw = try container.decode(String.self)
            guard let date = TablyDateCoder.decode(raw) else {
                throw DecodingError.dataCorruptedError(in: container, debugDescription: "invalid ISO8601 date: \(raw)")
            }
            return date
        }
    }
}

extension JSONEncoder.DateEncodingStrategy {
    /// ISO8601 encode strategy with fractional seconds.
    public static var tablyISO8601: JSONEncoder.DateEncodingStrategy {
        .custom { date, encoder in
            var container = encoder.singleValueContainer()
            try container.encode(TablyDateCoder.encode(date))
        }
    }
}

/// The configured Nebula codec pair shared by every Tally request.
/// snake_case ↔ camelCase + tolerant ISO8601 dates.
public enum TablyJSONCodec {
    public static let decoder = NebulaJSONDecoder(.init(
        keyDecodingStrategy: .convertFromSnakeCase,
        dateDecodingStrategy: .tablyISO8601
    ))
    public static let encoder = NebulaJSONEncoder(.init(
        dateEncodingStrategy: .tablyISO8601,
        keyEncodingStrategy: .convertToSnakeCase
    ))
}