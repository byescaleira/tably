import FeatureCore
import Foundation
import Observation
import TablyDomain

@MainActor @Observable
public final class FeedModel {
    public enum Phase: Equatable, Sendable {
        case loading, loaded
        case failed(TablyError)
    }

    public static let orders: [FeedQuery.Order] = [.relevant, .new]
    public static let prefetchDistance = 5
    public static let skippedPagesLimit = 3
    public static let staleInterval: TimeInterval = 600
    static let orderKey = "tably.feed.order"

    public private(set) var publications: [Publication] = []
    public private(set) var phase = Phase.loading
    public private(set) var source = Page<Publication>.Source.network
    public private(set) var nextPage: Int?
    public private(set) var isLoadingMore = false
    public private(set) var moreError: TablyError?
    public private(set) var refreshError: TablyError?
    public var order: FeedQuery.Order {
        didSet {
            guard order != oldValue else { return }
            defaults.set(order.rawValue, forKey: Self.orderKey)
            reset()
        }
    }
    @ObservationIgnored private let repositories: Repositories
    @ObservationIgnored private let defaults: UserDefaults
    @ObservationIgnored private let now: @Sendable () -> Date
    @ObservationIgnored private var loadedAt: Date?
    @ObservationIgnored private var request = 0
    @ObservationIgnored private var isRefreshing = false
    @ObservationIgnored private var loadedGeneration: Int?

    @ObservationIgnored private let library: LibraryState?

    public init(
        repositories: Repositories, library: LibraryState? = nil,
        defaults: UserDefaults = .standard, now: @escaping @Sendable () -> Date = { .now }
    ) {
        self.repositories = repositories
        self.library = library
        self.defaults = defaults
        self.now = now
        let saved = defaults.string(forKey: Self.orderKey).flatMap(FeedQuery.Order.init(rawValue:))
        order = saved.flatMap { Self.orders.contains($0) ? $0 : nil } ?? .relevant
    }

    public var isLoading: Bool { phase == .loading }

    public var mutedCount: Int { library?.mutedCount(publications, in: .feed) ?? 0 }

    public var shownPublications: [Publication] {
        library?.visible(publications, in: .feed) ?? publications
    }

    var currentDate: Date { now() }

    public var failure: TablyError? {
        if case .failed(let error) = phase, publications.isEmpty { error } else { nil }
    }

    public var isEmpty: Bool { phase == .loaded && shownPublications.isEmpty && nextPage == nil }

    public var hasReachedEnd: Bool {
        phase == .loaded && nextPage == nil && !shownPublications.isEmpty
    }

    public var suggestsRecent: Bool { hasReachedEnd && order == .relevant }

    public var footerError: TablyError? { refreshError ?? moreError }

    public func start(generation: Int) async {
        if loadedGeneration == generation, loadedAt != nil {
            await refreshIfStale()
        } else {
            loadedGeneration = generation
            await load()
        }
    }

    public func load() async {
        await loadFirstPage()
        if phase == .loaded, shownPublications.isEmpty, nextPage != nil { await loadMore() }
    }

    private func loadFirstPage() async {
        request += 1
        let current = request
        isLoadingMore = false
        isRefreshing = true
        defer { if current == request { isRefreshing = false } }
        if publications.isEmpty { phase = .loading }
        do {
            let page = try await repositories.publications.feed(FeedQuery(order: order))
            guard current == request else { return }
            publications = Self.unique(page.items)
            nextPage = page.nextPage
            source = page.source
            moreError = nil
            refreshError = nil
            loadedAt = now()
            phase = .loaded
        } catch is CancellationError {
        } catch {
            guard current == request else { return }
            let failure = error as? TablyError ?? .onFetch
            if publications.isEmpty {
                phase = .failed(failure)
            } else {
                refreshError = failure
            }
        }
    }

    public func retry() async {
        if refreshError != nil || publications.isEmpty {
            await load()
        } else {
            await loadMore()
        }
    }

    public func loadMore() async {
        guard phase == .loaded, !isLoadingMore, !isRefreshing, let page = nextPage else {
            return
        }
        let current = request
        isLoadingMore = true
        defer { if current == request { isLoadingMore = false } }
        do {
            var page = page
            for _ in 0..<Self.skippedPagesLimit {
                let next = try await repositories.publications.feed(
                    FeedQuery(order: order).next(page))
                guard current == request else { return }
                let shown = shownPublications.count
                let known = Set(publications.map(\.id))
                publications += Self.unique(next.items.filter { !known.contains($0.id) })
                nextPage = next.nextPage
                moreError = nil
                guard shownPublications.count == shown, let following = nextPage else { break }
                page = following
            }
        } catch is CancellationError {
        } catch {
            guard current == request else { return }
            moreError = error as? TablyError ?? .onFetch
        }
    }

    public func loadMoreIfNeeded(after publication: Publication) async {
        let shown = shownPublications
        guard footerError == nil,
            let index = shown.firstIndex(where: { $0.id == publication.id }),
            index >= shown.count - Self.prefetchDistance
        else { return }
        await loadMore()
    }

    public func refreshIfStale() async {
        guard let loadedAt, now().timeIntervalSince(loadedAt) >= Self.staleInterval else {
            return
        }
        await load()
    }

    public func showRecent() {
        order = .new
    }

    private func reset() {
        request += 1
        publications = []
        nextPage = nil
        source = .network
        moreError = nil
        refreshError = nil
        isLoadingMore = false
        isRefreshing = false
        loadedAt = nil
        phase = .loading
    }

    private static func unique(_ items: [Publication]) -> [Publication] {
        var seen = Set<String>()
        return items.filter { seen.insert($0.id).inserted }
    }
}
