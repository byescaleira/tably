import Foundation
import SwiftData
import TablyDomain

extension LibraryDatabase: SafetyStore {
    func hidden() async -> [HiddenRecord] {
        let descriptor = FetchDescriptor<HiddenEntity>(
            sortBy: [SortDescriptor(\.hiddenAt, order: .reverse)])
        var seen: Set<String> = []
        return ((try? modelContext.fetch(descriptor)) ?? []).compactMap { entity in
            guard seen.insert(entity.key).inserted,
                let publication = try? JSONDecoder().decode(Publication.self, from: entity.payload)
            else { return nil }
            return HiddenRecord(publication: publication, hiddenAt: entity.hiddenAt)
        }
    }

    func saveHidden(_ record: HiddenRecord) async {
        guard let payload = try? JSONEncoder().encode(record.publication) else { return }
        let key = record.reference.key
        let found = hiddenEntities(key)
        for extra in found.dropFirst() { modelContext.delete(extra) }
        if let entity = found.first {
            entity.payload = payload
            entity.hiddenAt = record.hiddenAt
        } else {
            modelContext.insert(HiddenEntity(key: key, payload: payload, hiddenAt: record.hiddenAt))
        }
        try? modelContext.save()
    }

    func removeHidden(_ reference: PublicationReference) async {
        let key = reference.key
        try? modelContext.delete(model: HiddenEntity.self, where: #Predicate { $0.key == key })
        try? modelContext.save()
    }

    func blocks() async -> [BlockRecord] {
        let descriptor = FetchDescriptor<BlockEntity>(
            sortBy: [SortDescriptor(\.blockedAt, order: .reverse)])
        var seen: Set<String> = []
        return ((try? modelContext.fetch(descriptor)) ?? []).compactMap { entity in
            guard seen.insert(entity.username.lowercased()).inserted else { return nil }
            return BlockRecord(username: entity.username, blockedAt: entity.blockedAt)
        }
    }

    func saveBlock(_ record: BlockRecord) async {
        let found = blockEntities(record.username)
        for extra in found.dropFirst() { modelContext.delete(extra) }
        if let entity = found.first {
            entity.blockedAt = record.blockedAt
        } else {
            modelContext.insert(
                BlockEntity(username: record.username, blockedAt: record.blockedAt))
        }
        try? modelContext.save()
    }

    func removeBlock(_ username: String) async {
        for entity in blockEntities(username) { modelContext.delete(entity) }
        try? modelContext.save()
    }

    private func hiddenEntities(_ key: String) -> [HiddenEntity] {
        let descriptor = FetchDescriptor<HiddenEntity>(predicate: #Predicate { $0.key == key })
        return (try? modelContext.fetch(descriptor)) ?? []
    }

    private func blockEntities(_ username: String) -> [BlockEntity] {
        let lowered = username.lowercased()
        let all = (try? modelContext.fetch(FetchDescriptor<BlockEntity>())) ?? []
        return all.filter { $0.username.lowercased() == lowered }
    }
}
