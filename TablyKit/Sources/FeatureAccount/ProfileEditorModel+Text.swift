import FeatureCore
import Foundation
import TablyDomain

extension ProfileEditorModel {
    public var title: String { String(appLocalized: "Edit Profile") }

    public var saveTitle: String { String(appLocalized: "Save") }

    public var savingLabel: String { String(appLocalized: "Saving") }

    public var usernameTitle: String { String(appLocalized: "Username") }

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
        String(appLocalized: "Your profile is at tabnews.com.br/\(trimmedUsername).")
    }

    public var usernameError: String? {
        if problem == .failure(.usernameUnavailable) {
            return TablyError.usernameUnavailable.errorDescription
        }
        if !AccountRules.hasUsernameCharacters(trimmedUsername) {
            return String(appLocalized: "Use only letters and numbers, with no spaces or accents.")
        }
        if trimmedUsername.count > AccountRules.usernameLength.upperBound {
            return String(appLocalized: "Use up to 30 characters.")
        }
        return nil
    }

    public var bioTitle: String { String(appLocalized: "Bio") }

    public var bioCounter: String {
        "\(bio.count.formatted(.number.locale(.app)))/\(AccountRules.bioLimit.formatted(.number.locale(.app)))"
    }

    public var bioCounterLabel: String {
        String(appLocalized: "Characters used: \(bio.count) of \(AccountRules.bioLimit)")
    }

    public var bioFooter: String {
        String(appLocalized: "Markdown works here, just like in posts.")
    }

    public var bioError: String? {
        isBioTooLong ? String(appLocalized: "Use up to 5,000 characters.") : nil
    }

    public var previewTitle: String { String(appLocalized: "Preview") }

    public var emailTitle: String { String(appLocalized: "Email") }

    public var emailFooter: String {
        String(appLocalized: "Changing it sends a confirmation link to the new address.")
    }

    public var emailError: String? {
        problem == .failure(.emailUnavailable) ? TablyError.emailUnavailable.errorDescription : nil
    }

    public var emailSectionFooter: String { emailFooter + " " + notificationsFooter }

    public var notificationsTitle: String { String(appLocalized: "Email Notifications") }

    public var notificationsFooter: String {
        String(appLocalized: "TabNews emails you when someone replies to your posts and comments.")
    }

    public var changePasswordTitle: String { String(appLocalized: "Change Password") }

    public var problemMessage: String? {
        switch problem {
        case nil, .failure(.usernameUnavailable), .failure(.emailUnavailable): nil
        case .invalidLink: String(appLocalized: "This isn't a TabNews email confirmation link.")
        case .failure(.onSave), .failure(.onFetch):
            String(appLocalized: "Couldn't save the profile. Try again.")
        case .failure(let error): error.errorDescription
        }
    }

    public var unavailableTitle: String { String(appLocalized: "Couldn't load your profile") }

    public var discardTitle: String { String(appLocalized: "Discard Changes?") }

    public var discardMessage: String {
        String(appLocalized: "Your edits to the profile will be lost.")
    }

    public var confirmationHeading: String { String(appLocalized: "Confirm Your New Email") }

    public var confirmationInstructions: String {
        String(
            appLocalized:
                "We sent a link to \(pendingEmail ?? "") to confirm the change. Copy it from the email and paste it here. Your other changes are already saved."
        )
    }

    public var confirmationPlaceholder: String { String(appLocalized: "Confirmation Link") }

    public var confirmTitle: String { String(appLocalized: "Confirm") }

    public var confirmingLabel: String { String(appLocalized: "Confirming") }

    public var confirmationFooter: String {
        String(appLocalized: "If the email doesn't arrive, the address may already be in use.")
    }

    public var resendTitle: String { String(appLocalized: "Send Another Link") }

    public var resentMessage: String? {
        guard isLinkResent, let pendingEmail else { return nil }
        return String(appLocalized: "We sent another link to \(pendingEmail).")
    }
}
