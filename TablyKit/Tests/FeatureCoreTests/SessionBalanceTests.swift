import Foundation
import TablyData
import TablyDomain
import Testing

@testable import FeatureCore

@MainActor
struct SessionBalanceTests {
    @Test func loadingTheAccountRecordsTodaysBalance() async throws {
        let store = MemoryLibraryStore()
        var repositories = try TablyDatabase.open(inMemory: true).repositories
        repositories.account = NamedAccount(username: "filipe")
        repositories.library = store
        let now = Date(timeIntervalSince1970: 1_792_587_605)
        let session = SessionModel(repositories: repositories) { now }
        await session.apply(.signedIn)
        let balances = await store.balances(owner: "1")
        #expect(balances.count == 1)
        #expect(balances.first?.day == BalanceTrend.day(of: now))
        await session.loadAccount()
        #expect(await store.balances(owner: "1").count == 1)
    }
}
