import Foundation
import Network
import TablyDomain

actor NetworkSessionTransfer: SessionTransfer {
    static let service = "tably-session"
    static let timeout = Duration.seconds(30)

    private let session: SessionStore
    private let verify: @Sendable () async throws -> Void
    private let queue = DispatchQueue(label: "com.byescaleira.tably.session-transfer")
    private var listener: NWListener?
    private var pending: [UUID: NWConnection] = [:]
    private var listeners: [UUID: AsyncStream<SessionTransferRequest>.Continuation] = [:]

    init(session: SessionStore, verify: @escaping @Sendable () async throws -> Void) {
        self.session = session
        self.verify = verify
    }

    func requests() -> AsyncStream<SessionTransferRequest> {
        let (stream, continuation) = AsyncStream<SessionTransferRequest>.makeStream()
        let id = UUID()
        listeners[id] = continuation
        continuation.onTermination = { _ in Task { await self.removeListener(id) } }
        startListening()
        return stream
    }

    func answer(_ request: SessionTransferRequest, approve: Bool) async {
        guard let connection = pending.removeValue(forKey: request.id) else { return }
        guard approve, let stored = await session.storedSession() else {
            send(SessionTransferMessage(kind: .declined), over: connection)
            return
        }
        send(
            SessionTransferMessage(
                kind: .session, token: stored.token, expiresAt: stored.expiresAt),
            over: connection)
    }

    func receive(from endpoint: SessionTransferEndpoint) async throws {
        guard let endpoint = endpoint.raw as? NWEndpoint else { throw TablyError.pairingFailed }
        let connection = NWConnection(to: endpoint, using: .applicationService)
        connection.start(queue: queue)
        defer { connection.cancel() }
        let data = try await Self.receiveAll(from: connection)
        let stored = try SessionTransferMessage.decoded(from: data).session()
        await session.store(token: stored.token, expiresAt: stored.expiresAt)
        do {
            try await verify()
        } catch {
            await session.clear()
            throw TablyError.pairingFailed
        }
    }

    private func startListening() {
        #if os(iOS)
            guard listener == nil,
                let listener = try? NWListener(applicationService: Self.service)
            else { return }
            listener.newConnectionHandler = { connection in
                Task { await self.accept(connection) }
            }
            listener.start(queue: queue)
            self.listener = listener
        #endif
    }

    private func accept(_ connection: NWConnection) async {
        connection.start(queue: queue)
        guard await session.storedSession() != nil else {
            send(SessionTransferMessage(kind: .signedOut), over: connection)
            return
        }
        guard !listeners.isEmpty else {
            send(SessionTransferMessage(kind: .declined), over: connection)
            return
        }
        let request = SessionTransferRequest()
        pending[request.id] = connection
        for continuation in listeners.values { continuation.yield(request) }
    }

    private func removeListener(_ id: UUID) {
        listeners[id] = nil
    }

    private nonisolated func send(_ message: SessionTransferMessage, over connection: NWConnection)
    {
        let data = (try? message.encoded()) ?? Data()
        connection.send(
            content: data, contentContext: .finalMessage, isComplete: true,
            completion: .contentProcessed { _ in connection.cancel() })
    }

    private static func receiveAll(from connection: NWConnection) async throws -> Data {
        try await withThrowingTaskGroup(of: Data.self) { group in
            group.addTask { try await read(from: connection, collected: Data()) }
            group.addTask {
                try await Task.sleep(for: timeout)
                throw TablyError.pairingFailed
            }
            defer { group.cancelAll() }
            guard let data = try await group.next() else { throw TablyError.pairingFailed }
            return data
        }
    }

    private static func read(from connection: NWConnection, collected: Data) async throws -> Data {
        var collected = collected
        while true {
            let (chunk, isComplete) = try await chunk(from: connection)
            collected.append(chunk)
            guard collected.count <= SessionTransferMessage.maximumSize else {
                throw TablyError.pairingFailed
            }
            if isComplete { return collected }
        }
    }

    private static func chunk(from connection: NWConnection) async throws -> (Data, Bool) {
        try await withCheckedThrowingContinuation { continuation in
            connection.receive(
                minimumIncompleteLength: 1, maximumLength: SessionTransferMessage.maximumSize
            ) { data, _, isComplete, error in
                if error != nil {
                    continuation.resume(throwing: TablyError.pairingFailed)
                } else {
                    continuation.resume(returning: (data ?? Data(), isComplete))
                }
            }
        }
    }
}
