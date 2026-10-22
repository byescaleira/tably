import FeatureCore
import Foundation
import Observation
import TablyDomain

@MainActor @Observable
public final class SignUpModel {
    public enum Field: Hashable, Sendable {
        case username, email, password
    }

    public var username = "" {
        didSet { if username != oldValue { error = nil } }
    }
    public var email = "" {
        didSet { if email != oldValue { error = nil } }
    }
    public var password = "" {
        didSet { if password != oldValue { error = nil } }
    }
    public private(set) var isBusy = false
    public private(set) var error: TablyError?
    public var activation: ActivationModel?
    @ObservationIgnored private let repositories: Repositories

    public init(repositories: Repositories) {
        self.repositories = repositories
    }

    public var trimmedUsername: String { AccountRules.trimmed(username) }

    public var canSubmit: Bool {
        !isBusy && AccountRules.isUsername(trimmedUsername) && AccountRules.isEmail(email)
            && AccountRules.isPassword(password)
    }

    public var hasInvalidUsernameCharacters: Bool {
        !AccountRules.hasUsernameCharacters(trimmedUsername)
    }

    public var isUsernameTooLong: Bool {
        trimmedUsername.count > AccountRules.usernameLength.upperBound
    }

    public var isAwaitingActivation: Bool { activation != nil }

    public var isShowingActivation: Bool {
        get { activation != nil }
        set { if !newValue { activation = nil } }
    }

    public func field(after field: Field) -> Field? {
        switch field {
        case .username: .email
        case .email: .password
        case .password: nil
        }
    }

    public func signUp() async {
        guard canSubmit else { return }
        isBusy = true
        error = nil
        defer { isBusy = false }
        let email = AccountRules.trimmed(email)
        let password = AccountRules.trimmed(password)
        do {
            try await repositories.account.signUp(
                username: trimmedUsername, email: email, password: password)
            activation = ActivationModel(
                repositories: repositories, email: email, password: password)
        } catch is CancellationError {
        } catch {
            self.error = error as? TablyError ?? .onSave
        }
    }
}
