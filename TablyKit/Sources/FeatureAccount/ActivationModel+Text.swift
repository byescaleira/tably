import FeatureCore
import Foundation
import TablyDomain

extension ActivationModel {
    public var heading: String { String(appLocalized: "Activate Your Account") }

    public var instructions: String {
        guard let email else {
            return String(
                appLocalized: "Open the activation email, copy the link and paste it here.")
        }
        return String(
            appLocalized:
                "We sent a link to \(email). It's valid for 15 minutes. Copy it from the email and paste it here."
        )
    }

    public var linkPlaceholder: String { String(appLocalized: "Activation Link") }

    public var activateTitle: String { String(appLocalized: "Activate") }

    public var workingLabel: String { String(appLocalized: "Activating") }

    public var browserTitle: String { String(appLocalized: "I Activated in the Browser") }

    public var newLinkTitle: String { String(appLocalized: "Send a New Link") }

    public var signInTitle: String { String(appLocalized: "Sign In") }

    public var footer: String {
        hasCredentials
            ? String(
                appLocalized:
                    "If the email doesn't arrive, the address may already have an account: try signing in or resetting the password."
            )
            : String(appLocalized: "Opened the link in the browser? Then just sign in.")
    }

    public var problemMessage: String? {
        switch problem {
        case nil: nil
        case .invalidLink: String(appLocalized: "This isn't a TabNews activation link.")
        case .failure(.linkExpired) where !hasCredentials:
            String(
                appLocalized:
                    "This link expired or was already used. Sign in again and we'll email you a new one."
            )
        case .failure(.onSave), .failure(.onFetch):
            String(appLocalized: "Couldn't activate the account. Try again.")
        case .failure(let error): error.errorDescription
        }
    }

    public var noticeMessage: String? {
        switch notice {
        case nil: nil
        case .activated: String(appLocalized: "Account activated. Sign in to continue.")
        case .newLinkSent:
            if let email {
                String(appLocalized: "We sent a new link to \(email).")
            } else {
                nil
            }
        }
    }
}
