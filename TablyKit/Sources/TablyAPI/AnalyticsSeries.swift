import Foundation

public enum AnalyticsSeries: String, CaseIterable, Sendable {
    case comments = "child-content-published"
    case posts = "root-content-published"
    case signups = "users-created"
}
