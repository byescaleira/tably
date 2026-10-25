import Foundation
import Testing

@testable import TablyDomain

struct BalanceTrendTests {
    private let calendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC") ?? .gmt
        return calendar
    }()
    private let now = Date(timeIntervalSince1970: 1_792_587_605)

    private func record(daysAgo: Int, tabcoins: Int) -> BalanceRecord {
        let today = calendar.startOfDay(for: now)
        return BalanceRecord(
            owner: "1", day: today.addingTimeInterval(Double(-daysAgo) * 86_400),
            tabcoins: tabcoins, tabcash: 0)
    }

    @Test func theWeekChangeComparesWithAWeekAgo() {
        let trend = BalanceTrend(records: [
            record(daysAgo: 10, tabcoins: 80), record(daysAgo: 7, tabcoins: 100),
            record(daysAgo: 3, tabcoins: 104), record(daysAgo: 0, tabcoins: 112),
        ])
        #expect(trend.weekChange(now: now, calendar: calendar) == 12)
    }

    @Test func withoutAWeekOfHistoryItComparesWithTheFirstDay() {
        let trend = BalanceTrend(records: [
            record(daysAgo: 2, tabcoins: 50), record(daysAgo: 0, tabcoins: 47),
        ])
        #expect(trend.weekChange(now: now, calendar: calendar) == -3)
        #expect(
            BalanceTrend(records: [record(daysAgo: 0, tabcoins: 50)]).weekChange(now: now) == nil)
    }

    @Test func barsShowTheLastTwoWeeksOnceThereAreThreeDays() {
        let short = BalanceTrend(records: [
            record(daysAgo: 1, tabcoins: 1), record(daysAgo: 0, tabcoins: 2),
        ])
        #expect(short.bars(now: now, calendar: calendar).isEmpty)
        let trend = BalanceTrend(records: [
            record(daysAgo: 20, tabcoins: 1), record(daysAgo: 13, tabcoins: 2),
            record(daysAgo: 5, tabcoins: 3), record(daysAgo: 0, tabcoins: 4),
        ])
        #expect(trend.bars(now: now, calendar: calendar).map(\.tabcoins) == [2, 3, 4])
    }

    @Test func theMemoryStoreKeepsOneRecordPerDayAndNinetyDays() async {
        let store = MemoryLibraryStore()
        await store.saveBalance(record(daysAgo: 0, tabcoins: 1))
        await store.saveBalance(record(daysAgo: 0, tabcoins: 2))
        #expect(await store.balances(owner: "1").map(\.tabcoins) == [2])
        for day in 1...(BalanceTrend.keptDays + 5) {
            await store.saveBalance(record(daysAgo: day, tabcoins: day))
        }
        #expect(await store.balances(owner: "1").count == BalanceTrend.keptDays)
    }
}
