import FeatureCore
import Foundation
import Synchronization
import TablyDomain
import Testing

@testable import FeatureAccount

final class StubTransfer: SessionTransfer, Sendable {
    private struct State {
        var continuations: [AsyncStream<SessionTransferEvent>.Continuation] = []
        var answers: [(SessionTransferRequest, Bool)] = []
        var receive: Result<Void, TablyError> = .success(())
        var received = 0
    }

    private let storage = Mutex(State())

    var receiveResult: Result<Void, TablyError> {
        get { storage.withLock { $0.receive } }
        set { storage.withLock { $0.receive = newValue } }
    }

    var answers: [(SessionTransferRequest, Bool)] { storage.withLock { $0.answers } }

    var received: Int { storage.withLock { $0.received } }

    var isListening: Bool { storage.withLock { !$0.continuations.isEmpty } }

    func events() async -> AsyncStream<SessionTransferEvent> {
        let (stream, continuation) = AsyncStream<SessionTransferEvent>.makeStream()
        storage.withLock { $0.continuations.append(continuation) }
        return stream
    }

    func send(_ event: SessionTransferEvent) {
        for continuation in storage.withLock({ $0.continuations }) { continuation.yield(event) }
    }

    func answer(_ request: SessionTransferRequest, approve: Bool) async {
        storage.withLock { $0.answers.append((request, approve)) }
    }

    func receive(from endpoint: SessionTransferEndpoint) async throws {
        try storage.withLock { state in
            state.received += 1
            return state.receive
        }.get()
    }
}

@MainActor
struct SessionTransferTests {
    private func session(_ transfer: StubTransfer, signedIn: Bool = true) async throws
        -> SessionModel
    {
        let stub = StubAccount()
        stub.currentResult = .success(StubAccount.account())
        var repositories = try stub.repositories()
        repositories.transfer = transfer
        let session = SessionModel(repositories: repositories)
        await session.apply(signedIn ? .signedIn : .signedOut)
        return session
    }

    @Test func theIPhoneAsksBeforeSharingAndAnswersOnce() async throws {
        let transfer = StubTransfer()
        let session = try await session(transfer)
        let observing = Task { await session.observeTransfers() }
        while !transfer.isListening { await Task.yield() }
        let first = SessionTransferRequest()
        transfer.send(.requested(first))
        while !session.isShowingTransfer { await Task.yield() }
        #expect(session.transferMessage.contains("filipe"))
        let second = SessionTransferRequest()
        transfer.send(.requested(second))
        while transfer.answers.isEmpty { await Task.yield() }
        #expect(transfer.answers.first?.0 == second)
        #expect(transfer.answers.first?.1 == false)
        await session.answerTransfer(approve: true)
        #expect(!session.isShowingTransfer)
        #expect(transfer.answers.last?.0 == first)
        #expect(transfer.answers.last?.1 == true)
        observing.cancel()
    }

    @Test func aRequestTheTVGaveUpOnClosesTheGuide() async throws {
        let transfer = StubTransfer()
        let session = try await session(transfer)
        let observing = Task { await session.observeTransfers() }
        while !transfer.isListening { await Task.yield() }
        let request = SessionTransferRequest()
        transfer.send(.requested(request))
        while !session.isShowingTransfer { await Task.yield() }
        transfer.send(.withdrawn(SessionTransferRequest()))
        transfer.send(.withdrawn(request))
        while session.isShowingTransfer { await Task.yield() }
        await session.answerTransfer(approve: true)
        #expect(transfer.answers.isEmpty)
        observing.cancel()
    }

    @Test func theTVPairsOrSaysWhy() async throws {
        let transfer = StubTransfer()
        let account = AccountModel(session: try await session(transfer, signedIn: false))
        account.pickDevice()
        #expect(account.isPickingDevice)
        await account.pair(with: SessionTransferEndpoint("phone"))
        #expect(!account.isPickingDevice)
        #expect(!account.isPairing)
        #expect(account.pairingError == nil)
        #expect(transfer.received == 1)
        transfer.receiveResult = .failure(.pairingDeclined)
        await account.pair(with: SessionTransferEndpoint("phone"))
        #expect(account.pairingErrorMessage == TablyError.pairingDeclined.errorDescription)
        account.pickDevice()
        #expect(account.pairingError == nil)
        account.pickDevice(isSupported: false)
        #expect(!account.isPickingDevice)
        #expect(account.pairingErrorMessage == account.pairingUnavailable)
    }
}
