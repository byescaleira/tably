import FeatureCore
import Foundation
import TablyDomain
import TablyMarkdown
import Testing

@testable import FeatureContent

@MainActor
struct ContentModelTests {
    private let now = Date(timeIntervalSince1970: 1_792_587_605)

    private func model(_ stub: StubContent) throws -> ContentModel {
        ContentModel(reference: StubContent.reference, repositories: try stub.repositories()) {
            [now] in now
        }
    }

    @Test func loadsThePostAndParsesTheBody() async throws {
        let content = try model(StubContent(result: .success(StubContent.post())))
        #expect(content.isLoading)
        #expect(content.headerTitle == content.exampleTitle)
        await content.load()
        #expect(content.phase == .loaded)
        #expect(content.title == "Como aprendi Swift")
        #expect(content.headerTitle == "Como aprendi Swift")
        #expect(content.hasBody)
        #expect(content.document?.blocks.first == .heading(level: 1, content: [.text("Olá")]))
        #expect(!content.showsEmptyState)
    }

    @Test func comingBackKeepsThePostAndAFailedLoadKeepsIt() async throws {
        let stub = StubContent(
            result: .success(StubContent.post()),
            commentsResult: .success([StubContent.comment("a", by: "ana")]))
        let content = try model(stub)
        await content.start()
        await content.start()
        #expect(stub.calls.count == 2)
        stub.calls.fail()
        await content.load()
        await content.loadComments()
        #expect(content.phase == .loaded)
        #expect(content.commentsPhase == .loaded)
        #expect(content.comments.count == 1)
        #expect(!content.showsEmptyState)
        #expect(content.commentsFailure == nil)
    }

    @Test func anEmptyBodyDrawsNothing() async throws {
        let content = try model(StubContent(result: .success(StubContent.post(body: nil))))
        await content.load()
        #expect(!content.hasBody)
        #expect(!content.showsEmptyState)
    }

    @Test func aDeletedOrMissingPostIsUnavailable() async throws {
        let deleted = try model(StubContent(result: .success(StubContent.post(status: .deleted))))
        await deleted.load()
        #expect(deleted.isUnavailable)
        #expect(deleted.showsEmptyState)
        #expect(deleted.emptyStateAction == .back)
        #expect(deleted.emptyStateActionTitle == String(appLocalized: "Back"))
        #expect(deleted.shareURL == nil)
        let missing = try model(StubContent(result: .failure(.missingRecord)))
        await missing.load()
        #expect(missing.isUnavailable)
        #expect(missing.failure == nil)
        #expect(missing.emptyStateTitle == String(appLocalized: "This post isn't available"))
    }

    @Test func aFailureOffersRetry() async throws {
        let content = try model(StubContent(result: .failure(.offline)))
        await content.load()
        #expect(content.failure == .offline)
        #expect(content.emptyStateAction == .retry)
        #expect(content.emptyStateActionTitle == String(appLocalized: "Try Again"))
        #expect(content.emptyStateDescription == TablyError.offline.errorDescription)
    }

    @Test func marksEditsAfterOneMinute() async throws {
        var post = StubContent.post()
        post.publishedAt = now.addingTimeInterval(-3_600)
        post.updatedAt = post.publishedAt?.addingTimeInterval(30)
        let quick = try model(StubContent(result: .success(post)))
        await quick.load()
        #expect(quick.editedText == nil)
        post.updatedAt = post.publishedAt?.addingTimeInterval(600)
        let edited = try model(StubContent(result: .success(post)))
        await edited.load()
        #expect(edited.editedText == String(appLocalized: "Edited"))
    }

    @Test func sharesTheTabNewsAddressOnceLoaded() async throws {
        let content = try model(StubContent(result: .success(StubContent.post())))
        #expect(content.shareURL == nil)
        await content.load()
        #expect(content.emptyStateAction == nil)
        #expect(
            content.shareURL?.absoluteString
                == "https://www.tabnews.com.br/filipe/como-aprendi-swift")
    }

    @Test func describesTheHeader() async throws {
        var post = StubContent.post()
        post.publishedAt = now.addingTimeInterval(-7_200)
        post.sourceURL = URL(string: "https://www.github.com/apple/swift")
        let content = try model(StubContent(result: .success(post)))
        await content.load()
        #expect(content.sourceDomain == "github.com")
        #expect(content.sourceText == String(appLocalized: "Source: \("github.com")"))
        #expect(content.dateText?.contains(" · ") == true)
        #expect(content.statsText == nil)
        #expect(!content.bylineDetails.contains(" · "))
        #expect(
            content.commentsCountText == String(appLocalized: "\(post.commentCount ?? 0) comments"))
        #expect(content.authorSymbol == "f.circle.fill")
        #expect(content.tabcoinsText(on: "1") == String(appLocalized: "\(12) tabcoins"))
        #expect(content.authorProfileTitle == String(appLocalized: "View Profile of \("filipe")"))
    }
}
