import Foundation
import TablyDomain

extension SessionModel {
    public var expiredTitle: String { String(appLocalized: "Your Session Ended") }

    public var newPostTitle: String { String(appLocalized: "New Post") }

    public var transferTitle: String { String(appLocalized: "Sign In on Apple TV?") }

    public var transferMessage: String {
        guard let username = account?.person.username else {
            return String(
                appLocalized:
                    "Apple TV will use your TabNews account. Signing out on Apple TV keeps you signed in here."
            )
        }
        return String(
            appLocalized:
                "Apple TV will use your TabNews account \(username). Signing out on Apple TV keeps you signed in here."
        )
    }

    public var expiredMessage: String {
        #if os(tvOS)
            String(
                appLocalized:
                    "Sign in again with your iPhone. You can keep reading without an account.")
        #else
            String(
                appLocalized:
                    "Sign in again to keep participating. You can keep reading without an account.")
        #endif
    }
}
