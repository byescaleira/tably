import Foundation
import TablyDomain
import Testing

@testable import FeatureCore

@MainActor
struct LibrarySafetyTests {
    private func post(_ slug: String, by author: String = "filipe") -> Publication {
        Publication(id: slug, reference: PublicationReference(username: author, slug: slug))
    }

    @Test func hiddenPostsLeaveTheListsAndComeBack() async {
        let safety = MemorySafetyStore()
        let library = LibraryState(store: MemoryLibraryStore(), safety: safety)
        let first = post("a")
        await library.hide(first)
        #expect(!library.isVisible(first.reference))
        #expect(library.visible([first, post("b")]).map(\.id) == ["b"])
        #expect(await library.hiddenRecords().map(\.reference) == [first.reference])
        await library.showAgain(first.reference)
        #expect(library.isVisible(first.reference))
        #expect(await safety.hidden().isEmpty)
    }

    @Test func blockingAsksFirstAndHidesEveryPostOfThePerson() async {
        let safety = MemorySafetyStore()
        let library = LibraryState(store: MemoryLibraryStore(), safety: safety)
        library.askToBlock("Ana")
        #expect(library.isConfirmingBlock)
        #expect(library.blockGuideTitle == "Block @Ana?")
        await library.blockConfirmed()
        #expect(!library.isConfirmingBlock)
        #expect(library.isBlocked("ana"))
        #expect(library.visible([post("a", by: "ana"), post("b")]).map(\.id) == ["b"])
        let reopened = LibraryState(store: MemoryLibraryStore(), safety: safety)
        await reopened.load()
        #expect(reopened.isBlocked("Ana"))
        await reopened.unblock("Ana")
        #expect(!reopened.isBlocked("Ana"))
        #expect(await safety.blocks().isEmpty)
    }

    @Test func cancellingTheGuideBlocksNobody() async {
        let library = LibraryState(store: MemoryLibraryStore())
        library.askToBlock("ana")
        library.isConfirmingBlock = false
        await library.blockConfirmed()
        #expect(!library.isBlocked("ana"))
    }
}
