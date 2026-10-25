import Foundation
import TablyDomain
import Testing

@testable import TablyData

struct LibraryDatabaseTests {
    private let date = Date(timeIntervalSince1970: 1_792_587_605)

    private func post(_ slug: String) -> Publication {
        var publication = Publication(
            id: slug, reference: PublicationReference(username: "filipe", slug: slug))
        publication.title = "Post \(slug)"
        return publication
    }

    @Test func keepsOneReadPerPostWithTheLatestProgress() async throws {
        let library = try LibraryDatabase.open(inMemory: true)
        await library.saveRead(ReadingRecord(publication: post("a"), openedAt: date, progress: 0.2))
        await library.saveRead(
            ReadingRecord(
                publication: post("a"), openedAt: date.addingTimeInterval(60), progress: 0.5))
        await library.saveRead(
            ReadingRecord(publication: post("b"), openedAt: date.addingTimeInterval(30)))
        let reads = await library.reads()
        #expect(reads.map(\.reference.slug) == ["a", "b"])
        #expect(reads.first?.progress == 0.5)
        #expect(await library.read(post("a").reference)?.publication.title == "Post a")
        await library.removeRead(post("a").reference)
        #expect(await library.reads().map(\.reference.slug) == ["b"])
        await library.clearReads()
        #expect(await library.reads().isEmpty)
    }

    @Test func dropsTheOldestReadsPastTheLimit() async throws {
        let library = try LibraryDatabase.open(inMemory: true)
        for index in 0..<(ReadingProgress.readLimit + 2) {
            await library.saveRead(
                ReadingRecord(
                    publication: post("\(index)"), openedAt: date.addingTimeInterval(Double(index)))
            )
        }
        let reads = await library.reads()
        #expect(reads.count == ReadingProgress.readLimit)
        #expect(reads.last?.reference.slug == "2")
    }

    @Test func likesDoNotRepeat() async throws {
        let library = try LibraryDatabase.open(inMemory: true)
        await library.saveLike(LikeRecord(publication: post("a"), likedAt: date))
        await library.saveLike(
            LikeRecord(publication: post("a"), likedAt: date.addingTimeInterval(9)))
        await library.saveLike(LikeRecord(publication: post("b"), likedAt: date))
        #expect(await library.likes().map(\.reference.slug) == ["a", "b"])
        await library.removeLike(post("a").reference)
        #expect(await library.likes().map(\.reference.slug) == ["b"])
    }

    @Test func votesBelongToTheirAccount() async throws {
        let library = try LibraryDatabase.open(inMemory: true)
        await library.saveVote(
            VoteRecord(publication: post("a"), owner: "1", direction: .up, votedAt: date))
        await library.saveVote(
            VoteRecord(
                publication: post("b"), owner: "1", direction: .down,
                votedAt: date.addingTimeInterval(5)))
        await library.saveVote(
            VoteRecord(publication: post("a"), owner: "2", direction: .up, votedAt: date))
        let mine = await library.votes(owner: "1")
        #expect(mine.map(\.reference.slug) == ["b", "a"])
        #expect(mine.first?.direction == .down)
        await library.removeVotes(of: post("a").reference, owner: "1")
        #expect(await library.votes(owner: "1").map(\.reference.slug) == ["b"])
        #expect(await library.votes(owner: "2").count == 1)
    }

    @Test func balancesKeepOnePerDayForEachAccount() async throws {
        let library = try LibraryDatabase.open(inMemory: true)
        await library.saveBalance(BalanceRecord(owner: "1", day: date, tabcoins: 10, tabcash: 1))
        await library.saveBalance(BalanceRecord(owner: "1", day: date, tabcoins: 12, tabcash: 1))
        await library.saveBalance(
            BalanceRecord(
                owner: "1", day: date.addingTimeInterval(86_400), tabcoins: 15, tabcash: 2))
        await library.saveBalance(BalanceRecord(owner: "2", day: date, tabcoins: 99, tabcash: 0))
        #expect(await library.balances(owner: "1").map(\.tabcoins) == [12, 15])
        #expect(await library.balances(owner: "2").count == 1)
    }

    @Test func balancesKeepNinetyDaysAndReadsKeepTheBestProgress() async throws {
        let library = try LibraryDatabase.open(inMemory: true)
        for day in 0..<(BalanceTrend.keptDays + 3) {
            await library.saveBalance(
                BalanceRecord(
                    owner: "1", day: date.addingTimeInterval(Double(day) * 86_400), tabcoins: day,
                    tabcash: 0))
        }
        let balances = await library.balances(owner: "1")
        #expect(balances.count == BalanceTrend.keptDays)
        #expect(balances.first?.tabcoins == 3)
        _ = await library.recordRead(post("a"), openedAt: date, progress: 0.7)
        let reopened = await library.recordRead(post("a"), openedAt: date, progress: 0.1)
        #expect(reopened.progress == 0.7)
    }

    @Test func keepsHiddenPostsAndBlockedPeople() async throws {
        let database = try LibraryDatabase.open(inMemory: true)
        let publication = Publication(
            id: "a", reference: PublicationReference(username: "ana", slug: "a"))
        await database.saveHidden(HiddenRecord(publication: publication, hiddenAt: .now))
        await database.saveHidden(HiddenRecord(publication: publication, hiddenAt: .now))
        #expect(await database.hidden().map(\.reference) == [publication.reference])
        await database.removeHidden(publication.reference)
        #expect(await database.hidden().isEmpty)
        await database.saveBlock(BlockRecord(username: "Ana", blockedAt: .now))
        await database.saveBlock(BlockRecord(username: "ana", blockedAt: .now))
        #expect(await database.blocks().count == 1)
        await database.removeBlock("ANA")
        #expect(await database.blocks().isEmpty)
    }
}
