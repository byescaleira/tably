import Foundation
import SwiftData
import TablyDomain

extension LibraryDatabase: FilterStore {
    func muted() async -> [MutedTerm] {
        let descriptor = FetchDescriptor<MutedEntity>(
            sortBy: [SortDescriptor(\.addedAt, order: .reverse)])
        let entities = Self.newestPerKey((try? modelContext.fetch(descriptor)) ?? [], key: \.key)
        return entities.map { MutedTerm(term: $0.term, addedAt: $0.addedAt) }
    }

    func saveMuted(_ term: MutedTerm) async {
        let key = term.key
        let descriptor = FetchDescriptor<MutedEntity>(predicate: #Predicate { $0.key == key })
        let found = (try? modelContext.fetch(descriptor)) ?? []
        for extra in found.dropFirst() { modelContext.delete(extra) }
        if let entity = found.first {
            entity.term = term.term
        } else {
            modelContext.insert(MutedEntity(key: key, term: term.term, addedAt: term.addedAt))
        }
        try? modelContext.save()
    }

    func removeMuted(_ key: String) async {
        try? modelContext.delete(model: MutedEntity.self, where: #Predicate { $0.key == key })
        try? modelContext.save()
    }
}
