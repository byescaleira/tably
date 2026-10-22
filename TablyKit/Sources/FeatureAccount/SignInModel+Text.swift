import FeatureCore
import Foundation
import TablyDomain

extension SignInModel {
    public var title: String { String(appLocalized: "Sign In") }

    public var workingLabel: String { String(appLocalized: "Signing In") }

    public var activationLinkTitle: String { String(appLocalized: "I Have an Activation Link") }

    public var signUpTitle: String { String(appLocalized: "Create Account") }

    public var forgotPasswordTitle: String { String(appLocalized: "Forgot Password?") }

    public var heading: String { String(appLocalized: "Your TabNews Account") }

    public var footer: String {
        String(appLocalized: "Use the same email and password as on tabnews.com.br.")
    }

    public var errorMessage: String? {
        switch error {
        case nil: nil
        case .onSave, .onFetch: String(appLocalized: "Couldn't sign in. Try again.")
        case .accountNotActivated:
            String(
                appLocalized:
                    "Your account isn't active yet. We emailed you a new link, valid for 15 minutes."
            )
        case let error?: error.errorDescription
        }
    }
}
