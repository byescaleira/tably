import Foundation
import SwiftData
import TablyDomain

@ModelActor
actor CacheStore {
    enum ListKind: String, CaseIterable, Sendable {
        case page, comments, source, topics

        var limit: Int {
            switch self {
            case .page: 50
            case .comments: 100
            case .source: 60
            case .topics: 3
            }
        }
    }

    static let publicationLimit = 500

    static func open(inMemory: Bool, url: URL? = nil) throws -> CacheStore {
        let schema = Schema([CachedPublicationEntity.self, CachedListEntity.self])
        let configuration =
            if let url {
                ModelConfiguration(schema: schema, url: url, cloudKitDatabase: .none)
            } else {
                ModelConfiguration(
                    "TablyCache", schema: schema, isStoredInMemoryOnly: inMemory,
                    cloudKitDatabase: .none)
            }
        if let container = try? ModelContainer(for: schema, configurations: configuration) {
            return CacheStore(modelContainer: container)
        }
        removeFiles(at: configuration.url)
        if let container = try? ModelContainer(for: schema, configurations: configuration) {
            return CacheStore(modelContainer: container)
        }
        let memory = ModelConfiguration(
            "TablyCacheFallback", schema: schema, isStoredInMemoryOnly: true,
            cloudKitDatabase: .none)
        return CacheStore(modelContainer: try ModelContainer(for: schema, configurations: memory))
    }

    func publication(_ key: String) -> (Data, Date)? {
        let descriptor = FetchDescriptor<CachedPublicationEntity>(
            predicate: #Predicate { $0.key == key })
        return (try? modelContext.fetch(descriptor).first).map { ($0.payload, $0.cachedAt) }
    }

    func list(_ key: String) -> (Data, Date)? {
        let descriptor = FetchDescriptor<CachedListEntity>(predicate: #Predicate { $0.key == key })
        return (try? modelContext.fetch(descriptor).first).map { ($0.payload, $0.cachedAt) }
    }

    func savePublication(_ payload: Data, key: String, at date: Date) throws {
        let descriptor = FetchDescriptor<CachedPublicationEntity>(
            predicate: #Predicate { $0.key == key })
        if let entity = try modelContext.fetch(descriptor).first {
            entity.payload = payload
            entity.cachedAt = date
        } else {
            modelContext.insert(CachedPublicationEntity(key: key, payload: payload, cachedAt: date))
        }
        try modelContext.save()
        let total = try modelContext.fetchCount(FetchDescriptor<CachedPublicationEntity>())
        guard total > Self.publicationLimit else { return }
        var oldest = FetchDescriptor<CachedPublicationEntity>(sortBy: [SortDescriptor(\.cachedAt)])
        oldest.fetchLimit = total - Self.publicationLimit
        for entity in try modelContext.fetch(oldest) { modelContext.delete(entity) }
        try modelContext.save()
    }

    func saveList(_ payload: Data, key: String, kind: ListKind, at date: Date) throws {
        let descriptor = FetchDescriptor<CachedListEntity>(predicate: #Predicate { $0.key == key })
        if let entity = try modelContext.fetch(descriptor).first {
            entity.payload = payload
            entity.cachedAt = date
        } else {
            modelContext.insert(
                CachedListEntity(key: key, kind: kind.rawValue, payload: payload, cachedAt: date))
        }
        try modelContext.save()
        let name = kind.rawValue
        let total = try modelContext.fetchCount(
            FetchDescriptor<CachedListEntity>(predicate: #Predicate { $0.kind == name }))
        guard total > kind.limit else { return }
        var oldest = FetchDescriptor<CachedListEntity>(
            predicate: #Predicate { $0.kind == name }, sortBy: [SortDescriptor(\.cachedAt)])
        oldest.fetchLimit = total - kind.limit
        for entity in try modelContext.fetch(oldest) { modelContext.delete(entity) }
        try modelContext.save()
    }

    func removePublication(_ key: String) throws {
        try modelContext.delete(
            model: CachedPublicationEntity.self, where: #Predicate { $0.key == key })
        try modelContext.save()
    }

    func count() throws -> (publications: Int, lists: Int) {
        (
            try modelContext.fetchCount(FetchDescriptor<CachedPublicationEntity>()),
            try modelContext.fetchCount(FetchDescriptor<CachedListEntity>())
        )
    }

    private static func removeFiles(at url: URL) {
        for suffix in ["", "-shm", "-wal"] {
            try? FileManager.default.removeItem(at: URL(filePath: url.path() + suffix))
        }
    }
}
