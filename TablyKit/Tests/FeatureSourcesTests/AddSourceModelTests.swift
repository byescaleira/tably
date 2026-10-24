import FeatureCore
import Foundation
import TablyDomain
import Testing

@testable import FeatureSources

@MainActor
struct AddSourceModelTests {
    private let now = Date(timeIntervalSince1970: 1_792_587_605)

    private func makeModel(isPro: Bool = false) -> (AddSourceModel, MemorySourceReader) {
        let reader = MemorySourceReader()
        let library = SourceLibrary(store: MemorySourceStore(), reader: reader) { [now] in now }
        return (AddSourceModel(library: library, isPro: { isPro }), reader)
    }

    private func feed(_ url: URL) -> SourceFeed {
        SourceFeed(
            title: url.host() ?? "Feed",
            articles: [
                SourceArticle(
                    id: "1", sourceID: Source.id(of: url), sourceTitle: "Feed", title: "One")
            ])
    }

    @Test func submittingAnAddressAddsTheSourceAndClearsTheField() async throws {
        let (model, reader) = makeModel()
        let url = try #require(URL(string: "https://blog.example.com"))
        reader.setFeed(.success(feed(url)), for: url)
        model.address = "blog.example.com"
        #expect(model.canSubmit)
        await model.submit()
        #expect(model.didAdd)
        #expect(model.address.isEmpty)
        #expect(model.library.sources.count == 1)
    }

    @Test func aSiteWithoutAFeedShowsTheError() async {
        let (model, _) = makeModel()
        model.address = "nothing.example.com"
        await model.submit()
        #expect(model.error == .noFeedFound)
        #expect(!model.didAdd)
    }

    @Test func suggestionsAddWithOneTapAndShowAsAdded() async throws {
        let (model, reader) = makeModel()
        let suggestion = try #require(model.suggestions.first)
        reader.setFeed(.success(feed(suggestion.feedURL)), for: suggestion.feedURL)
        await model.add(suggestion)
        #expect(model.isAdded(suggestion))
        #expect(!model.canAdd(suggestion))
    }

    @Test func opmlImportsUpToTheFreeLimit() async throws {
        let (model, reader) = makeModel()
        let urls = try (0..<5).map { try #require(URL(string: "https://s\($0).example.com/feed")) }
        for url in urls { reader.setFeed(.success(feed(url)), for: url) }
        let outlines = urls.map { "<outline type=\"rss\" xmlUrl=\"\($0.absoluteString)\"/>" }
            .joined()
        let opml = "<opml version=\"2.0\"><body>\(outlines)</body></opml>"
        await model.importOPML(Data(opml.utf8))
        #expect(model.library.sources.count == SourceLibrary.freeLimit)
        #expect(model.importResult == model.importText(added: 3, skipped: 2))
        #expect(!model.canAddMore)
    }

    @Test func anOPMLWithoutFeedsIsAnError() async {
        let (model, _) = makeModel(isPro: true)
        await model.importOPML(Data("<opml><body/></opml>".utf8))
        #expect(model.error == .noFeedFound)
    }
}
