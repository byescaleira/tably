import FeatureCore
import Foundation
import TablyDomain

extension SignUpModel {
    public var title: String { String(appLocalized: "Create Account") }

    public var workingLabel: String { String(appLocalized: "Creating Account") }

    public var heading: String { String(appLocalized: "New TabNews Account") }

    public var usernameCounter: String {
        "\(trimmedUsername.count.formatted(.number.locale(.app)))/\(AccountRules.usernameLength.upperBound.formatted(.number.locale(.app)))"
    }

    public var usernameCounterLabel: String {
        String(
            appLocalized:
                "Characters used: \(trimmedUsername.count) of \(AccountRules.usernameLength.upperBound)"
        )
    }

    public var usernameFooter: String {
        String(
            appLocalized: "Your public name on TabNews: letters and numbers, 3 to 30 characters.")
    }

    public var usernameError: String? {
        if error == .usernameUnavailable { return error?.errorDescription }
        if hasInvalidUsernameCharacters {
            return String(appLocalized: "Use only letters and numbers, with no spaces or accents.")
        }
        if isUsernameTooLong {
            return String(appLocalized: "Use up to 30 characters.")
        }
        return nil
    }

    public var credentialsFooter: AttributedString {
        AttributedString(
            appLocalized:
                "Your password needs at least 8 characters. By creating an account, you agree to the [TabNews Terms of Use](https://www.tabnews.com.br/termos-de-uso)."
        )
    }

    public var credentialsError: String? {
        switch error {
        case nil, .usernameUnavailable: nil
        case .onSave, .onFetch: String(appLocalized: "Couldn't create the account. Try again.")
        case let error?: error.errorDescription
        }
    }
}
