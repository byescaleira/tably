import FeatureCore
import Foundation
import Observation
import TablyDomain

@MainActor @Observable
public final class RecoveryModel {
    public enum Problem: Equatable, Sendable {
        case invalidLink
        case failure(TablyError)
    }

    public enum Notice: Equatable, Sendable {
        case linkSent, passwordChanged
    }

    public var email: String {
        didSet { if email != oldValue { problem = nil } }
    }
    public var link = "" {
        didSet { if link != oldValue { problem = nil } }
    }
    public var password = "" {
        didSet { if password != oldValue { problem = nil } }
    }
    public var isShowingLink = false
    public var isShowingPassword = false
    public private(set) var isBusy = false
    public private(set) var problem: Problem?
    public private(set) var notice: Notice?
    public private(set) var isSignedIn = false
    @ObservationIgnored private var token: String?
    @ObservationIgnored private let repositories: Repositories

    public init(repositories: Repositories, email: String? = nil) {
        self.repositories = repositories
        self.email = email ?? ""
    }

    public var hasEmail: Bool { AccountRules.isEmail(email) }

    public var canRequest: Bool { !isBusy && hasEmail }

    public var canContinue: Bool { !isBusy && !isLinkExpired && EmailLink(link) != nil }

    public var canSave: Bool { !isBusy && AccountRules.isPassword(password) }

    public var isLinkExpired: Bool { problem == .failure(.linkExpired) }

    public var offersSignIn: Bool { notice == .passwordChanged }

    public func requestLink() async {
        guard canRequest else { return }
        isBusy = true
        problem = nil
        notice = nil
        defer { isBusy = false }
        do {
            try await repositories.account.requestPasswordReset(email: AccountRules.trimmed(email))
            link = ""
            notice = .linkSent
            isShowingLink = true
        } catch is CancellationError {
        } catch {
            problem = .failure(error as? TablyError ?? .onSave)
        }
    }

    public func sendAnotherLink() async {
        guard hasEmail else {
            problem = nil
            isShowingLink = false
            return
        }
        await requestLink()
    }

    public func openLink() {
        problem = nil
        notice = nil
        isShowingLink = true
    }

    public func paste(_ text: String?) {
        link = text ?? ""
        if canContinue { continueWithLink() }
    }

    public func continueWithLink() {
        guard let parsed = EmailLink(link), parsed.matches(.recovery) else {
            problem = .invalidLink
            return
        }
        token = parsed.token
        password = ""
        problem = nil
        isShowingPassword = true
    }

    public func savePassword() async {
        guard canSave, let token else { return }
        isBusy = true
        problem = nil
        defer { isBusy = false }
        let password = AccountRules.trimmed(password)
        do {
            try await repositories.account.resetPassword(token: token, password: password)
        } catch is CancellationError {
            return
        } catch TablyError.linkExpired, TablyError.missingRecord {
            problem = .failure(.linkExpired)
            isShowingPassword = false
            return
        } catch {
            problem = .failure(error as? TablyError ?? .onSave)
            return
        }
        guard hasEmail else {
            notice = .passwordChanged
            return
        }
        do {
            _ = try await repositories.account.signIn(
                email: AccountRules.trimmed(email), password: password)
            isSignedIn = true
        } catch {
            notice = .passwordChanged
        }
    }
}
