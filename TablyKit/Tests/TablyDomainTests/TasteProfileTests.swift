import Foundation
import Testing

@testable import TablyDomain

struct TasteProfileTests {
    private let now = Date(timeIntervalSince1970: 1_792_587_605)

    private func post(_ id: String, by author: String, title: String) -> Publication {
        var publication = Publication(
            id: id, reference: PublicationReference(username: author, slug: id))
        publication.title = title
        return publication
    }

    private func like(_ publication: Publication, daysAgo: Double = 0) -> LikeRecord {
        LikeRecord(publication: publication, likedAt: now.addingTimeInterval(-daysAgo * 86_400))
    }

    @Test func needsFiveSignalsBeforeSuggesting() {
        let few = TasteProfile(
            likes: (0..<4).map { like(post("\($0)", by: "ana", title: "Swift \($0)")) },
            reads: [], votes: [], now: now)
        #expect(!few.isReady)
        let enough = TasteProfile(
            likes: (0..<5).map { like(post("\($0)", by: "ana", title: "Swift \($0)")) },
            reads: [], votes: [], now: now)
        #expect(enough.isReady)
        #expect(enough.signals == 5)
    }

    @Test func olderSignalsWeighLessAndARatingDownSubtracts() {
        let fresh = TasteProfile(
            likes: [like(post("a", by: "ana", title: "Swift"))], reads: [], votes: [], now: now)
        let old = TasteProfile(
            likes: [like(post("a", by: "ana", title: "Swift"), daysAgo: 30)], reads: [], votes: [],
            now: now)
        #expect(abs((old.authors["ana"] ?? 0) - (fresh.authors["ana"] ?? 0) / 2) < 0.001)
        let down = TasteProfile(
            likes: [], reads: [],
            votes: [
                VoteRecord(
                    publication: post("b", by: "bruno", title: "Go"), owner: "1", direction: .down,
                    votedAt: now)
            ], now: now)
        #expect((down.authors["bruno"] ?? 0) < 0)
    }

    @Test func ranksTheFeedAndSaysWhy() {
        let likes = (0..<5).map { like(post("l\($0)", by: "ana", title: "Swift concurrency")) }
        let profile = TasteProfile(likes: likes, reads: [], votes: [], now: now)
        let feed = [
            post("x", by: "bruno", title: "Swift macros"),
            post("y", by: "ana", title: "Cooking"),
            post("z", by: "carla", title: "Gardening"),
            post("l0", by: "ana", title: "Swift concurrency"),
        ]
        let ranked = profile.ranked(feed, excluding: [likes[0].reference.key])
        #expect(ranked.map(\.0.id) == ["y", "x"])
        #expect(ranked.first?.1 == .author("ana"))
        #expect(ranked.last?.1 == .topic("swift"))
    }

    @Test func termsLeaveCommonOpeningsOut() {
        let terms = TasteProfile.terms(in: "Como migrei para Swift")
        #expect(terms.contains("swift"))
        #expect(!terms.contains("como"))
        #expect(!TasteProfile.terms(in: "Por que eu uso Rust").contains("por"))
    }

    @Test func aResetIgnoresWhatCameBefore() {
        let likes = (0..<5).map { like(post("\($0)", by: "ana", title: "Swift"), daysAgo: 2) }
        let profile = TasteProfile(
            likes: likes, reads: [], votes: [], now: now, since: now.addingTimeInterval(-86_400))
        #expect(profile.signals == 0)
        #expect(!profile.isReady)
    }
}
