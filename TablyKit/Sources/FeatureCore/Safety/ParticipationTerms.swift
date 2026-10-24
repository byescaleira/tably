import Foundation
import Observation

@MainActor @Observable
public final class ParticipationTerms {
    public static let termsURL = URL(string: "https://www.tabnews.com.br/termos-de-uso")

    public private(set) var isAccepted: Bool
    public private(set) var isAsking = false
    @ObservationIgnored private var pending: (@MainActor () -> Void)?
    @ObservationIgnored private let defaults: UserDefaults

    public init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        isAccepted = defaults.bool(forKey: Key.accepted)
    }

    public var isPresented: Bool {
        get { isAsking }
        set { if !newValue { isAsking = false } }
    }

    public func perform(_ action: @escaping @MainActor () -> Void) {
        guard !isAccepted else {
            action()
            return
        }
        guard !isAsking else { return }
        pending = action
        isAsking = true
    }

    public func accept() {
        isAccepted = true
        defaults.set(true, forKey: Key.accepted)
        isAsking = false
    }

    public func decline() {
        isAsking = false
    }

    public func finish() {
        guard !isAsking else { return }
        let action = isAccepted ? pending : nil
        pending = nil
        action?()
    }

    public var title: String { String(appLocalized: "Before You Join In") }

    public var message: String {
        String(
            appLocalized:
                "TabNews has zero tolerance for abusive content. When you rate, comment or publish, you follow the TabNews terms of use."
        )
    }

    public var linkTitle: String { String(appLocalized: "Read the Terms of Use") }

    private enum Key {
        static let accepted = "tably.terms.accepted"
    }
}
