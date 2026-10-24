import Foundation
import SwiftData
import TablyDomain

extension LibraryDatabase: SourceStore {
    func sources() async -> [Source] {
        let descriptor = FetchDescriptor<SourceEntity>(sortBy: [SortDescriptor(\.addedAt)])
        var seen: Set<String> = []
        return ((try? modelContext.fetch(descriptor)) ?? []).compactMap { entity in
            guard seen.insert(entity.key).inserted,
                let source = try? JSONDecoder().decode(Source.self, from: entity.payload)
            else { return nil }
            return source
        }
    }

    func saveSource(_ source: Source) async {
        guard let payload = try? JSONEncoder().encode(source) else { return }
        let key = source.id
        let found = sourceEntities(key)
        for extra in found.dropFirst() { modelContext.delete(extra) }
        if let entity = found.first {
            entity.payload = payload
        } else {
            modelContext.insert(SourceEntity(key: key, payload: payload, addedAt: source.addedAt))
        }
        try? modelContext.save()
    }

    func removeSource(_ id: String) async {
        for entity in sourceEntities(id) { modelContext.delete(entity) }
        try? modelContext.save()
    }

    private func sourceEntities(_ key: String) -> [SourceEntity] {
        let descriptor = FetchDescriptor<SourceEntity>(predicate: #Predicate { $0.key == key })
        return (try? modelContext.fetch(descriptor)) ?? []
    }
}
