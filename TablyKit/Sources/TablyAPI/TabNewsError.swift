import Foundation

public enum TabNewsError: Error, Equatable, Sendable {
    case invalidRequest
    case invalidResponse
    case transport(URLError.Code)
    case status(Int)
    case server(status: Int, problem: TabNewsProblem)
    case sessionExpired(TabNewsProblem?)
    case decoding(String)

    public var status: Int? {
        switch self {
        case .status(let status), .server(let status, _): status
        case .sessionExpired: 401
        default: nil
        }
    }

    public var problem: TabNewsProblem? {
        switch self {
        case .server(_, let problem): problem
        case .sessionExpired(let problem): problem
        default: nil
        }
    }

    public var isSessionExpired: Bool {
        if case .sessionExpired = self { true } else { false }
    }
}
