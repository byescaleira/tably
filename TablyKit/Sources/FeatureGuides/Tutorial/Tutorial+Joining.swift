import FeatureCore
import TablyDesignSystem

extension Guide {
    static var participatePages: [TutorialPage] {
        [
            TutorialPage(
                animation: .account, title: "Rate and Comment",
                message:
                    "Sign in with your TabNews account to take part. The first time, you agree to the TabNews terms of use.",
                steps: [
                    GuideStep(
                        "arrowtriangle.up", color: .retroOlive, title: "Rate",
                        detail: "Use the up or down arrow on a post or comment."),
                    GuideStep(
                        "bubble.left", color: .retroDenim, title: "Comment",
                        detail: "Tap Comment below the post."),
                    GuideStep(
                        "arrowshape.turn.up.left", color: .retroTeal, title: "Reply",
                        detail: "Tap Reply below any comment."),
                ]),
            TutorialPage(
                animation: .conversation, title: "Keep It Kind",
                message:
                    "TabNews has zero tolerance for abusive content. Rate what helps, and explain when you disagree."
            ),
        ]
    }

    static var publishPages: [TutorialPage] {
        [
            TutorialPage(
                animation: .editor, title: "Write a Post",
                message:
                    "Tap the pencil at the top of Home or Feed. Drafts stay on this device until you publish, so you can write offline."
            ),
            TutorialPage(
                animation: .posts, title: "Send It to TabNews",
                message: "Check everything before it goes out.",
                steps: [
                    GuideStep(
                        "textformat", color: .retroTeal, title: "Markdown",
                        detail:
                            "The text takes shape as you type, and the shortcuts at the end add the syntax."
                    ),
                    GuideStep(
                        "link", color: .retroDenim, title: "Source",
                        detail: "Add a link when you share someone else's work."),
                    GuideStep(
                        "paperplane", color: .retroOrange, title: "Publish",
                        detail: "Your post goes to TabNews and opens right away."),
                ]),
        ]
    }

    static var safetyPages: [TutorialPage] {
        [
            TutorialPage(
                animation: .block, title: "Hide and Block",
                message: "Open the More menu of a post, comment or profile.",
                steps: [
                    GuideStep(
                        "eye.slash", color: .retroDenim, title: "Hide Post",
                        detail: "The post leaves every list."),
                    GuideStep(
                        "hand.raised", color: .retroRust, title: "Block",
                        detail: "Their posts and comments leave every list."),
                    GuideStep(
                        "gearshape", color: .retroTeal, title: "Settings",
                        detail: "Undo either one in Hidden Posts or Blocked People."),
                ])
        ]
    }
}
