import FeatureCore
import TablyDesignSystem

extension Guide {
    static var tourPages: [TutorialPage] {
        [
            TutorialPage(
                animation: .launch, title: "Welcome to Tably",
                message:
                    "Tably brings TabNews to your Apple devices. Each tab keeps its own place, so you can switch without losing your way."
            ),
            TutorialPage(
                animation: .posts, title: "Read and Write",
                message: "Three tabs cover what you read today and what you write.",
                steps: [
                    GuideStep(
                        "house", color: .retroOrange, title: "Home",
                        detail: "Your tabcoins, what you were reading and today's highlights."),
                    GuideStep(
                        "newspaper", color: .retroTeal, title: "Feed",
                        detail: "Relevant and Recent posts from TabNews."),
                    GuideStep(
                        "square.and.pencil", color: .retroDenim, title: "Publish",
                        detail: "New posts and your drafts."),
                ]),
            TutorialPage(
                animation: .account, title: "Keep and Take Part",
                message: "The last two tabs keep what's yours.",
                steps: [
                    GuideStep(
                        "books.vertical", color: .retroOlive, title: "Library",
                        detail: "Posts you liked, read and rated."),
                    GuideStep(
                        "person.crop.circle", color: .retroPlum, title: "You",
                        detail: "Your profile, your account and Settings."),
                ]),
        ]
    }

    static var tabcoinsPages: [TutorialPage] {
        [
            TutorialPage(
                animation: .tabcoins, title: "Tabcoins",
                message:
                    "Every post and comment shows its tabcoins, the score the community gives it. Your profile adds up what your content earned."
            ),
            TutorialPage(
                animation: .tabcash, title: "Rating Has a Cost",
                message: "Each rating moves tabcoins between you and the author.",
                steps: [
                    GuideStep(
                        "arrowtriangle.up", color: .retroOlive, title: "Rate Up",
                        detail: "The author gains 1 tabcoin."),
                    GuideStep(
                        "arrowtriangle.down", color: .retroRust, title: "Rate Down",
                        detail: "The author loses 1 tabcoin."),
                    GuideStep(
                        "gift", color: .retroMustard, title: "Tabcash",
                        detail: "You spend 2 tabcoins and earn 1 tabcash."),
                ]),
            TutorialPage(
                animation: .account, title: "Earn Your First Tabcoins",
                message:
                    "Rating needs tabcoins to spend. Publish posts and comments that help others, and your tabcoins grow as people rate them."
            ),
        ]
    }
}
