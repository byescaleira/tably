import Foundation

public struct SessionTransferEndpoint: Sendable {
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

public protocol SessionTransfer: Sendable {
    func requests() async -> AsyncStream<SessionTransferRequest>
    func answer(_ request: SessionTransferRequest, approve: Bool) async
    func receive(from endpoint: SessionTransferEndpoint) async throws
}

public struct NoSessionTransfer: SessionTransfer {
    public init() {}

    public func requests() async -> AsyncStream<SessionTransferRequest> {
        AsyncStream { $0.finish() }
    }

    public func answer(_ request: SessionTransferRequest, approve: Bool) async {}

    public func receive(from endpoint: SessionTransferEndpoint) async throws {
        throw TablyError.pairingFailed
    }
}
