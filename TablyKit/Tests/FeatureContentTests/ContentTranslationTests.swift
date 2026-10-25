import FeatureCore
import Foundation
import Synchronization
import TablyDomain
import TablyMarkdown
import Testing

@testable import FeatureContent

struct FakeTranslator: ContentTranslator {
    enum Outcome: Sendable {
        case uppercased, failure, cancellation
    }

    var outcome = Outcome.uppercased

    func translate(_ texts: [String]) async throws -> [String] {
        switch outcome {
        case .uppercased: texts.map { $0.uppercased() }
        case .failure: throw TablyError.onFetch
        case .cancellation: throw CancellationError()
        }
    }
}

final class GateTranslator: ContentTranslator {
    private let gate: AsyncStream<Void>
    private let opener: AsyncStream<Void>.Continuation
    private let count = Mutex(0)

    init() {
        (gate, opener) = AsyncStream<Void>.makeStream()
    }

    var calls: Int { count.withLock { $0 } }

    func open() {
        opener.yield()
        opener.finish()
    }

    func translate(_ texts: [String]) async throws -> [String] {
        count.withLock { $0 += 1 }
        for await _ in gate { break }
        return texts.map { $0.uppercased() }
    }
}

@MainActor
final class FlagSwitch {
    var isOn = true
}

@MainActor
struct ContentTranslationTests {
    private static let body =
        "# Olá\n\nEste é um texto em português sobre como eu aprendi a programar no meu tempo livre."

    private func model(
        app: String = "en", supportsTranslation: Bool = true,
        comments: [CommentNode] = []
    ) throws -> (ContentModel, Calls) {
        let stub = StubContent(
            result: .success(StubContent.post(body: Self.body)), commentsResult: .success(comments))
        let content = ContentModel(
            reference: StubContent.reference, repositories: try stub.repositories(),
            supportsTranslation: supportsTranslation,
            appLanguage: { Locale.Language(identifier: app) })
        return (content, stub.calls)
    }

    private func drain(_ content: ContentModel, with translator: some ContentTranslator) async {
        var rounds = 0
        while !content.translationQueue.isEmpty && rounds < 4 {
            await content.translatePending(with: translator)
            rounds += 1
        }
    }

