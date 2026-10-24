import FeatureCore
import TablyDesignSystem

extension Guide {
    static var appearancePages: [TutorialPage] {
        [
            TutorialPage(
                animation: .editor, title: "Make It Yours",
                message:
                    "In Settings › Appearance, pick the theme and the accent color. The language is in Settings › Language."
            )
        ]
    }

    static var privacyPages: [TutorialPage] {
        [
            TutorialPage(
                animation: .privacy, title: "Straight to TabNews",
                message:
                    "Tably reads TabNews directly, with no server of its own in between, no ads and no tracking."
            ),
            TutorialPage(
                animation: .posts, title: "On This Device",
                message:
                    "Your likes, reading, hidden posts and blocks stay with you and never go to TabNews. Your session is kept in the Keychain."
            ),
        ]
    }
}
