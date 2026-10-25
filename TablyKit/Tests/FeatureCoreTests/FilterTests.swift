import Foundation
import TablyDomain
import Testing

@testable import FeatureCore

@MainActor
struct FilterTests {
    private func post(_ id: String, _ title: String) -> Publication {
        var post = Publication(id: id, reference: PublicationReference(username: "ana", slug: id))
        post.title = title
        return post
    }

    private func library() throws -> LibraryState {
        LibraryState(
            store: MemoryLibraryStore(), filters: MemoryFilterStore(),
            defaults: try #require(UserDefaults(suiteName: UUID().uuidString)))
    }

    @Test func matchesWholeWordsIgnoringCaseAndAccents() {
        let keys: Set<String> = [TextFilter.key("Inteligência Artificial"), TextFilter.key("IA")]
        #expect(TextFilter.matches("O futuro da inteligencia artificial", keys: keys))
        #expect(TextFilter.matches("IA, agentes e você", keys: keys))
        #expect(!TextFilter.matches("Mídia social", keys: keys))
        #expect(!TextFilter.matches("Liana", keys: keys))
    }

    @Test func mutedPostsLeaveOnlyTheChosenPlacesAndOnlyWithPro() async throws {
        let library = try library()
        let posts = [post("1", "Crypto now"), post("2", "Swift 7"), post("3", "Why crypto")]
        await library.mute("crypto")
        #expect(library.visible(posts, in: .feed).count == 3)
        library.filtersEnabled = true
        #expect(library.visible(posts, in: .feed).map(\.id) == ["2"])
        #expect(library.mutedCount(posts, in: .feed) == 2)
        library.setFilter(.feed, isOn: false)
        #expect(library.visible(posts, in: .feed).count == 3)
        #expect(library.visible(posts, in: .home).map(\.id) == ["2"])
    }

    @Test func termsAreUniqueAndUnmuting() async throws {
        let library = try library()
        #expect(await library.mute("Rust"))
        #expect(!(await library.mute(" rust ")))
        #expect(!(await library.mute("   ")))
        #expect(!(await library.mute("a")))
        #expect(library.mutedTerms.map(\.term) == ["Rust"])
        await library.unmute(library.mutedTerms[0])
        #expect(library.mutedTerms.isEmpty)
    }
}
