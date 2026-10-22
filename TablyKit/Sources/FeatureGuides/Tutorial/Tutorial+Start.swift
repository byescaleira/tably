import FeatureCore
import TablyDesignSystem

extension Guide {
    static var tourPages: [TutorialPage] {
        [
            TutorialPage(
                animation: .launch, title: "Welcome to Tably",
                message:
                    "Everything starts on the Home tab. Your profile is in You, and Settings keeps the choices that are yours."
            ),
            TutorialPage(
                animation: .done, title: "Three Tabs",
                message: "Each tab keeps its own place, so you can switch without losing your way.",
                steps: [
                    GuideStep(
                        "house", color: .retroOrange, title: "Home",
                        detail: "What matters right now, at a glance."),
                    GuideStep(
                        "person.crop.circle", color: .retroTeal, title: "You",
                        detail: "Your profile, posts and drafts."),
                    GuideStep(
                        "gearshape", color: .retroDenim, title: "Settings",
                        detail: "Appearance, language, guides and more."),
                ]),
        ]
    }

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
                animation: .posts, title: "Read Offline",
                message:
                    "Posts you've opened stay on this device, so you can read them without a connection."
            ),
        ]
    }
}
