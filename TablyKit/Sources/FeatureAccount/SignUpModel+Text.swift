import FeatureCore
import Foundation

extension SignUpModel {
    public var title: String { String(appLocalized: "Create Your Account on TabNews") }

    public var message: String {
        String(
            appLocalized:
                "TabNews asks for a quick human check on its website, so your account is created there."
        )
    }

    public var websiteStepTitle: String { String(appLocalized: "Sign Up on TabNews") }

    public var websiteStepDetail: String {
        String(appLocalized: "Choose a username, email and password, and confirm you're human.")
    }

    public var emailStepTitle: String { String(appLocalized: "Confirm Your Email") }

    public var emailStepDetail: String {
        String(appLocalized: "Open the activation link TabNews sends to your inbox.")
    }

    public var signInStepTitle: String { String(appLocalized: "Sign In to Tably") }

    public var signInStepDetail: String {
        String(appLocalized: "Come back to Tably and use the same email and password.")
    }

    public var openTitle: String { String(appLocalized: "Continue on TabNews") }

    public var openHint: String { String(appLocalized: "Opens the TabNews sign-up page.") }

    public var signInTitle: String { String(appLocalized: "Sign In") }

    public var termsNotice: String {
        String(appLocalized: "By creating an account, you agree to the TabNews Terms of Use.")
    }

    public var termsTitle: String { String(appLocalized: "Read the Terms of Use") }
}
