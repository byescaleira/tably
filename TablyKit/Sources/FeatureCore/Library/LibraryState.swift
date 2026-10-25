import Foundation
import Observation
import TablyDomain

public enum LibraryScope: String, CaseIterable, Identifiable, Sendable {
    case saved, liked, read, rated

    public var id: String { rawValue }
}

@MainActor @Observable
public final class LibraryState {
    public static let progressInterval: TimeInterval = 2
    static let filterPlacesOffKey = "tably.filters.placesOff"

    public private(set) var likedKeys: Set<String> = []
    public internal(set) var hiddenKeys: Set<String> = []
    public internal(set) var blockedUsernames: Set<String> = []
    public internal(set) var mutedTerms: [MutedTerm] = []
    public internal(set) var filterPlaces: Set<FilterPlace>
    public var filtersEnabled = false
    public internal(set) var revision = 0
    public private(set) var isReady = false
    public var requestedScope: LibraryScope?
    public var pendingBlock: String?
    @ObservationIgnored private let store: any LibraryStore
    @ObservationIgnored let safety: any SafetyStore
    @ObservationIgnored let filters: any FilterStore
    @ObservationIgnored let defaults: UserDefaults
    @ObservationIgnored private let now: @Sendable () -> Date
    @ObservationIgnored private var isLoaded = false
    @ObservationIgnored private var progressSavedAt: [String: Date] = [:]
    @ObservationIgnored private var knownProgress: [String: Double] = [:]

    public init(
        store: any LibraryStore, safety: any SafetyStore = MemorySafetyStore(),
        filters: any FilterStore = MemoryFilterStore(), defaults: UserDefaults = .standard,
        now: @escaping @Sendable () -> Date = { .now }
    ) {
        self.store = store
        self.safety = safety
        self.filters = filters
        self.defaults = defaults
        let off = Set(
            (defaults.stringArray(forKey: Self.filterPlacesOffKey) ?? []).compactMap(
                FilterPlace.init(rawValue:)))
        filterPlaces = Set(FilterPlace.allCases).subtracting(off)
        self.now = now
    }

    public func load() async {
        guard !isLoaded else { return }
        isLoaded = true
        likedKeys.formUnion(await store.likes().map(\.reference.key))
        await loadSafety()
        isReady = true
    }

    var currentDate: Date { now() }

    public func isLiked(_ reference: PublicationReference) -> Bool {
        likedKeys.contains(reference.key)
    }

    public func toggleLike(_ publication: Publication) async {
        let reference = publication.reference
        if isLiked(reference) {
            likedKeys.remove(reference.key)
            await store.removeLike(reference)
        } else {
            likedKeys.insert(reference.key)
            await store.saveLike(LikeRecord(publication: publication, likedAt: now()))
        }
        revision += 1
    }

    public func recordOpen(_ publication: Publication) async -> Double? {
        guard !publication.isComment else { return nil }
        let record = await store.recordRead(publication, openedAt: now(), progress: 0)
        knownProgress[publication.reference.key] = record.progress
        revision += 1
        return ReadingProgress.isInProgress(record.progress) ? record.progress : nil
    }

    public func recordProgress(
        _ progress: Double, of publication: Publication, force: Bool = false
    ) async {
        guard !publication.isComment else { return }
        let key = publication.reference.key
        if !force, let last = progressSavedAt[key],
            now().timeIntervalSince(last) < Self.progressInterval
        {
            return
        }
        progressSavedAt[key] = now()
        let before = knownProgress[key] ?? 0
        guard progress > before else { return }
        let record = await store.recordRead(publication, openedAt: nil, progress: progress)
        knownProgress[key] = record.progress
        if ReadingProgress.isInProgress(before) != ReadingProgress.isInProgress(record.progress)
            || before < ReadingProgress.started
        {
            revision += 1
        }
    }

    public func recordVote(
        _ direction: VoteDirection, on publication: Publication, owner: String
    ) async {
        await store.saveVote(
            VoteRecord(publication: publication, owner: owner, direction: direction, votedAt: now())
        )
        revision += 1
    }

    public func continuing() async -> [ReadingRecord] {
        ReadingProgress.continuing(await store.reads(), now: now())
    }

    public func reads() async -> [ReadingRecord] { await store.reads() }

    public func balances(owner: String) async -> [BalanceRecord] {
        await store.balances(owner: owner)
    }

    public func likes() async -> [LikeRecord] { await store.likes() }

    public func votes(owner: String) async -> [VoteRecord] { await store.votes(owner: owner) }

    public func removeLike(_ reference: PublicationReference) async {
        likedKeys.remove(reference.key)
        await store.removeLike(reference)
        revision += 1
    }

    public func removeRead(_ reference: PublicationReference) async {
        knownProgress[reference.key] = nil
        await store.removeRead(reference)
        revision += 1
    }

    public func clearReads() async {
        knownProgress = [:]
        await store.clearReads()
        revision += 1
    }

    public func removeVotes(of reference: PublicationReference, owner: String) async {
        await store.removeVotes(of: reference, owner: owner)
        revision += 1
    }
}
