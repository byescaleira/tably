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
    public static let highlightWindow: TimeInterval = 86_400
    public static let staleInterval: TimeInterval = 600
    nonisolated public static let placeholders = (0..<highlightCount).map {
        Publication(
            id: "placeholder-\($0)",
            reference: PublicationReference(username: "tabnews", slug: "placeholder-\($0)"))
    }

    public private(set) var publications: [Publication] = []
    public private(set) var phase = Phase.loading
    public private(set) var continuing: [ReadingRecord] = []
    @ObservationIgnored private let repositories: Repositories
    @ObservationIgnored private let session: SessionModel?
    @ObservationIgnored private let library: LibraryState?
    @ObservationIgnored private let now: @Sendable () -> Date
    @ObservationIgnored private var loadedAt: Date?
    @ObservationIgnored private var request = 0

    public init(
        repositories: Repositories, session: SessionModel? = nil, library: LibraryState? = nil,
        now: @escaping @Sendable () -> Date = { .now }
    ) {
        self.repositories = repositories
        self.session = session
        self.library = library
        self.now = now
    }

    var currentDate: Date { now() }

    public var isLoading: Bool { phase == .loading }

    public var isSignedIn: Bool { session?.isSignedIn ?? false }

    public var person: Person? { session?.account?.person }

    public var isLoadingBalance: Bool { session?.isLoadingAccount ?? false }

    public var highlights: [Publication] {
        if isLoading { return Self.placeholders }
        let today = publications.filter { publication in
            guard let date = publication.publishedAt else { return false }
            return currentDate.timeIntervalSince(date) < Self.highlightWindow
        }
        return Array((today.isEmpty ? publications : today).prefix(Self.highlightCount))
    }

    public static let continuingCount = 3

    public var libraryRevision: Int { library?.revision ?? 0 }

    public var shownContinuing: [ReadingRecord] { Array(continuing.prefix(Self.continuingCount)) }

    public func loadContinuing() async {
        continuing = await library?.continuing() ?? []
    }

    public var failure: TablyError? {
        if case .failed(let error) = phase, publications.isEmpty { error } else { nil }
    }

    public func start() async {
        if let loadedAt, currentDate.timeIntervalSince(loadedAt) < Self.staleInterval { return }
        await load()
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
        } catch is CancellationError {
        } catch {
            guard current == request else { return }
            phase = .failed(error as? TablyError ?? .onFetch)
        }
    }
}
