import FeatureCore
import Foundation
import Observation
import TablyDomain
import TablyMarkdown

@MainActor @Observable
public final class PersonModel {
    public enum Phase: Equatable, Sendable {
        case loading, loaded
        case failed(TablyError)
    }

    public enum EmptyStateAction: Equatable, Sendable {
        case retry, back
    }

    public static let scopes: [FeedQuery.Scope] = [.posts, .comments]

    public let username: String
    public private(set) var person: Person?
    public private(set) var bio: MarkdownDocument?
    public private(set) var phase = Phase.loading
    public private(set) var publications: [Publication] = []
    public private(set) var listPhase = Phase.loading
    public private(set) var nextPage: Int?
    public private(set) var isLoadingMore = false
    public private(set) var moreError: TablyError?
    public private(set) var refreshError: TablyError?
    public var scope = FeedQuery.Scope.posts {
        didSet {
            guard scope != oldValue else { return }
            request += 1
            publications = []
            nextPage = nil
            moreError = nil
            refreshError = nil
            isLoadingMore = false
            isRefreshing = false
            listPhase = .loading
        }
    }
    @ObservationIgnored private let repositories: Repositories
    @ObservationIgnored private let now: @Sendable () -> Date
    @ObservationIgnored private var request = 0
    @ObservationIgnored private var personRequest = 0
    @ObservationIgnored private var isRefreshing = false

    public let isPlaceholder: Bool

    public let isOwnProfile: Bool

    @ObservationIgnored let library: LibraryState?

    public init(
        username: String, repositories: Repositories, library: LibraryState? = nil,
        isPlaceholder: Bool = false, isOwnProfile: Bool = false,
        now: @escaping @Sendable () -> Date = { .now }
    ) {
        self.username = username
        self.repositories = repositories
        self.library = library
        self.isPlaceholder = isPlaceholder
        self.isOwnProfile = isOwnProfile
        self.now = now
    }

    var currentDate: Date { now() }

    public var isLoading: Bool { phase == .loading }

    public var shownPublications: [Publication] {
        library?.visible(publications) ?? publications
    }

    public var isBlocked: Bool { library?.isBlocked(username) ?? false }

    public var canBlock: Bool { library != nil && !isOwnProfile && !isPlaceholder }

    public func block() {
        library?.askToBlock(username)
    }

    public func unblock() async {
        await library?.unblock(username)
    }

    public var blockTitle: String { String(appLocalized: "Block @\(username)") }

    public var unblockTitle: String { String(appLocalized: "Unblock") }

    public var moreTitle: String { String(appLocalized: "More") }

    public var blockedListText: String {
        String(appLocalized: "You blocked @\(username). Their posts stay hidden in Tably.")
    }

    public var isUnavailable: Bool { phase == .failed(.missingRecord) }

    public var failure: TablyError? {
        if case .failed(let error) = phase, error != .missingRecord { error } else { nil }
    }

    public var emptyStateAction: EmptyStateAction? {
        guard isUnavailable || failure != nil else { return nil }
        return isUnavailable ? .back : .retry
    }

    public var footerError: TablyError? { refreshError ?? moreError }

    public func start() async {
        guard !isPlaceholder else { return }
        if phase != .loaded { await load() }
        if listPhase != .loaded { await loadPublications() }
    }

    public func reload() async {
        guard !isPlaceholder else { return }
        refreshError = nil
        await load()
        await loadPublications()
    }

    public func retry() async {
        if refreshError != nil {
            await reload()
        } else {
            await loadMore()
        }
    }

    public func load() async {
        personRequest += 1
        let current = personRequest
        if person == nil { phase = .loading }
        do {
            let loaded = try await repositories.people.person(username: username)
            let text = loaded.bio
            let parsed = await Task.detached(priority: .userInitiated) {
                MarkdownParser.parse(text)
            }.value
            try Task.checkCancellation()
            guard current == personRequest else { return }
            person = loaded
            bio = parsed
            phase = .loaded
        } catch is CancellationError {
        } catch {
            guard current == personRequest else { return }
            let failure = error as? TablyError ?? .onFetch
            if person == nil { phase = .failed(failure) } else { refreshError = failure }
        }
    }

    public func loadPublications() async {
        await loadFirstPage()
        if listPhase == .loaded, !isBlocked, shownPublications.isEmpty, nextPage != nil {
            await loadMore()
        }
    }

    private func loadFirstPage() async {
        guard phase == .loaded else { return }
        request += 1
        let current = request
        isLoadingMore = false
        isRefreshing = true
        defer { if current == request { isRefreshing = false } }
        if publications.isEmpty { listPhase = .loading }
        do {
            let page = try await repositories.publications.contents(of: username, query)
            guard current == request else { return }
            publications = Self.unique(page.items)
            nextPage = page.nextPage
            moreError = nil
            refreshError = nil
            listPhase = .loaded
        } catch is CancellationError {
        } catch {
            guard current == request else { return }
            let failure = error as? TablyError ?? .onFetch
            if publications.isEmpty { listPhase = .failed(failure) } else { refreshError = failure }
        }
    }

    public func loadMoreIfNeeded(after publication: Publication) async {
        let shown = shownPublications
        guard footerError == nil,
            let index = shown.firstIndex(where: { $0.id == publication.id }),
            index >= shown.count - FeedModel.prefetchDistance
        else { return }
        await loadMore()
    }

    public func loadMore() async {
        guard listPhase == .loaded, !isLoadingMore, !isRefreshing, let page = nextPage else {
            return
        }
        let current = request
        isLoadingMore = true
        defer { if current == request { isLoadingMore = false } }
        do {
            var page = page
            for _ in 0..<FeedModel.skippedPagesLimit {
                let next = try await repositories.publications.contents(
                    of: username, query.next(page))
                guard current == request else { return }
                let shown = shownPublications.count
                let known = Set(publications.map(\.id))
                publications += Self.unique(next.items.filter { !known.contains($0.id) })
                nextPage = next.nextPage
                moreError = nil
                guard !isBlocked, shownPublications.count == shown, let following = nextPage
                else { break }
                page = following
            }
        } catch is CancellationError {
        } catch {
            guard current == request else { return }
            moreError = error as? TablyError ?? .onFetch
        }
    }

    private var query: FeedQuery { FeedQuery(order: .new, scope: scope) }

    private static func unique(_ items: [Publication]) -> [Publication] {
        var seen = Set<String>()
        return items.filter { seen.insert($0.id).inserted }.map(PublicationSummary.titled)
    }
}
