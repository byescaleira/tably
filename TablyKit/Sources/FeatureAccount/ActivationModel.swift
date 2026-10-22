import FeatureCore
import Foundation
import Observation
import TablyDomain

@MainActor @Observable
public final class ActivationModel {
    public enum Problem: Equatable, Sendable {
        case invalidLink
        case failure(TablyError)
    }

    public enum Notice: Equatable, Sendable {
        case newLinkSent, activated
    }

    public let email: String?
    public var link = "" {
        didSet {
            guard link != oldValue else { return }
            problem = nil
            notice = nil
        }
    }
    public private(set) var isBusy = false
    public private(set) var problem: Problem?
    public private(set) var notice: Notice?
    public private(set) var isSignedIn = false
    @ObservationIgnored private let password: String?
    @ObservationIgnored private let repositories: Repositories

    public init(repositories: Repositories, email: String? = nil, password: String? = nil) {
        self.repositories = repositories
        self.email = email
        self.password = password
    }

    public var hasCredentials: Bool { email != nil && password != nil }

    public var canActivate: Bool { !isBusy && EmailLink(link) != nil }

    public var isActivated: Bool { notice == .activated }

    public var isLinkExpired: Bool { problem == .failure(.linkExpired) }

    public var offersSignIn: Bool { isActivated || (!hasCredentials && isLinkExpired) }

    public func paste(_ text: String?) async {
        link = text ?? ""
        if canActivate { await activate() }
    }

    public func activate() async {
        guard !isBusy else { return }
        guard let parsed = EmailLink(link), parsed.matches(.activation) else {
            problem = .invalidLink
            return
        }
        isBusy = true
        problem = nil
        notice = nil
        defer { isBusy = false }
        do {
            try await repositories.account.activate(token: parsed.token)
        } catch is CancellationError {
            return
        } catch TablyError.missingRecord {
            problem = .failure(.linkExpired)
            return
        } catch {
            problem = .failure(error as? TablyError ?? .onSave)
            return
        }
        if hasCredentials {
            await signIn()
        } else {
            notice = .activated
        }
    }

    public func signInWithoutLink() async {
        guard !isBusy, hasCredentials else { return }
        isBusy = true
        problem = nil
        notice = nil
        defer { isBusy = false }
        await signIn()
    }

    private func signIn() async {
        guard let email, let password else { return }
        do {
            _ = try await repositories.account.signIn(email: email, password: password)
            isSignedIn = true
        } catch is CancellationError {
        } catch TablyError.accountNotActivated {
            link = ""
            notice = .newLinkSent
        } catch {
            problem = .failure(error as? TablyError ?? .onSave)
        }
    }
}
