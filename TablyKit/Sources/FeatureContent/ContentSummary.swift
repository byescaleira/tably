import Foundation
import TablyMarkdown

#if canImport(FoundationModels) && !os(tvOS)
    import FoundationModels
#endif

public protocol PostSummarizer: Sendable {
    func summarize(_ text: String, in language: String) async throws -> [String]
}

public enum SummaryState: Equatable, Sendable {
    case idle, working
    case done([String])
    case failed
}

public enum SystemSummarizer {
    public static let maximumPoints = 3
    public static let maximumCharacters = 6_000

    public static func text(of document: MarkdownDocument) -> String {
        let prose = document.blocks.filter { block in
            if case .code = block { return false }
            return true
        }
        return String(MarkdownDocument(blocks: prose).plainText.prefix(maximumCharacters))
    }

    public static var available: (any PostSummarizer)? {
        #if canImport(FoundationModels) && !os(tvOS)
            if case .available = SystemLanguageModel.default.availability {
                return AppleIntelligenceSummarizer()
            }
        #endif
        return nil
    }
}

#if canImport(FoundationModels) && !os(tvOS)
    @Generable
    struct GeneratedSummary {
        @Guide(description: "Short points that summarize the post", .maximumCount(3))
        var points: [String]
    }

    struct AppleIntelligenceSummarizer: PostSummarizer {
        func summarize(_ text: String, in language: String) async throws -> [String] {
            let session = LanguageModelSession(
                instructions:
                    "Summarize a post from TabNews, a Brazilian tech community, in up to three short points written in \(language). Keep names and technical terms. Do not add opinions."
            )
            let response = try await session.respond(to: text, generating: GeneratedSummary.self)
            return Array(response.content.points.prefix(SystemSummarizer.maximumPoints))
        }
    }
#endif

#if DEBUG
    public struct SampleSummarizer: PostSummarizer {
        public static let launchKey = "tably.developer.sampleSummary"

        public static var isRequested: Bool { UserDefaults.standard.bool(forKey: launchKey) }

        public init() {}

        public func summarize(_ text: String, in language: String) async throws -> [String] {
            [
                "The author argues developers will orchestrate AI tools more than write code.",
                "Human review and testing are described as fading, which the comments dispute.",
                "Junior roles feel the change first, according to the post.",
            ]
        }
    }
#endif
