import FeatureCore
import Foundation
import TablyDomain

extension ListenPlayer {
    public var playTitle: String {
        isPlaying ? String(appLocalized: "Pause") : String(appLocalized: "Play")
    }

    public var playSymbol: String { isPlaying ? "pause.fill" : "play.fill" }

    public var nextTitle: String { String(appLocalized: "Next Sentence") }

    public var previousTitle: String { String(appLocalized: "Previous Sentence") }

    public var speedTitle: String { String(appLocalized: "Speed") }

    public var voicesTitle: String { String(appLocalized: "Voices") }

    public var stopTitle: String { String(appLocalized: "Stop Listening") }

    public var closeTitle: String { String(appLocalized: "Close") }

    public var nowPlayingTitle: String { script?.title ?? "" }

    public var authorText: String {
        guard let author = script?.author else { return "" }
        return String(appLocalized: "by \(author)")
    }

    public var statusText: String? {
        switch phase {
        case .loading: String(appLocalized: "Preparing the voice…")
        case .failed(let message): message
        case .finished: String(appLocalized: "Finished")
        case .idle, .playing, .paused: nil
        }
    }

    public var subtitle: String {
        statusText ?? currentLine?.text ?? authorText
    }

    public func rateTitle(_ value: Double) -> String {
        "\(value.formatted(.number.precision(.fractionLength(0...2)).locale(.app)))×"
    }

    public var commentsTitle: String { String(appLocalized: "Read Comments") }

    public var commentsValue: String {
        readsComments ? String(appLocalized: "On") : String(appLocalized: "Off")
    }

    public var progressText: String {
        let count = lines.count
        let current = min(index + 1, count)
        return String(appLocalized: "Sentence \(current) of \(count)")
    }
}
