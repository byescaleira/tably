import Foundation

public struct BalanceRecord: Hashable, Sendable, Codable {
    public var owner: String
    public var day: Date
    public var tabcoins: Int
    public var tabcash: Int

    public init(owner: String, day: Date, tabcoins: Int, tabcash: Int) {
        self.owner = owner
        self.day = day
        self.tabcoins = tabcoins
        self.tabcash = tabcash
    }
}

public struct BalanceTrend: Hashable, Sendable {
    public struct Bar: Hashable, Sendable, Identifiable {
        public let day: Date
        public let tabcoins: Int

        public var id: Date { day }
    }

    public static let keptDays = 90
    public static let chartDays = 14
    public static let weekDays = 7
    public static let minimumForChange = 2
    public static let minimumForChart = 3

    public let records: [BalanceRecord]

    public init(records: [BalanceRecord]) {
        self.records = records.sorted { $0.day < $1.day }
    }

    public static func day(of date: Date, calendar: Calendar = .current) -> Date {
        calendar.startOfDay(for: date)
    }

    public func weekChange(now: Date, calendar: Calendar = .current) -> Int? {
        guard records.count >= Self.minimumForChange, let latest = records.last,
            let start = calendar.date(
                byAdding: .day, value: -Self.weekDays, to: Self.day(of: now, calendar: calendar))
        else { return nil }
        let base = records.last { $0.day <= start } ?? records.first
        guard let base, base.day < latest.day else { return nil }
        return latest.tabcoins - base.tabcoins
    }

    public func bars(now: Date, calendar: Calendar = .current) -> [Bar] {
        guard records.count >= Self.minimumForChart,
            let start = calendar.date(
                byAdding: .day, value: -(Self.chartDays - 1),
                to: Self.day(of: now, calendar: calendar))
        else { return [] }
        let recent = records.filter { $0.day >= start }
        guard recent.count >= Self.minimumForChart else { return [] }
        return recent.map { Bar(day: $0.day, tabcoins: $0.tabcoins) }
    }
}
