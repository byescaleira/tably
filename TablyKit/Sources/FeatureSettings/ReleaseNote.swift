import FeatureCore
import TablyDomain

struct ReleaseNote: Identifiable, Equatable {
    let symbol: String
    let color: RetroColor
    let title: String
    let detail: String

    var id: String { symbol }
}

extension ReleaseNote {
    static var firstVersion: [ReleaseNote] {
        [
            ReleaseNote(
                symbol: "newspaper", color: .teal, title: String(appLocalized: "Read TabNews"),
                detail: String(
                    appLocalized:
                        "The feed, posts with code and tables, comments and profiles, and the posts you've opened even offline."
                )),
            ReleaseNote(
                symbol: "arrowtriangle.up", color: .olive, title: String(appLocalized: "Join In"),
                detail: String(
                    appLocalized:
                        "Sign in to rate with tabcoins, comment, reply and publish, with drafts on this device."
                )),
            ReleaseNote(
                symbol: "house", color: .tangerine, title: String(appLocalized: "Home and Library"),
                detail: String(
                    appLocalized:
                        "Your tabcoins and tabcash, what you were reading, and the posts you liked, read and rated."
                )),
            ReleaseNote(
                symbol: "translate", color: .denim, title: String(appLocalized: "Translate"),
                detail: String(
                    appLocalized: "Read posts and comments in your language, translated on device.")
            ),
            ReleaseNote(
                symbol: "hand.raised", color: .plum, title: String(appLocalized: "Hide and Block"),
                detail: String(
                    appLocalized: "Keep posts and people you don't want to see out of every list.")),
            ReleaseNote(
                symbol: "book", color: .avocado, title: String(appLocalized: "Guides"),
                detail: String(
                    appLocalized:
                        "A welcome that explains tabcoins and tabcash, and short guides for every part of the app."
                )),
            ReleaseNote(
                symbol: "globe", color: .sky, title: String(appLocalized: "Ten Languages"),
                detail: String(appLocalized: "Change the app's language right in Settings.")),
        ]
    }
}
