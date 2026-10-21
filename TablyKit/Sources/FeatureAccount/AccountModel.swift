import FeatureCore
import Foundation
import Observation
import TablyDomain

@MainActor @Observable
public final class AccountModel {
    public enum Phase: Equatable, Sendable {
        case signedOut, loading
        case failed(TablyError)
        case signedIn(username: String)
    }

    public var isConfirmingSignOut = false
    @ObservationIgnored private let session: SessionModel

    public init(session: SessionModel) {
        self.session = session
    }

    public var phase: Phase {
        guard session.isSignedIn else { return .signedOut }
        if let username = session.account?.person.username { return .signedIn(username: username) }
        if let error = session.accountError { return .failed(error) }
        return .loading
    }

    public var username: String? {
        if case .signedIn(let username) = phase { username } else { nil }
    }

    public func confirmSignOut() {
        isConfirmingSignOut = true
    }

    public func cancelSignOut() {
        isConfirmingSignOut = false
    }

    public func signOut() async {
        isConfirmingSignOut = false
        await session.signOut()
    }

    public func retry() async {
        await session.loadAccount()
    }
}
