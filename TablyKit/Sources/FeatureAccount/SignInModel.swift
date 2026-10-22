import FeatureCore
import Foundation
import Observation
import TablyDomain

@MainActor @Observable
public final class SignInModel {
    public enum Field: Hashable, Sendable {
        case email, password
    }

    public var email = "" {
        didSet { if email != oldValue { error = nil } }
    }
    public var password = "" {
        didSet { if password != oldValue { error = nil } }
    }
    public private(set) var isBusy = false
    public private(set) var error: TablyError?
    public private(set) var isSignedIn = false
    public var activation: ActivationModel?
    @ObservationIgnored private let repositories: Repositories

    public init(repositories: Repositories) {
        self.repositories = repositories
    }

    public var canSubmit: Bool {
        !isBusy && AccountRules.isEmail(email) && AccountRules.isPassword(password)
    }

    public var isAwaitingActivation: Bool { error == .accountNotActivated }

    public var isShowingActivation: Bool {
        get { activation != nil }
        set { if !newValue { activation = nil } }
    }

    public func openActivation() {
        let hasCredentials = AccountRules.isEmail(email) && AccountRules.isPassword(password)
        activation = ActivationModel(
            repositories: repositories,
            email: hasCredentials ? AccountRules.trimmed(email) : nil,
            password: hasCredentials ? AccountRules.trimmed(password) : nil)
    }

    public var recoveryRoute: Route {
        .recovery(email: AccountRules.isEmail(email) ? AccountRules.trimmed(email) : nil)
    }

    public func field(after field: Field) -> Field? {
        field == .email ? .password : nil
    }

    public func signIn() async {
        guard canSubmit else { return }
        isBusy = true
        error = nil
        defer { isBusy = false }
        do {
            _ = try await repositories.account.signIn(
                email: AccountRules.trimmed(email), password: AccountRules.trimmed(password))
            isSignedIn = true
        } catch is CancellationError {
        } catch {
            self.error = error as? TablyError ?? .onSave
            if self.error == .accountNotActivated { openActivation() }
        }
    }
}
