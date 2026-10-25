import FeatureCore
import Foundation
import Observation
import TablyDomain

@MainActor @Observable
public final class HomeModel {
    public enum Phase: Equatable, Sendable {
        case loading, loaded
        case failed(TablyError)
    }

    nonisolated public static let highlightCount = 3
    nonisolated public static let sourcesCount = 3
    public static let highlightWindow: TimeInterval = 86_400
    public static let staleInterval: TimeInterval = 600
    nonisolated public static let placeholders = (0..<highlightCount).map {
        Publication(
            id: "placeholder-\($0)",
            reference: PublicationReference(username: "tabnews", slug: "placeholder-\($0)"))
    }

    public private(set) var publications: [Publication] = []
    public private(set) var phase = Phase.loading
    public internal(set) var continuing: [ReadingRecord] = []
    public internal(set) var trend = BalanceTrend(records: [])
    public internal(set) var votes: [VoteRecord] = []
    public internal(set) var likes: [LikeRecord] = []
    public internal(set) var profile: TasteProfile?
    public internal(set) var knownKeys: Set<String> = []
    public internal(set) var suggestions: [Suggestion] = []
    @ObservationIgnored private let repositories: Repositories
    @ObservationIgnored private let session: SessionModel?
    @ObservationIgnored let library: LibraryState?
    @ObservationIgnored let samplePerson: Person?
    @ObservationIgnored let isProOn: @MainActor () -> Bool
    @ObservationIgnored let defaults: UserDefaults
    @ObservationIgnored private let now: @Sendable () -> Date
    @ObservationIgnored private var loadedAt: Date?
    @ObservationIgnored private var request = 0

    public init(
        repositories: Repositories, session: SessionModel? = nil, library: LibraryState? = nil,
        samplePerson: Person? = nil, isProOn: @escaping @MainActor () -> Bool = { false },
        defaults: UserDefaults = .standard, now: @escaping @Sendable () -> Date = { .now }
    ) {
        self.repositories = repositories
        self.session = session
        self.library = library
        self.samplePerson = samplePerson
        self.isProOn = isProOn
        self.defaults = defaults
        self.now = now
    }

    var currentDate: Date { now() }

    public var isLoading: Bool { phase == .loading }

    public var isSignedIn: Bool { samplePerson != nil || session?.isSignedIn == true }

    public var person: Person? { samplePerson ?? session?.account?.person }

    public var isLoadingBalance: Bool { samplePerson == nil && session?.isLoadingAccount == true }

    public var highlights: [Publication] {
        if isLoading { return Self.placeholders }
        let publications = library?.visible(self.publications, in: .home) ?? self.publications
        let today = publications.filter { publication in
            guard let date = publication.publishedAt else { return false }
            return currentDate.timeIntervalSince(date) < Self.highlightWindow
        }
        return Array((today.isEmpty ? publications : today).prefix(Self.highlightCount))
    }

    public var failure: TablyError? {
        if case .failed(let error) = phase, publications.isEmpty { error } else { nil }
    }

    public var hasNoHighlights: Bool {
        phase == .loaded && highlights.isEmpty
    }

    public func start() async {
        guard let loadedAt else {
            await load()
            return
        }
        guard currentDate.timeIntervalSince(loadedAt) >= Self.staleInterval else { return }
        await refresh()
    }

    public func refresh() async {
        await withTaskGroup { group in
            group.addTask { await self.load() }
            if isSignedIn { group.addTask { await self.session?.loadAccount() } }
        }
    }

    public func load() async {
        request += 1
        let current = request
        if publications.isEmpty { phase = .loading }
        do {
            let page = try await repositories.publications.feed(FeedQuery(order: .relevant))
            guard current == request else { return }
            publications = page.items.filter {
                $0.kind == .content && !$0.isComment && $0.isPublished
            }
            loadedAt = currentDate
            phase = .loaded
            await refreshSuggestions()
        } catch is CancellationError {
        } catch {
            guard current == request else { return }
            phase = .failed(error as? TablyError ?? .onFetch)
        }
    }
}
