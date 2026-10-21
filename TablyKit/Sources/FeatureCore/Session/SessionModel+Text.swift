import Foundation
import TablyDomain

extension SessionModel {
    public var expiredTitle: String { String(appLocalized: "Your Session Ended") }

    public var expiredMessage: String {
        String(
            appLocalized:
                "Sign in again to keep participating. You can keep reading without an account.")
    }
}
