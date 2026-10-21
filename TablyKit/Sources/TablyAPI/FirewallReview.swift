import Foundation

public enum FirewallReview: String, Encodable, Sendable {
    case confirm, undo
}

struct FirewallReviewBody: Encodable, Sendable {
    let action: FirewallReview
}
