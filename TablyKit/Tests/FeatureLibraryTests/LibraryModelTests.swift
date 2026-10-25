import FeatureCore
import Foundation
import TablyData
import TablyDomain
import Testing

@testable import FeatureLibrary

@MainActor
struct LibraryModelTests {
    private let now = Date(timeIntervalSince1970: 1_792_587_605)

    private func post(_ slug: String) -> Publication {
        var publication = Publication(
            id: slug, reference: PublicationReference(username: "filipe", slug: slug))
        publication.title = "Post \(slug)"
        return publication
    }

    private func defaults() throws -> UserDefaults {
        try #require(UserDefaults(suiteName: "library-\(UUID().uuidString)"))
    }

    private func model(
        _ store: MemoryLibraryStore, defaults: UserDefaults
    ) -> (LibraryModel, LibraryState) {
        let state = LibraryState(store: store) { [now] in now }
        return (LibraryModel(library: state, defaults: defaults) { [now] in now }, state)
    }

    @Test func showsTheLikedPostsWithWhenTheyWereLiked() async throws {
        let store = MemoryLibraryStore()
        await store.saveLike(
            LikeRecord(publication: post("a"), likedAt: now.addingTimeInterval(-60)))
        let (library, _) = model(store, defaults: try defaults())
        #expect(library.scope == .liked)
        await library.load()
        #expect(library.items.map(\.publication.reference.slug) == ["a"])
        let summary = library.summary(of: library.items[0])
        #expect(summary.byline.contains(summary.activity ?? "-"))
        #expect(summary.progress == nil)
    }

    @Test func readPostsCarryTheirProgressAndCanBeCleared() async throws {
        let store = MemoryLibraryStore()
        await store.saveRead(ReadingRecord(publication: post("a"), openedAt: now, progress: 0.4))
        let defaults = try defaults()
        let (library, _) = model(store, defaults: defaults)
        library.scope = .read
        #expect(defaults.string(forKey: LibraryModel.scopeKey) == "read")
        await library.load()
        #expect(library.summary(of: library.items[0]).progress == 0.4)
        library.confirmClear()
        #expect(library.isConfirmingClear)
        await library.clearReads()
        #expect(!library.isConfirmingClear)
        #expect(library.isEmpty)
    }

    @Test func removingALikedPostUnlikesIt() async throws {
        let store = MemoryLibraryStore()
        let (library, state) = model(store, defaults: try defaults())
        await state.toggleLike(post("a"))
        await library.load()
        await library.remove(library.items[0])
        #expect(!state.isLiked(post("a").reference))
        #expect(library.isEmpty)
    }

    @Test func ratedNeedsAnAccount() async throws {
        let defaults = try defaults()
        defaults.set("rated", forKey: LibraryModel.scopeKey)
        let (library, _) = model(MemoryLibraryStore(), defaults: defaults)
        #expect(library.scopes == [.liked, .read])
        #expect(library.shownScope == .liked)
        await library.load()
        #expect(library.emptyTitle == String(appLocalized: "Posts you like stay here"))
    }

    @Test func aScopeAskedFromHomeOpensIt() async throws {
        let (library, state) = model(MemoryLibraryStore(), defaults: try defaults())
        state.requestedScope = .read
        library.applyRequestedScope()
        #expect(library.scope == .read)
        #expect(state.requestedScope == nil)
    }
}
