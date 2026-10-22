import Foundation
import TablyAPI
import TablyDomain

enum TabNewsFailure {
    static let offlineCodes: Set<URLError.Code> = [
        .notConnectedToInternet, .timedOut, .networkConnectionLost, .cannotFindHost,
        .cannotConnectToHost, .dnsLookupFailed, .dataNotAllowed, .internationalRoamingOff,
    ]

    static func map(_ error: any Error, writing: Bool) -> any Error {
        if error is CancellationError || error is TablyError { return error }
        guard let error = error as? TabNewsError else { return generic(writing) }
        switch error {
        case .transport(let code):
            return offlineCodes.contains(code) ? TablyError.offline : generic(writing)
        case .sessionExpired:
            return TablyError.sessionExpired
        case .server(let status, let problem):
            return server(status: status, problem: problem, writing: writing)
        case .status(let status):
            return status >= 500 ? TablyError.serverUnavailable : generic(writing)
        case .invalidRequest, .invalidResponse, .decoding:
            return generic(writing)
        }
    }

    private static func server(status: Int, problem: TabNewsProblem, writing: Bool) -> TablyError {
        let location = problem.errorLocationCode ?? ""
        let isTaken = location.hasSuffix("ALREADY_EXISTS")
        switch (status, problem.key) {
        case (400, "username") where isTaken || problem.type == "any.invalid":
            return .usernameUnavailable
        case (400, "email") where isTaken: return .emailUnavailable
        case (400, "token_id"), (404, "token_id"): return .linkExpired
        case (400, "slug") where isTaken: return .titleInUse
        default: break
        }
        switch status {
        case 401 where location.hasSuffix("DATA_MISMATCH"): return .invalidCredentials
        case 403 where location.hasSuffix("NEGATIVE_USER_EARNINGS"): return .publishingBlocked
        case 400 where problem.key == nil && location.isEmpty && problem.message != nil:
            return .badRequest(problem.message ?? "")
        case 422 where location.hasSuffix("TABCOINS:OWN_CONTENT"): return .ownContent
        case 422 where location.hasSuffix("RATE_CONTENT:NOT_ENOUGH"): return .notEnoughTabcoins
        case 422 where location.hasSuffix("TABCOINS:SERIALIZATION_FAILURE"): return .tooManyRequests
        case 403 where location.hasSuffix("USER_NOT_ACTIVATED"): return .accountNotActivated
        case 401, 403: return .notAllowed
        case 404: return .missingRecord
        case 429: return .tooManyRequests
        case 500...: return .serverUnavailable
        default:
            guard let message = problem.message, !message.isEmpty else { return generic(writing) }
            return .rejected(message)
        }
    }

    private static func generic(_ writing: Bool) -> TablyError {
        writing ? .onSave : .onFetch
    }
}
