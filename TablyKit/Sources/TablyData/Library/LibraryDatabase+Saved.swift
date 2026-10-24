import Foundation
import SwiftData
import TablyDomain

extension LibraryDatabase: SavedStore {
    func saved() async -> [SavedRecord] {
        let descriptor = FetchDescriptor<SavedEntity>(
            sortBy: [SortDescriptor(\.savedAt, order: .reverse)])
        let entities = Self.newestPerKey((try? modelContext.fetch(descriptor)) ?? [], key: \.key)
        return entities.compactMap { entity in
            Self.decode(entity.payload).map {
                SavedRecord(publication: $0, savedAt: entity.savedAt)
            }
        }
    }

    func save(_ record: SavedRecord) async {
        guard let payload = Self.encode(record.publication) else { return }
        let key = record.reference.key
        let descriptor = FetchDescriptor<SavedEntity>(predicate: #Predicate { $0.key == key })
        let found = (try? modelContext.fetch(descriptor)) ?? []
        for extra in found.dropFirst() { modelContext.delete(extra) }
        if let entity = found.first {
            entity.payload = payload
            entity.savedAt = record.savedAt
        } else {
            modelContext.insert(SavedEntity(key: key, payload: payload, savedAt: record.savedAt))
        }
        try? modelContext.save()
    }

    func removeSaved(_ reference: PublicationReference) async {
        let key = reference.key
        try? modelContext.delete(model: SavedEntity.self, where: #Predicate { $0.key == key })
        try? modelContext.save()
    }
}
