import Foundation
import Observation
import TablyDomain

public enum OnboardingStep: Int, CaseIterable, Sendable {
    case welcome, tabcoins, tabcash, ready

    public var animation: TablyAnimation {
        switch self {
        case .welcome: .launch
        case .tabcoins: .tabcoins
        case .tabcash: .tabcash
        case .ready: .done
        }
    }
}

@MainActor @Observable
public final class OnboardingModel {
    public private(set) var step = OnboardingStep.welcome
    public private(set) var isDone: Bool
    public var isPresented = false
    @ObservationIgnored private var wantsSignIn = false
    @ObservationIgnored private let defaults: UserDefaults

    public init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        isDone = defaults.bool(forKey: Key.done)
    }

    public static var canSignIn: Bool {
        #if os(tvOS)
            false
        #else
            true
        #endif
    }

    public var canGoBack: Bool { step != .welcome }

    public func primary() {
        if isLast {
            finish(signIn: false)
        } else {
            advance()
        }
    }
    public var isLast: Bool { step == .ready }

    public func offer(isLaunchDismissed: Bool) {
        guard isLaunchDismissed, !isDone, !isPresented else { return }
        show()
    }

    public func show() {
        step = .welcome
        wantsSignIn = false
        isPresented = true
    }

    public func advance() {
        guard let next = OnboardingStep(rawValue: step.rawValue + 1) else { return }
        step = next
    }

    public func back() {
        guard let previous = OnboardingStep(rawValue: step.rawValue - 1) else { return }
        step = previous
    }

    public func finish(signIn: Bool) {
        isDone = true
        defaults.set(true, forKey: Key.done)
        wantsSignIn = signIn
        isPresented = false
    }

    public func takeSignInRequest() -> Bool {
        defer { wantsSignIn = false }
        return wantsSignIn
    }

    public var title: String {
        switch step {
        case .welcome: String(appLocalized: "Welcome to Tably")
        case .tabcoins: String(appLocalized: "Tabcoins")
        case .tabcash: String(appLocalized: "Tabcash")
        case .ready: String(appLocalized: "You're Ready")
        }
    }

    public func message(isSignedIn: Bool) -> String {
        switch step {
        case .welcome:
            String(
                appLocalized:
                    "Read TabNews, the community for tech and programming, right away. No account needed."
            )
        case .tabcoins:
            String(
                appLocalized:
                    "Every post and comment has tabcoins, the score the community gives it. Yours grow when people rate what you publish."
            )
        case .tabcash:
            String(
                appLocalized:
                    "Rating someone else's post or comment costs you 2 tabcoins and earns you 1 tabcash. The author gains or loses 1 tabcoin."
            )
        case .ready:
            readyMessage(isSignedIn: isSignedIn, canSignIn: Self.canSignIn)
        }
    }

    public func readyMessage(isSignedIn: Bool, canSignIn: Bool) -> String {
        if isSignedIn {
            String(appLocalized: "You're signed in, so you can rate, comment and publish.")
        } else if canSignIn {
            String(
                appLocalized:
                    "Sign in to rate, comment and publish, or start reading now. You can sign in anytime from Settings."
            )
        } else {
            String(
                appLocalized:
                    "Start reading now. Rating, commenting and publishing happen on iPhone, iPad and Mac."
            )
        }
    }

    public var primaryTitle: String {
        switch step {
        case .welcome: String(appLocalized: "Get Started")
        case .tabcoins, .tabcash: String(appLocalized: "Continue")
        case .ready: String(appLocalized: "Start Reading")
        }
    }

    public func secondaryTitle(isSignedIn: Bool, canSignIn: Bool) -> String? {
        guard isLast, !isSignedIn, canSignIn else { return nil }
        return String(appLocalized: "Sign In")
    }

    private enum Key {
        static let done = "tably.onboarding.done"
    }
}
