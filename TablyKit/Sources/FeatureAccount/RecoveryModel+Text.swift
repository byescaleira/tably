import FeatureCore
import Foundation
import TablyDomain

extension RecoveryModel {
    public var heading: String { String(appLocalized: "Reset Your Password") }

    public var emailFooter: String {
        String(appLocalized: "We'll email you a link to choose a new password.")
    }

    public var sendTitle: String { String(appLocalized: "Send Link") }

    public var sendingLabel: String { String(appLocalized: "Sending Link") }

    public var haveLinkTitle: String { String(appLocalized: "I Already Have a Link") }

    public var linkHeading: String { String(appLocalized: "Paste the Link") }

    public var linkInstructions: String {
        guard notice == .linkSent, hasEmail else {
            return String(
                appLocalized: "Open the password email, copy the link and paste it here.")
        }
        return String(
            appLocalized:
                "If there's an account with \(AccountRules.trimmed(email)), the link arrives in a few moments and is valid for 15 minutes. Copy it from the email and paste it here."
        )
    }

    public var linkPlaceholder: String { String(appLocalized: "Password Link") }

    public var continueTitle: String { String(appLocalized: "Continue") }

    public var linkFooter: String {
        String(
            appLocalized:
                "Opened the link in the browser? Choose the new password there, then sign in.")
    }

    public var resendTitle: String { String(appLocalized: "Send Another Link") }

    public var passwordHeading: String { String(appLocalized: "Choose a New Password") }

    public var passwordPlaceholder: String { String(appLocalized: "New Password") }

    public var passwordFooter: String {
        String(
            appLocalized:
                "At least 8 characters. TabNews signs you out on every other device when the password changes."
        )
    }

    public var saveTitle: String { String(appLocalized: "Save Password") }

    public var savingLabel: String { String(appLocalized: "Saving Password") }

    public var signInTitle: String { String(appLocalized: "Sign In") }

    public var problemMessage: String? {
        switch problem {
        case nil: nil
        case .invalidLink: String(appLocalized: "This isn't a TabNews password link.")
        case .failure(.linkExpired) where !hasEmail:
            String(
                appLocalized:
                    "This link expired or was already used. Enter your email and we'll send a new one."
            )
        case .failure(.onSave), .failure(.onFetch):
            String(appLocalized: "Couldn't reset the password. Try again.")
        case .failure(let error): error.errorDescription
        }
    }

    public var noticeMessage: String? {
        switch notice {
        case .passwordChanged:
            String(appLocalized: "Password changed. Sign in with the new password.")
        case .linkSent, nil: nil
        }
    }
}
