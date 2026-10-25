import Foundation
import SwiftData
import TablyDomain

@ModelActor
actor LibraryDatabase: LibraryStore {
    static func open(inMemory: Bool, syncs: Bool = false) throws -> LibraryDatabase {
        let schema = Schema([
            ReadEntity.self, LikeEntity.self, VoteEntity.self, BalanceEntity.self, VoiceEntity.self,
            HiddenEntity.self, BlockEntity.self, SourceEntity.self, SavedEntity.self,
            MutedEntity.self,
        ])
        if syncs, !inMemory {
            let cloud = ModelConfiguration(
                "TablyLibrary", schema: schema,
                cloudKitDatabase: .private(TablyDatabase.cloudContainer))
            if let container = try? ModelContainer(for: schema, configurations: cloud) {
                return LibraryDatabase(modelContainer: container)
            }
        }
        let configuration = ModelConfiguration(
            "TablyLibrary", schema: schema, isStoredInMemoryOnly: inMemory,
            cloudKitDatabase: .none)
        return LibraryDatabase(
            modelContainer: try ModelContainer(for: schema, configurations: configuration))
    }

    func reads() async -> [ReadingRecord] {
        let descriptor = FetchDescriptor<ReadEntity>(
            sortBy: [SortDescriptor(\.openedAt, order: .reverse)])
        let entities = Self.newestPerKey((try? modelContext.fetch(descriptor)) ?? [], key: \.key)
        return entities.compactMap(Self.record)
    }

    func recordRead(_ publication: Publication, openedAt: Date?, progress: Double) async
        -> ReadingRecord
    {
        let existing = await read(publication.reference)
        let record = ReadingRecord(
            publication: publication, openedAt: openedAt ?? existing?.openedAt ?? .now,
            progress: max(progress, existing?.progress ?? 0))
        await saveRead(record)
        return record
    }

    func read(_ reference: PublicationReference) async -> ReadingRecord? {
        readEntity(reference.key).flatMap(Self.record)
    }

    func saveRead(_ record: ReadingRecord) async {
        guard let payload = Self.encode(record.publication) else { return }
        if let entity = readEntity(record.reference.key) {
            entity.payload = payload
            entity.openedAt = record.openedAt
            entity.progress = record.progress
        } else {
            modelContext.insert(
                ReadEntity(
                    key: record.reference.key, payload: payload, openedAt: record.openedAt,
                    progress: record.progress))
        }
        try? modelContext.save()
        let total = (try? modelContext.fetchCount(FetchDescriptor<ReadEntity>())) ?? 0
        guard total > ReadingProgress.readLimit else { return }
        var oldest = FetchDescriptor<ReadEntity>(sortBy: [SortDescriptor(\.openedAt)])
        oldest.fetchLimit = total - ReadingProgress.readLimit
        for entity in (try? modelContext.fetch(oldest)) ?? [] { modelContext.delete(entity) }
        try? modelContext.save()
    }

    func removeRead(_ reference: PublicationReference) async {
        let key = reference.key
        try? modelContext.delete(model: ReadEntity.self, where: #Predicate { $0.key == key })
        try? modelContext.save()
    }

    func clearReads() async {
        try? modelContext.delete(model: ReadEntity.self)
        try? modelContext.save()
    }

    func likes() async -> [LikeRecord] {
        let descriptor = FetchDescriptor<LikeEntity>(
            sortBy: [SortDescriptor(\.likedAt, order: .reverse)])
        let entities = Self.newestPerKey((try? modelContext.fetch(descriptor)) ?? [], key: \.key)
        return entities.compactMap { entity in
            Self.decode(entity.payload).map { LikeRecord(publication: $0, likedAt: entity.likedAt) }
        }
    }

    func saveLike(_ record: LikeRecord) async {
        guard let payload = Self.encode(record.publication) else { return }
        let key = record.reference.key
        let descriptor = FetchDescriptor<LikeEntity>(predicate: #Predicate { $0.key == key })
        let found = (try? modelContext.fetch(descriptor)) ?? []
        for extra in found.dropFirst() { modelContext.delete(extra) }
        if let entity = found.first {
            entity.payload = payload
            entity.likedAt = record.likedAt
        } else {
            modelContext.insert(LikeEntity(key: key, payload: payload, likedAt: record.likedAt))
        }
        try? modelContext.save()
    }

    func removeLike(_ reference: PublicationReference) async {
        let key = reference.key
        try? modelContext.delete(model: LikeEntity.self, where: #Predicate { $0.key == key })
        try? modelContext.save()
    }

    func votes(owner: String) async -> [VoteRecord] {
        let descriptor = FetchDescriptor<VoteEntity>(
            predicate: #Predicate { $0.owner == owner },
            sortBy: [SortDescriptor(\.votedAt, order: .reverse)])
        return ((try? modelContext.fetch(descriptor)) ?? []).compactMap { entity in
            guard let publication = Self.decode(entity.payload),
                let direction = VoteDirection(rawValue: entity.direction)
            else { return nil }
            return VoteRecord(
                publication: publication, owner: entity.owner, direction: direction,
                votedAt: entity.votedAt)
        }
    }

    func saveVote(_ record: VoteRecord) async {
        guard let payload = Self.encode(record.publication) else { return }
        modelContext.insert(
            VoteEntity(
                key: record.reference.key, owner: record.owner,
                direction: record.direction.rawValue, payload: payload, votedAt: record.votedAt))
        try? modelContext.save()
    }

    func removeVotes(of reference: PublicationReference, owner: String) async {
        let key = reference.key
        try? modelContext.delete(
            model: VoteEntity.self, where: #Predicate { $0.key == key && $0.owner == owner })
        try? modelContext.save()
    }

    func balances(owner: String) async -> [BalanceRecord] {
        let descriptor = FetchDescriptor<BalanceEntity>(
            predicate: #Predicate { $0.owner == owner }, sortBy: [SortDescriptor(\.day)])
        var seen: [Date: BalanceRecord] = [:]
        for entity in (try? modelContext.fetch(descriptor)) ?? [] {
            seen[entity.day] = BalanceRecord(
                owner: entity.owner, day: entity.day, tabcoins: entity.tabcoins,
                tabcash: entity.tabcash)
        }
        return seen.values.sorted { $0.day < $1.day }
    }

    func saveBalance(_ record: BalanceRecord) async {
        let owner = record.owner
        let day = record.day
        let descriptor = FetchDescriptor<BalanceEntity>(
            predicate: #Predicate { $0.owner == owner && $0.day == day })
        let found = (try? modelContext.fetch(descriptor)) ?? []
        for extra in found.dropFirst() { modelContext.delete(extra) }
        if let entity = found.first {
            entity.tabcoins = record.tabcoins
            entity.tabcash = record.tabcash
        } else {
            modelContext.insert(
                BalanceEntity(
                    owner: owner, day: day, tabcoins: record.tabcoins, tabcash: record.tabcash))
        }
        try? modelContext.save()
        let mine = FetchDescriptor<BalanceEntity>(predicate: #Predicate { $0.owner == owner })
        let total = (try? modelContext.fetchCount(mine)) ?? 0
        guard total > BalanceTrend.keptDays else { return }
        var oldest = FetchDescriptor<BalanceEntity>(
            predicate: #Predicate { $0.owner == owner }, sortBy: [SortDescriptor(\.day)])
        oldest.fetchLimit = total - BalanceTrend.keptDays
        for entity in (try? modelContext.fetch(oldest)) ?? [] { modelContext.delete(entity) }
        try? modelContext.save()
    }

    private func readEntity(_ key: String) -> ReadEntity? {
        let descriptor = FetchDescriptor<ReadEntity>(
            predicate: #Predicate { $0.key == key },
            sortBy: [SortDescriptor(\.openedAt, order: .reverse)])
        let found = (try? modelContext.fetch(descriptor)) ?? []
        for extra in found.dropFirst() { modelContext.delete(extra) }
        return found.first
    }

    static func newestPerKey<Entity>(
        _ entities: [Entity], key: KeyPath<Entity, String>
    ) -> [Entity] {
        var seen: Set<String> = []
        return entities.filter { seen.insert($0[keyPath: key]).inserted }
    }

    private static func record(_ entity: ReadEntity) -> ReadingRecord? {
        decode(entity.payload).map {
            ReadingRecord(publication: $0, openedAt: entity.openedAt, progress: entity.progress)
        }
    }

    static func encode(_ publication: Publication) -> Data? {
        try? JSONEncoder().encode(publication)
    }

    static func decode(_ payload: Data) -> Publication? {
        try? JSONDecoder().decode(Publication.self, from: payload)
    }
}
