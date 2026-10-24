import FeatureCore
import Foundation
import TablyDomain
import Testing

@testable import FeatureSettings

@MainActor
struct SafetyListModelTests {
    private let library = LibraryState(store: MemoryLibraryStore())

    private func post(_ slug: String) -> Publication {
        var publication = Publication(
            id: slug, reference: PublicationReference(username: "ana", slug: slug))
        publication.title = "Post \(slug)"
        return publication
    }

    @Test func hiddenPostsListAndShowAgain() async {
        await library.hide(post("a"))
        let model = SafetyListModel(kind: .hidden, library: library)
        #expect(!model.isEmpty)
        await model.load()
        #expect(model.hidden.map(\.reference.slug) == ["a"])
        #expect(model.summary(of: model.hidden[0]).title == "Post a")
        await model.showAgain(model.hidden[0])
        #expect(model.isEmpty)
        #expect(library.isVisible(post("a").reference))
    }

    @Test func blockedPeopleListAndUnblock() async {
        library.askToBlock("ana")
        await library.blockConfirmed()
        let model = SafetyListModel(kind: .blocked, library: library)
        await model.load()
        #expect(model.title == "Blocked People")
        #expect(model.handle(of: model.blocked[0]) == "@ana")
        #expect(model.symbol(of: model.blocked[0]) == "a.circle.fill")
        await model.unblock(model.blocked[0])
        #expect(model.isEmpty)
        #expect(!library.isBlocked("ana"))
    }
}
