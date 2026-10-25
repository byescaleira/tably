import FeatureCore
import Foundation
import Observation
import TablyDomain

@MainActor @Observable
public final class SafetyListModel {
    public enum Kind: Sendable {
        case hidden, blocked
    }

    public let kind: Kind
    public private(set) var hidden: [HiddenRecord] = []
    public private(set) var blocked: [BlockRecord] = []
    public private(set) var isLoaded = false
    @ObservationIgnored private let library: LibraryState
    @ObservationIgnored private let now: @Sendable () -> Date

    public init(
        kind: Kind, library: LibraryState, now: @escaping @Sendable () -> Date = { .now }
    ) {
        self.kind = kind
        self.library = library
        self.now = now
    }

    public var isEmpty: Bool {
        isLoaded && (kind == .hidden ? hidden.isEmpty : blocked.isEmpty)
    }

    public func load() async {
        switch kind {
        case .hidden: hidden = await library.hiddenRecords()
        case .blocked: blocked = await library.blockRecords()
        }
        isLoaded = true
    }

    public func showAgain(_ record: HiddenRecord) async {
        hidden.removeAll { $0.reference == record.reference }
        await library.showAgain(record.reference)
    }

    public func unblock(_ record: BlockRecord) async {
        blocked.removeAll { $0.username == record.username }
        await library.unblock(record.username)
    }

    public var title: String {
        switch kind {
        case .hidden: String(appLocalized: "Hidden Posts")
        case .blocked: String(appLocalized: "Blocked People")
        }
    }

    public var emptyTitle: String {
        switch kind {
        case .hidden: String(appLocalized: "No hidden posts")
        case .blocked: String(appLocalized: "No blocked people")
        }
    }

    public var footer: String {
        String(
            appLocalized:
                "This only changes what Tably shows on your devices. TabNews isn't notified.")
    }

    public var showAgainTitle: String { String(appLocalized: "Show Again") }

    public var unblockTitle: String { String(appLocalized: "Unblock") }

    public func summary(of record: HiddenRecord) -> PublicationSummary {
        PublicationSummary(
            record.publication, now: now(),
            activity: String(appLocalized: "Hidden \(age(of: record.hiddenAt))"))
    }

    public func handle(of record: BlockRecord) -> String { "@\(record.username)" }

    public func detail(of record: BlockRecord) -> String {
        String(appLocalized: "Blocked \(age(of: record.blockedAt))")
    }

    public func symbol(of record: BlockRecord) -> String {
        InitialSymbol.of(record.username, fallback: "person.crop.circle.fill")
    }

    private func age(of date: Date) -> String {
        PublicationSummary.age(of: date, now: now()) ?? ""
    }
}
