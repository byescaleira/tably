import Foundation
import SwiftData
import TablyDomain

extension LibraryDatabase: VoiceBackup {
    func backedUpVoices() async -> [VoiceBackupEntry] {
        var descriptor = FetchDescriptor<VoiceEntity>(sortBy: [SortDescriptor(\.created)])
        descriptor.propertiesToFetch = [\.id, \.name, \.created, \.removed]
        var entries: [String: VoiceBackupEntry] = [:]
        var order: [String] = []
        for entity in (try? modelContext.fetch(descriptor)) ?? [] where !entity.id.isEmpty {
            let entry = VoiceBackupEntry(
                id: entity.id, name: entity.name, created: entity.created,
                isRemoved: entity.removed)
            if let existing = entries[entity.id] {
                entries[entity.id] = existing.isRemoved ? existing : entry
            } else {
                entries[entity.id] = entry
                order.append(entity.id)
            }
        }
        return order.compactMap { entries[$0] }
    }

    func reference(of id: String) async -> Data? {
        voiceEntities(id).first { !$0.removed && !$0.reference.isEmpty }?.reference
    }

    func backUp(_ record: VoiceBackupRecord) async -> Bool {
        let found = voiceEntities(record.id)
        guard !found.contains(where: \.removed) else { return true }
        for extra in found.dropFirst() { modelContext.delete(extra) }
        if let entity = found.first {
            entity.name = record.name
            entity.reference = record.reference
        } else {
            modelContext.insert(
                VoiceEntity(
                    id: record.id, name: record.name, created: record.created,
                    reference: record.reference))
        }
        return save()
    }

    func renameBackup(_ id: String, to name: String) async -> Bool {
        for entity in voiceEntities(id) { entity.name = name }
        return save()
    }

    func removeBackup(_ id: String) async -> Bool {
        let found = voiceEntities(id)
        for entity in found {
            entity.removed = true
            entity.reference = Data()
        }
        if found.isEmpty {
            let marker = VoiceEntity(id: id, name: "", created: .now, reference: Data())
            marker.removed = true
            modelContext.insert(marker)
        }
        return save()
    }

    private func voiceEntities(_ id: String) -> [VoiceEntity] {
        let descriptor = FetchDescriptor<VoiceEntity>(predicate: #Predicate { $0.id == id })
        return (try? modelContext.fetch(descriptor)) ?? []
    }

    private func save() -> Bool {
        do {
            try modelContext.save()
            return true
        } catch {
            modelContext.rollback()
            return false
        }
    }
}
