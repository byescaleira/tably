import Foundation
import TablyDomain

actor SyncedVoiceStore: VoiceStore {
    private let device: DeviceVoiceStore
    private let backup: any VoiceBackup
    private var tail: Task<Void, Never>?

    init(device: DeviceVoiceStore, backup: any VoiceBackup) {
        self.device = device
        self.backup = backup
    }

    nonisolated func voices() async -> [Voice] { BundledVoiceStore.list() }

    func ownVoices() async -> [OwnVoice] {
        (try? await serialized { await self.reconcile() }) ?? device.list()
    }

    func createVoice(named name: String, reference: [Float]) async throws -> OwnVoice {
        try await serialized {
            let voice = try self.device.create(named: name, reference: reference)
            await self.upload(voice)
            return voice
        }
    }

    func installVoiceFile(_ file: URL, of id: String, language: VoiceLanguage) async throws {
        try await serialized { try self.device.install(file, of: id, language: language) }
    }

    func renameVoice(_ id: String, to name: String) async throws {
        try await serialized {
            try self.device.rename(id, to: name)
            _ = await self.backup.renameBackup(id, to: name)
        }
    }

    func deleteVoice(_ id: String) async throws {
        try await serialized {
            self.device.delete(id)
            _ = await self.backup.removeBackup(id)
        }
    }

    private func serialized<Value: Sendable>(
        _ work: @escaping @Sendable () async throws -> Value
    ) async throws -> Value {
        let previous = tail
        let task = Task {
            await previous?.value
            return try await work()
        }
        tail = Task { _ = try? await task.value }
        return try await task.value
    }

    private func reconcile() async -> [OwnVoice] {
        let local = device.list()
        let remote = await backup.backedUpVoices()
        let removed = Set(remote.filter(\.isRemoved).map(\.id))
        let live = remote.filter { !$0.isRemoved }
        let liveIDs = Set(live.map(\.id))
        for voice in local {
            if removed.contains(voice.id) {
                device.delete(voice.id)
            } else if !liveIDs.contains(voice.id) {
                await upload(voice)
            }
        }
        let kept = device.list()
        let names = Dictionary(
            kept.map { ($0.id, $0.name) }, uniquingKeysWith: { first, _ in first })
        var room = OwnVoice.limit - kept.count
        for entry in live {
            if let name = names[entry.id] {
                if name != entry.name { try? device.rename(entry.id, to: entry.name) }
            } else if room > 0, let reference = await backup.reference(of: entry.id) {
                let record = VoiceBackupRecord(
                    id: entry.id, name: entry.name, created: entry.created, reference: reference)
                if (try? device.restore(record)) != nil { room -= 1 }
            }
        }
        return device.list()
    }

    private func upload(_ voice: OwnVoice) async {
        guard let reference = device.referenceData(of: voice.id) else { return }
        _ = await backup.backUp(
            VoiceBackupRecord(
                id: voice.id, name: voice.name, created: voice.created, reference: reference))
    }
}
