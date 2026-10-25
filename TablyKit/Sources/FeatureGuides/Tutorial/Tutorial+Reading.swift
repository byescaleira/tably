import FeatureCore
import TablyDesignSystem

extension Guide {
    static var libraryPages: [TutorialPage] {
        [
            TutorialPage(
                animation: .posts, title: "Your Library",
                message:
                    "Library keeps three lists on this device, so you can find any post again.",
                steps: [
                    GuideStep(
                        "heart", color: .retroRust, title: "Liked",
                        detail: "Tap the heart in a post to keep it."),
                    GuideStep(
                        "book", color: .retroTeal, title: "Read",
                        detail: "Every post you open, with where you stopped."),
                    GuideStep(
                        "arrowtriangle.up", color: .retroOlive, title: "Rated",
                        detail: "Posts and comments you rated."),
                ]),
            TutorialPage(
                animation: .offline, title: "Read Offline",
                message:
                    "Posts you've opened stay on this device, so you can read them without a connection."
            ),
        ]
    }

    static var translatePages: [TutorialPage] {
        [
            TutorialPage(
                animation: .conversation, title: "Read in Your Language",
                message:
                    "When a post or comment is in another language, tap Translate. Apple translates it on this device, and See Original brings it back."
            )
        ]
    }

    static var listenPages: [TutorialPage] {
        [
            TutorialPage(
                animation: .voices, title: "Listen to Posts",
                message:
                    "Tap the headphones in a post to hear it read aloud, without the code blocks. It keeps playing in the background and on the Lock Screen."
            ),
            TutorialPage(
                animation: .voices, title: "Pick a Voice",
                message: "Choose how Tably sounds and what it reads.",
                steps: [
                    GuideStep(
                        "waveform", color: .retroTeal, title: "Voices",
                        detail: "Download a voice, or create your own from a short recording."),
                    GuideStep(
                        "bubble.left.and.bubble.right", color: .retroDenim,
                        title: "Read Comments",
                        detail: "Turn it on in the player to hear the discussion too."),
                ]),
        ]
    }
}
