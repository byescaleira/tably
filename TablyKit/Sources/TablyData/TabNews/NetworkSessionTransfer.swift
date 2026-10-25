import Foundation
import Network
import TablyDomain

actor NetworkSessionTransfer: SessionTransfer {
    static let timeout = Duration.seconds(30)

    private let session: SessionStore
    private let verify: @Sendable () async throws -> Void
    private let queue = DispatchQueue(label: "com.byescaleira.tably.session-transfer")
    private var listener: NWListener?
    private var pending: [UUID: NWConnection] = [:]
    private var listeners: [UUID: AsyncStream<SessionTransferEvent>.Continuation] = [:]

    init(session: SessionStore, verify: @escaping @Sendable () async throws -> Void) {
        self.session = session
        self.verify = verify
    }

    func events() -> AsyncStream<SessionTransferEvent> {
        let (stream, continuation) = AsyncStream<SessionTransferEvent>.makeStream()
        let id = UUID()
        listeners[id] = continuation
        continuation.onTermination = { _ in Task { await self.removeListener(id) } }
        startListening()
        return stream
    }

    func answer(_ request: SessionTransferRequest, approve: Bool) async {
        guard let connection = pending.removeValue(forKey: request.id) else { return }
        announce(.withdrawn(request))
        send(await reply(approve: approve), over: connection)
    }

    func receive(from endpoint: SessionTransferEndpoint) async throws {
        guard let endpoint = endpoint.raw as? NWEndpoint else { throw TablyError.pairingFailed }
        let connection = NWConnection(to: endpoint, using: .applicationService)
        Self.cancelOnFailure(connection)
        connection.start(queue: queue)
        defer { connection.cancel() }
        try await adopt(try await Self.receiveAll(from: connection))
    }

    func reply(approve: Bool) async -> SessionTransferMessage {
        guard approve else { return SessionTransferMessage(kind: .declined) }
        guard let stored = await session.storedSession() else {
            return SessionTransferMessage(kind: .signedOut)
        }
        return SessionTransferMessage(
            kind: .session, token: stored.token, expiresAt: stored.expiresAt)
    }

    func admission() async -> SessionTransferMessage? {
        guard await session.storedSession() != nil else {
            return SessionTransferMessage(kind: .signedOut)
        }
        guard !listeners.isEmpty else { return SessionTransferMessage(kind: .declined) }
        return nil
    }

    func adopt(_ data: Data) async throws {
        let stored = try SessionTransferMessage.decoded(from: data).session()
        await session.stage(token: stored.token, expiresAt: stored.expiresAt)
        do {
            try await verify()
        } catch {
            await session.clear()
            throw (error as? TablyError) == .offline ? TablyError.offline : TablyError.pairingFailed
        }
        await session.publish()
    }

    private func startListening() {
        #if os(iOS)
            guard listener == nil,
                let listener = try? NWListener(applicationService: SessionTransferEndpoint.service)
            else { return }
            listener.newConnectionHandler = { connection in
                Task { await self.accept(connection) }
            }
            listener.stateUpdateHandler = { state in
                if case .failed = state { Task { await self.dropListener() } }
            }
            listener.start(queue: queue)
            self.listener = listener
        #endif
    }

    private func dropListener() {
        listener?.cancel()
        listener = nil
    }

    private func accept(_ connection: NWConnection) async {
        Self.cancelOnFailure(connection)
        connection.start(queue: queue)
        if let refusal = await admission() {
            send(refusal, over: connection)
            return
        }
        let request = SessionTransferRequest()
        pending[request.id] = connection
        announce(.requested(request))
        connection.receive(minimumIncompleteLength: 1, maximumLength: 1) { _, _, _, _ in
            Task { await self.withdraw(request) }
        }
        Task {
            try? await Task.sleep(for: Self.timeout)
            self.withdraw(request)
        }
    }

    private func withdraw(_ request: SessionTransferRequest) {
        guard let connection = pending.removeValue(forKey: request.id) else { return }
        connection.cancel()
        announce(.withdrawn(request))
    }

    private func announce(_ event: SessionTransferEvent) {
        for continuation in listeners.values { continuation.yield(event) }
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

    private static func cancelOnFailure(_ connection: NWConnection) {
        connection.stateUpdateHandler = { state in
            if case .failed = state { connection.cancel() }
        }
    }

    private static func receiveAll(from connection: NWConnection) async throws -> Data {
        try await withThrowingTaskGroup(of: Data.self) { group in
            group.addTask { try await read(from: connection) }
            group.addTask {
                try await Task.sleep(for: timeout)
                throw TablyError.pairingFailed
            }
            defer { group.cancelAll() }
            guard let data = try await group.next() else { throw TablyError.pairingFailed }
            return data
        }
    }

    private static func read(from connection: NWConnection) async throws -> Data {
        var collected = Data()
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
        try await withTaskCancellationHandler {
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
        } onCancel: {
            connection.cancel()
        }
    }
}
