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
    public var scope = FeedQuery.Scope.posts {
        didSet {
            guard scope != oldValue else { return }
            request += 1
            publications = []
            nextPage = nil
            moreError = nil
            listPhase = .loading
        }
    }
    @ObservationIgnored private let repositories: Repositories
    @ObservationIgnored private let now: @Sendable () -> Date
    @ObservationIgnored private var request = 0

    public init(
        username: String, repositories: Repositories,
        now: @escaping @Sendable () -> Date = { .now }
    ) {
        self.username = username
        self.repositories = repositories
        self.now = now
    }

    var currentDate: Date { now() }

    public var isLoading: Bool { phase == .loading }

    public var isUnavailable: Bool { phase == .failed(.missingRecord) }

    public var failure: TablyError? {
        if case .failed(let error) = phase, error != .missingRecord { error } else { nil }
    }

    public var emptyStateAction: EmptyStateAction? {
        guard isUnavailable || failure != nil else { return nil }
        return isUnavailable ? .back : .retry
    }

    public func start() async {
        if phase != .loaded { await load() }
        await loadPublications()
    }

    public func reload() async {
        await load()
        await loadPublications()
    }

    public func load() async {
        if person == nil { phase = .loading }
        do {
            let loaded = try await repositories.people.person(username: username)
            let text = loaded.bio
            let parsed = await Task.detached(priority: .userInitiated) {
                MarkdownParser.parse(text)
            }.value
            person = loaded
            bio = parsed
            phase = .loaded
        } catch is CancellationError {
        } catch {
            phase = .failed(error as? TablyError ?? .onFetch)
        }
    }

    public func loadPublications() async {
        guard phase == .loaded else { return }
        request += 1
        let current = request
        do {
            let page = try await repositories.publications.contents(of: username, query)
            guard current == request else { return }
            publications = Self.unique(page.items)
            nextPage = page.nextPage
            moreError = nil
            listPhase = .loaded
        } catch is CancellationError {
        } catch {
            guard current == request else { return }
            listPhase = .failed(error as? TablyError ?? .onFetch)
        }
    }

    public func loadMoreIfNeeded(after publication: Publication) async {
        guard moreError == nil,
            let index = publications.firstIndex(where: { $0.id == publication.id }),
            index >= publications.count - FeedModel.prefetchDistance
        else { return }
        await loadMore()
    }

    public func loadMore() async {
        guard listPhase == .loaded, !isLoadingMore, let page = nextPage else { return }
        let current = request
        isLoadingMore = true
        defer { if current == request { isLoadingMore = false } }
        do {
            let next = try await repositories.publications.contents(of: username, query.next(page))
            guard current == request else { return }
            let known = Set(publications.map(\.id))
            publications += Self.unique(next.items.filter { !known.contains($0.id) })
            nextPage = next.nextPage
            moreError = nil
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
