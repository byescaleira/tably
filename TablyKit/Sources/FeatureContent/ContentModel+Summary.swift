import FeatureCore
import Foundation
import TablyDomain

extension ContentModel {
    public var canSummarize: Bool {
        summarizer != nil && phase == .loaded && !isComment && !isUnavailable && hasBody
    }

    public var summarizeTitle: String { String(appLocalized: "Summarize") }

    public var summarizingLabel: String { String(appLocalized: "Summarizing") }

    public var summaryTitle: String { String(appLocalized: "Summary") }

    public var summaryFooter: String {
        String(appLocalized: "Made on this device by Apple Intelligence. It can make mistakes.")
    }

    public var summaryFailure: String {
        String(appLocalized: "Couldn't summarize this post.")
    }

    public var summaryPoints: [String] {
        if case .done(let points) = summaryState { points } else { [] }
    }

    public func summarize() async {
        guard canSummarize, summaryState != .working, let summarizer, let document else { return }
        summaryState = .working
        let text = SystemSummarizer.text(of: document)
        let language =
            Locale(identifier: "en").localizedString(forIdentifier: Locale.app.identifier)
            ?? "English"
        do {
            let points = try await summarizer.summarize(text, in: language)
            summaryState = points.isEmpty ? .failed : .done(points)
        } catch is CancellationError {
            summaryState = .idle
        } catch {
            summaryState = .failed
        }
    }
}
