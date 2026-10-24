import FeatureCore
import Foundation
import Observation
import TablyDomain

@MainActor @Observable
public final class LibraryModel {
    public typealias Scope = LibraryScope

    public struct Item: Identifiable, Hashable, Sendable {
        public let publication: Publication
        public let date: Date
        public let progress: Double?
        public let direction: VoteDirection?

        public var id: String {
            "\(publication.reference.key)-\(date.timeIntervalSinceReferenceDate)"
        }
    }

    static let scopeKey = "tably.library.scope"

    public var scope: Scope {
        didSet {
            guard scope != oldValue else { return }
            defaults.set(scope.rawValue, forKey: Self.scopeKey)
            items = []
            isLoaded = false
        }
    }
    public private(set) var items: [Item] = []
    public private(set) var isLoaded = false
    public var isConfirmingClear = false
    @ObservationIgnored private let library: LibraryState
    @ObservationIgnored private let session: SessionModel?
    @ObservationIgnored private let defaults: UserDefaults
    @ObservationIgnored private let now: @Sendable () -> Date

    public init(
        library: LibraryState, session: SessionModel? = nil, defaults: UserDefaults = .standard,
        now: @escaping @Sendable () -> Date = { .now }
    ) {
        self.library = library
        self.session = session
        self.defaults = defaults
        self.now = now
        scope = defaults.string(forKey: Self.scopeKey).flatMap(Scope.init(rawValue:)) ?? .liked
    }

    var currentDate: Date { now() }

    public var revision: Int { library.revision }

    public var owner: String? { session?.account?.person.id }

    public var scopes: [Scope] { owner == nil ? [.liked, .read] : Scope.allCases }

    public var shownScope: Scope { scopes.contains(scope) ? scope : .liked }

    public var isEmpty: Bool { isLoaded && items.isEmpty }

    public func load() async {
        let shown = shownScope
        let loaded: [Item]
        switch shown {
        case .liked:
            loaded = await library.likes().map {
                Item(publication: $0.publication, date: $0.likedAt, progress: nil, direction: nil)
            }
        case .read:
            loaded = await library.reads().map {
                Item(
                    publication: $0.publication, date: $0.openedAt, progress: $0.progress,
                    direction: nil)
            }
        case .rated:
            loaded = await library.votes(owner: owner ?? "").map {
                Item(
                    publication: $0.publication, date: $0.votedAt, progress: nil,
                    direction: $0.direction)
            }
        }
        guard shown == shownScope else { return }
        items = loaded.filter { library.isVisible($0.publication.reference) }
        isLoaded = true
    }

    public func remove(_ item: Item) async {
        switch shownScope {
        case .liked: await library.removeLike(item.publication.reference)
        case .read: await library.removeRead(item.publication.reference)
        case .rated:
            await library.removeVotes(of: item.publication.reference, owner: owner ?? "")
        }
        await load()
    }

    public var requestedScope: LibraryScope? { library.requestedScope }

    public func applyRequestedScope() {
        guard let requested = library.requestedScope else { return }
        library.requestedScope = nil
        scope = requested
    }

    public func confirmClear() {
        isConfirmingClear = true
    }

    public func clearReads() async {
        isConfirmingClear = false
        await library.clearReads()
        await load()
    }
}