    @Test func thePostTranslatesInPlaceAndBack() async throws {
        let (content, _) = try model()
        await content.load()
        #expect(content.canTranslate(.post))
        content.translate(.post)
        #expect(content.translationState(of: .post) == .translating)
        #expect(content.translationRequest == 1)
        #expect(content.pendingLanguages?.source.languageCode == "pt")
        #expect(content.pendingLanguages?.target.languageCode == "en")
        await content.translatePending(with: FakeTranslator())
        #expect(content.translationState(of: .post) == .translated)
        #expect(content.displayedTitle == "COMO APRENDI SWIFT")
        #expect(content.headerTitle == "COMO APRENDI SWIFT")
        #expect(
            content.displayedDocument?.blocks.first == .heading(level: 1, content: [.text("OLÁ")])
        )
        #expect(content.translatedFromText(.post) != nil)
        content.showOriginal(.post)
        #expect(content.displayedTitle == "Como aprendi Swift")
        #expect(content.displayedDocument == content.document)
        content.translate(.post)
        #expect(content.translationState(of: .post) == .translated)
        #expect(content.translationRequest == 1)
        #expect(content.pendingLanguages == nil)
    }

    @Test(arguments: [("pt", true), ("en", false)])
    func nothingToOfferInTheSameLanguageOrWithoutTheFramework(app: String, supported: Bool)
        async throws
    {
        let (content, _) = try model(app: app, supportsTranslation: supported)
        await content.load()
        #expect(!content.canTranslate(.post))
        content.translate(.post)
        #expect(content.translationState(of: .post) == .original)
        #expect(content.translationRequest == 0)
    }

    @Test func turningTheFlagOffShowsTheOriginalAgain() async throws {
        let flag = FlagSwitch()
        let stub = StubContent(result: .success(StubContent.post(body: Self.body)))
        let content = ContentModel(
            reference: StubContent.reference, repositories: try stub.repositories(),
            isTranslationOn: { flag.isOn },
            appLanguage: { Locale.Language(identifier: "en") })
        await content.load()
        content.translate(.post)
        await content.translatePending(with: FakeTranslator())
        #expect(content.displayedTitle == "COMO APRENDI SWIFT")
        flag.isOn = false
        #expect(content.displayedTitle == "Como aprendi Swift")
        #expect(content.displayedDocument == content.document)
    }

    @Test func theFlagTurnsTranslationOff() async throws {
        let stub = StubContent(result: .success(StubContent.post(body: Self.body)))
        let content = ContentModel(
            reference: StubContent.reference, repositories: try stub.repositories(),
            isTranslationOn: { false }, appLanguage: { Locale.Language(identifier: "en") })
        await content.load()
        #expect(!content.canTranslate(.post))
        content.translate(.post)
        #expect(content.translationRequest == 0)
    }

    @Test func aFailureOffersAnotherTryAndACancelGoesBack() async throws {
        let (content, _) = try model()
        await content.load()
        content.translate(.post)
        await content.translatePending(with: FakeTranslator(outcome: .failure))
        #expect(content.translationState(of: .post) == .failed)
        #expect(content.displayedDocument == content.document)
        content.translate(.post)
        await content.translatePending(with: FakeTranslator(outcome: .cancellation))
        #expect(content.translationState(of: .post) == .original)
        content.translate(.post)
        await content.translatePending(with: FakeTranslator())
        #expect(content.translationState(of: .post) == .translated)
    }

    @Test func aCommentJoinsTheQueueWithoutAnotherSession() async throws {
        let (content, _) = try model(comments: [StubContent.comment("a", by: "ana")])
        await content.start()
        let row = try #require(content.commentRows(maximumIndent: 4).first)
        content.translate(.post)
        content.translate(.comment(row.id))
        #expect(content.translationRequest == 1)
        await drain(content, with: FakeTranslator())
        #expect(content.translationState(of: .post) == .translated)
        #expect(content.translationState(of: .comment(row.id)) == .translated)
        #expect(content.displayedDocument(of: row) != content.document(of: row))
        let texts = content.displayedDocument(of: row)?.translatableTexts ?? []
        #expect(!texts.isEmpty && texts.allSatisfy { $0 == $0.uppercased() })
    }

    @Test func aSecondRunIsIgnoredWhileTheFirstIsTranslating() async throws {
        let (content, _) = try model()
        await content.load()
        let gate = GateTranslator()
        content.translate(.post)
        let first = Task { await content.translatePending(with: gate) }
        while gate.calls == 0 { await Task.yield() }
        content.translate(.post)
        await content.translatePending(with: gate)
        #expect(gate.calls == 1)
        gate.open()
        await first.value
        #expect(gate.calls == 1)
        #expect(content.translationState(of: .post) == .translated)
        #expect(content.pendingLanguages == nil)
    }

    @Test func aTargetThatLostItsLanguageLeavesTheQueue() async throws {
        let (content, _) = try model(comments: [StubContent.comment("a", by: "ana")])
        await content.start()
        let row = try #require(content.commentRows(maximumIndent: 4).first)
        content.translate(.post)
        content.translate(.comment(row.id))
        content.languages[.post] = nil
        await drain(content, with: FakeTranslator())
        #expect(content.translationState(of: .post) == .original)
        #expect(content.translationState(of: .comment(row.id)) == .translated)
        #expect(content.pendingLanguages == nil)
    }

    @Test(arguments: [("en", true), ("pt", false)])
    func theCommentsFooterOffersTranslationOnlyWhenThereIsSome(app: String, offers: Bool)
        async throws
    {
        let (content, _) = try model(app: app, comments: [StubContent.comment("a", by: "ana")])
        await content.start()
        #expect(content.hasTranslatableComment == offers)
        #expect(content.commentsFooter?.hasSuffix("or translate.") == offers)
    }

    @Test func aReloadWithNewTextDropsTheOldTranslation() async throws {
        let (content, calls) = try model(comments: [StubContent.comment("a", by: "ana")])
        await content.start()
        let row = try #require(content.commentRows(maximumIndent: 4).first)
        content.translate(.post)
        content.translate(.comment(row.id))
        await drain(content, with: FakeTranslator())
        await content.load()
        await content.loadComments()
        #expect(content.translationState(of: .post) == .translated)
        #expect(content.translationState(of: .comment(row.id)) == .translated)
        calls.edit()
        await content.load()
        await content.loadComments()
        #expect(content.translationState(of: .post) == .original)
        #expect(content.translationState(of: .comment(row.id)) == .original)
        #expect(content.displayedDocument == content.document)
        #expect(content.displayedDocument(of: row) == content.document(of: row))
    }

    @Test func aTranslationOfOldTextIsNotMixedIntoNewText() async throws {
        let (content, calls) = try model()
        await content.load()
        let gate = GateTranslator()
        content.translate(.post)
        let running = Task { await content.translatePending(with: gate) }
        while gate.calls == 0 { await Task.yield() }
        calls.edit()
        await content.load()
        gate.open()
        await running.value
        #expect(content.translationState(of: .post) == .original)
        #expect(content.displayedDocument == content.document)
    }

    @Test func theLanguageComesFromTheText() {
        #expect(LanguageDetector.language(of: "1234 !!") == nil)
        #expect(
            LanguageDetector.language(
                of: "This is a long English paragraph about how I learned to write apps in Swift."
            )?.languageCode == "en")
        #expect(
            LanguageDetector.language(
                of: "Este é um parágrafo longo em português sobre como aprendi a fazer apps."
            )?.languageCode == "pt")
    }
}
