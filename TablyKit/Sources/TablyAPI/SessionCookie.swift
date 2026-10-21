import Foundation

public enum SessionCookie: Equatable, Sendable {
    case set(token: String, expiresAt: Date?)
    case cleared

    static let name = "session_id"

    init?(response: HTTPURLResponse, url: URL, now: Date) {
        guard let header = response.value(forHTTPHeaderField: "Set-Cookie"),
            let cookie = Self.cookie(in: header)
        else { return nil }
        let attributes = cookie.split(separator: ";")
        let token = attributes.first.map { String($0.dropFirst(Self.name.count + 1)) } ?? ""
        let maxAge = cookie.firstMatch(of: /;\s*[Mm]ax-[Aa]ge=(-?\d+)/).flatMap { Int($0.output.1) }
        let expiresAt =
            maxAge.map { now.addingTimeInterval(TimeInterval($0)) }
            ?? Self.expires(header: header, url: url)
        if token.isEmpty || token == "invalid" || expiresAt.map({ $0 <= now }) == true {
            self = .cleared
        } else {
            self = .set(token: token, expiresAt: expiresAt)
        }
    }

    private static func cookie(in header: String) -> Substring? {
        guard let start = header.firstMatch(of: /(?:^|,)\s*session_id=/) else { return nil }
        let rest = header[start.range].drop { $0 == "," || $0 == " " }.startIndex
        let cookie = header[rest...]
        let end = cookie.dropFirst().firstMatch(of: /,\s*[A-Za-z0-9_\-]+=/)?.range.lowerBound
        return cookie[..<(end ?? cookie.endIndex)]
    }

    private static func expires(header: String, url: URL) -> Date? {
        HTTPCookie.cookies(withResponseHeaderFields: ["Set-Cookie": header], for: url)
            .first { $0.name == name }?.expiresDate
    }
}
