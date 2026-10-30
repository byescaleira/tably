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
                animation: .posts, title: "Read Today",
                message: "Home and Feed cover what you read today.",
                steps: readingSteps),
            TutorialPage(
                animation: .account, title: "Keep What's Yours",
                message: "The last three tabs keep what's yours and what's next.",
                steps: [
                    GuideStep(
                        "books.vertical", color: .retroOlive, title: "Library",
                        detail: "Posts you liked, read and rated."),
                    GuideStep(
                        "gearshape", color: .retroPlum, title: "Settings",
                        detail: "Your account, your profile and how Tably works."),
                    GuideStep(
                        "magnifyingglass", color: .retroMustard, title: "Search",
                        detail: "The topics trending on TabNews and in your sources."),
                ]),
        ]
    }

    private static var readingSteps: [GuideStep] {
        var steps = [
            GuideStep(
                "house", color: .retroOrange, title: "Home",
                detail: "Your tabcoins, what you were reading and today's highlights."),
            GuideStep(
                "newspaper", color: .retroTeal, title: "Feed",
                detail: "Relevant and Recent posts from TabNews."),
        ]
        #if !os(tvOS)
            steps.append(
                GuideStep(
                    "square.and.pencil", color: .retroDenim, title: "New Post",
                    detail:
                        "The pencil at the top of Home and Feed. Touch and hold it for your drafts."
                ))
        #endif
        return steps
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
