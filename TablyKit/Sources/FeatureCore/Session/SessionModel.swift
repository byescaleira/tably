import Foundation
import Observation
import TablyDomain

@MainActor @Observable
public final class SessionModel {
    public let repositories: Repositories
    public private(set) var generation = 0
    public private(set) var state = SessionState.signedOut
    public private(set) var account: Account?
    public private(set) var accountError: TablyError?
    public var hasExpired = false
    public private(set) var transferRequest: SessionTransferRequest?
    public private(set) var lastPublished: Publication?
    public private(set) var lastEdited: Publication?
    @ObservationIgnored private var isObserving = false
    @ObservationIgnored private var hasState = false
    @ObservationIgnored private var isSigningOut = false
    @ObservationIgnored private var accountRequest = 0
    @ObservationIgnored private var wantsSignIn = false
    @ObservationIgnored private let now: @Sendable () -> Date

    public init(repositories: Repositories, now: @escaping @Sendable () -> Date = { .now }) {
        self.repositories = repositories
        self.now = now
    }

    public var isSignedIn: Bool { state == .signedIn }

    public var isLoadingAccount: Bool { isSignedIn && account == nil && accountError == nil }

    public func reload() {
        generation += 1
    }

    public func observe() async {
        guard !isObserving else { return }
        isObserving = true
        defer { isObserving = false }
        for await next in await repositories.account.sessionStates() {
            await apply(next)
        }
    }

    public func apply(_ next: SessionState) async {
        let previous = state
        let isFirst = !hasState
        hasState = true
        state = next
        switch next {
        case .signedIn:
            hasExpired = false
            if isFirst || previous != next { await loadAccount() }
        case .signedOut:
            accountRequest += 1
            account = nil
            accountError = nil
            if !isFirst, previous == .signedIn, !isSigningOut { hasExpired = true }
            isSigningOut = false
        }
        if !isFirst, previous != next { generation += 1 }
    }

    public func loadAccount() async {
        accountRequest += 1
        let current = accountRequest
        accountError = nil
        do {
            let loaded = try await repositories.account.currentAccount()
            guard current == accountRequest else { return }
            account = loaded
            if let person = loaded?.person {
                await repositories.library.saveBalance(
                    BalanceRecord(
                        owner: person.id, day: BalanceTrend.day(of: now()),
                        tabcoins: person.tabcoins ?? 0, tabcash: person.tabcash ?? 0))
            }
        } catch is CancellationError {
        } catch {
            guard current == accountRequest, state == .signedIn else { return }
            accountError = error as? TablyError ?? .onFetch
        }
    }

    public var isShowingTransfer: Bool { transferRequest != nil }

    public func observeTransfers() async {
        for await event in await repositories.transfer.events() {
            switch event {
            case .requested(let request) where transferRequest == nil:
                transferRequest = request
            case .requested(let request):
                await repositories.transfer.answer(request, approve: false)
            case .withdrawn(let request):
                if transferRequest == request { transferRequest = nil }
            }
        }
    }

    #if DEBUG
        public func previewTransfer() {
            transferRequest = SessionTransferRequest()
        }
    #endif

    public func answerTransfer(approve: Bool) async {
        guard let request = transferRequest else { return }
        transferRequest = nil
        await repositories.transfer.answer(request, approve: approve)
    }

    public func didPublish(_ publication: Publication) {
        lastPublished = publication
    }

    public func didEdit(_ publication: Publication) {
        lastEdited = publication
    }

    public var publishedRoute: Route? {
        guard let lastPublished, lastPublished.parentID == nil else { return nil }
        return .publication(lastPublished.reference)
    }

    public func closeExpiry(signIn: Bool) {
        wantsSignIn = signIn
        hasExpired = false
    }

    public func takeSignInRequest() -> Bool {
        defer { wantsSignIn = false }
        return wantsSignIn
    }

    public func signOut() async {
        guard isSignedIn else { return }
        isSigningOut = true
        try? await repositories.account.signOut()
    }
}
