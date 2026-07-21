import Foundation
import TablyDomain

/// UDF actions dispatched to ``ContentReducer``. Intent actions (`load`, `vote`,
/// `compose`, `delete`, `clearError`) are triggered by the view-model; result
/// actions (`contentLoaded`, `childrenLoaded`, `voteResult`, `composeDone`,
/// `failed`) are produced by the use-cases after the domain service call
/// resolves.
public enum ContentAction: Sendable {
    // Intent
    case load(username: String, slug: String)
    case vote(username: String, slug: String, transaction: TransactionType)
    case compose(CreateContentBody)
    case delete(username: String, slug: String, mode: ContentDeleteMode)
    case clearError
    // Result
    case contentLoaded(Content)
    case childrenLoaded([Content])
    case voteResult(username: String, slug: String, TabCoinVoteResult)
    case composeDone(Content)
    case failed(NebulaError)
}