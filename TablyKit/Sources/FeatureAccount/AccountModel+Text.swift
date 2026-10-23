import FeatureCore
import Foundation
import TablyDomain

extension AccountModel {
    public var title: String { String(appLocalized: "You") }

    public var invitationTitle: String { String(appLocalized: "Join TabNews") }

    public var invitationMessage: String {
        #if os(tvOS)
            String(
                appLocalized:
                    "Sign in with the Tably app on your iPhone or iPad. Create an account or reset the password there too."
            )
        #else
            String(appLocalized: "Rate, comment and publish with your TabNews account.")
        #endif
    }

    public var pairTitle: String { String(appLocalized: "Sign In with iPhone") }

    public var pairingLabel: String { String(appLocalized: "Waiting for the iPhone") }

    public var pairingUnavailable: String {
        String(appLocalized: "Signing in with iPhone needs an Apple TV 4K.")
    }

    public var pairingErrorMessage: String? {
        isPairingUnsupported ? pairingUnavailable : pairingError?.errorDescription
    }

    public var signInTitle: String { String(appLocalized: "Sign In") }

    public var signUpTitle: String { String(appLocalized: "Create Account") }

    public var retryTitle: String { String(appLocalized: "Try Again") }

    public var failureTitle: String { String(appLocalized: "Couldn't load your profile") }

    public var failureMessage: String {
        if case .failed(let error) = phase { error.errorDescription ?? "" } else { "" }
    }

    public var accountSectionTitle: String { String(appLocalized: "Account") }

    public var activityTitle: String { String(appLocalized: "Activity") }

    public var profileTitle: String { String(appLocalized: "Your Profile") }

    public var balanceText: String? {
        guard let person = session.account?.person else { return nil }
        let tabcoins = String(appLocalized: "\(person.tabcoins ?? 0) tabcoins")
        let tabcash = String(appLocalized: "\(person.tabcash ?? 0) tabcash")
        return "\(tabcoins) · \(tabcash)"
    }

    public var cardAccessibilityLabel: String {
        [username, balanceText, profileTitle].compactMap(\.self).joined(separator: ", ")
    }

    public var signOutTitle: String { String(appLocalized: "Sign Out") }

    public var editTitle: String { String(appLocalized: "Edit Profile") }

    public var newPostTitle: String { String(appLocalized: "New Post") }

    public var draftsTitle: String { String(appLocalized: "TabNews Drafts") }

    public var deleteTitle: String { String(appLocalized: "Delete Account") }

    public var deletionGuideTitle: String { String(appLocalized: "Delete Your Account?") }

    public var deletionGuideMessage: String {
        String(
            appLocalized:
                "TabNews doesn't let apps delete accounts. Write to the team at \(Self.deletionAddress) and they'll delete it with its content."
        )
    }

    public var signOutGuideTitle: String { String(appLocalized: "Sign Out of TabNews?") }

    public var signOutGuideMessage: String {
        #if os(tvOS)
            String(
                appLocalized: "You'll leave TabNews on this Apple TV. Your iPhone stays signed in."
            )
        #else
            if let username {
                String(
                    appLocalized:
                        "You'll leave \(username) on this device. You can keep reading and sign in again anytime."
                )
            } else {
                String(appLocalized: "You can keep reading. Sign in again to participate.")
            }
        #endif
    }
}
