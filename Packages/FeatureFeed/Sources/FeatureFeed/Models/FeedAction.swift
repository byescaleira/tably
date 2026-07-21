import Foundation
import TablyDomain

/// UDF actions dispatched to ``FeedReducer``. Intent actions (`load`, `refresh`,
/// `loadMore`) are triggered by the view-model; result actions (`feedLoaded`,
/// `moreLoaded`, `failed`) are produced by the use-cases after the domain
/// service call resolves. `clearError` is a UI intent.
public enum FeedAction: Sendable {
    // Intent
    case load(Strategy)
    case refresh
    case loadMore
    case clearError
    // Result
    case feedLoaded(items: [Content], pagination: Pagination?, strategy: Strategy)
    case moreLoaded(items: [Content], pagination: Pagination?)
    case failed(NebulaError)
}