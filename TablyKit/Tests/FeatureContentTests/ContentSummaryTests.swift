import FeatureCore
import Foundation
import TablyDomain
import TablyMarkdown
import Testing

@testable import FeatureContent

struct FakeSummarizer: PostSummarizer {
    let points: [String]
    let fails: Bool

    func summarize(_ text: String, in language: String) async throws -> [String] {
        if fails { throw TablyError.onFetch }
        return points
    }
}

@MainActor
struct ContentSummaryTests {
    private func model(_ summarizer: (any PostSummarizer)?) async throws -> ContentModel {
        let stub = StubContent(
            result: .success(StubContent.post()),
            commentsResult: .success([StubContent.comment("a", by: "ana")]))
        let content = ContentModel(
            reference: StubContent.reference, repositories: try stub.repositories(),
            summarizer: summarizer)
        await content.start()
        return content
    }

    @Test func withoutTheModelThereIsNoSummary() async throws {
        let content = try await model(nil)
        #expect(!content.canSummarize)
    }

    @Test func summarizingShowsThePoints() async throws {
        let content = try await model(FakeSummarizer(points: ["Um", "Dois"], fails: false))
        #expect(content.canSummarize)
        #expect(content.summaryState == .idle)
        await content.summarize()
        #expect(content.summaryPoints == ["Um", "Dois"])
    }

    @Test func aFailedSummaryOffersAnotherTry() async throws {
        let content = try await model(FakeSummarizer(points: [], fails: true))
        await content.summarize()
        #expect(content.summaryState == .failed)
        let empty = try await model(FakeSummarizer(points: [], fails: false))
        await empty.summarize()
        #expect(empty.summaryState == .failed)
    }

    @Test func theTextLeavesCodeOut() {
        let document = MarkdownParser.parse(
            "Texto antes\n\n```swift\nlet x = 1\n```\n\nTexto depois")
        let text = SystemSummarizer.text(of: document)
        #expect(text.contains("Texto antes"))
        #expect(text.contains("Texto depois"))
        #expect(!text.contains("let x"))
    }

    @Test func theTextStopsAtTheLimit() {
        let long = String(repeating: "palavra ", count: 2_000)
        let text = SystemSummarizer.text(of: MarkdownParser.parse(long))
        #expect(text.count == SystemSummarizer.maximumCharacters)
    }
}
