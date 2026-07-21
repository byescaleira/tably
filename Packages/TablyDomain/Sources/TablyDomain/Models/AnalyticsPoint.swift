import Foundation

/// One point of a `/analytics/*` series. `date` is a short label
/// (`"dd/mm"`-style) — kept as `String` to match the API verbatim.
public struct AnalyticsPoint: Codable, Sendable, Hashable {
    public let date: String
    public let value: Int

    public init(date: String, value: Int) {
        self.date = date
        self.value = value
    }
}

/// Resource series exposed by `/api/v1/analytics`. The wire value-field name
/// differs per resource (`respostas` / `conteudos` / `cadastros`); the
/// networking layer maps each onto `AnalyticsPoint.value`.
public enum AnalyticsResource: String, Codable, Sendable, CaseIterable {
    case childContent = "child-content-published"
    case rootContent = "root-content-published"
    case usersCreated = "users-created"
}