import Foundation

public struct SessionTransferEndpoint: Sendable {
    public static let service = "tably-session"

    public let raw: any Sendable

    public init(_ raw: any Sendable) {
        self.raw = raw
    }
}

public struct SessionTransferRequest: Identifiable, Hashable, Sendable {
    public let id: UUID

    public init(id: UUID = UUID()) {
        self.id = id
    }
}

public enum SessionTransferEvent: Hashable, Sendable {
    case requested(SessionTransferRequest)
    case withdrawn(SessionTransferRequest)
}

public protocol SessionTransfer: Sendable {
    func events() async -> AsyncStream<SessionTransferEvent>
    func answer(_ request: SessionTransferRequest, approve: Bool) async
    func receive(from endpoint: SessionTransferEndpoint) async throws
}

public struct NoSessionTransfer: SessionTransfer {
    public init() {}

    public func events() async -> AsyncStream<SessionTransferEvent> {
        AsyncStream { $0.finish() }
    }

    public func answer(_ request: SessionTransferRequest, approve: Bool) async {}

    public func receive(from endpoint: SessionTransferEndpoint) async throws {
        throw TablyError.pairingFailed
    }
}
