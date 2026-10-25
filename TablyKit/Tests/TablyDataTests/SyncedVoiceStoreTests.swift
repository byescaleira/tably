import Foundation
import TablyDomain
import Testing

@testable import TablyData

struct SyncedVoiceStoreTests {
    private let device = SyncedVoiceStoreTests.newDevice()
    private let backup = MemoryVoiceBackup()
    private let excerpt = (0..<24_000 * 6).map { Float(sin(Double($0) / 9)) * 0.3 }

    private static func newDevice() -> DeviceVoiceStore {
        DeviceVoiceStore(
            directory: FileManager.default.temporaryDirectory.appending(
                path: UUID().uuidString, directoryHint: .isDirectory))
    }

    private func store(_ device: DeviceVoiceStore? = nil) -> SyncedVoiceStore {
        SyncedVoiceStore(device: device ?? self.device, backup: backup)
    }

    @Test func aNewVoiceIsBackedUpWithItsExcerpt() async throws {
        let voice = try await store().createVoice(named: "Rafa", reference: excerpt)
        let entry = try #require(await backup.backedUpVoices().first)
        #expect(entry.id == voice.id)
        #expect(entry.name == "Rafa")
        #expect(await backup.reference(of: voice.id) == device.referenceData(of: voice.id))
    }

    @Test func aVoiceFromAnotherDeviceIsRestored() async throws {
        let other = Self.newDevice()
        let created = try await store(other).createVoice(named: "Ana", reference: excerpt)
        let restored = try #require(await store().ownVoices().first)
        #expect(restored.id == created.id)
        #expect(restored.name == "Ana")
        #expect(restored.files.isEmpty)
        #expect(device.referenceData(of: created.id) == other.referenceData(of: created.id))
    }

    @Test func onlyARemovalMarkDeletesAVoiceHere() async throws {
        let synced = store()
        let voice = try await synced.createVoice(named: "Rafa", reference: excerpt)
        let other = Self.newDevice()
        _ = await store(other).ownVoices()
        try await store(other).deleteVoice(voice.id)
        #expect(await synced.ownVoices().isEmpty)
        #expect(await backup.backedUpVoices().first?.isRemoved == true)
        #expect(await backup.reference(of: voice.id) == nil)
    }

    @Test func aFailedBackupNeverDeletesTheVoice() async throws {
        backup.failWrites(true)
        let synced = store()
        let voice = try await synced.createVoice(named: "Rafa", reference: excerpt)
        #expect(await backup.backedUpVoices().isEmpty)
        #expect(await synced.ownVoices().map(\.id) == [voice.id])
        backup.failWrites(false)
        #expect(await synced.ownVoices().map(\.id) == [voice.id])
        #expect(await backup.backedUpVoices().map(\.id) == [voice.id])
    }

    @Test func anEmptiedICloudUploadsInsteadOfDeleting() async throws {
        let voice = try await device.createVoice(named: "Before", reference: excerpt)
        let fresh = MemoryVoiceBackup()
        let synced = SyncedVoiceStore(device: device, backup: fresh)
        #expect(await synced.ownVoices().map(\.id) == [voice.id])
        #expect(await fresh.backedUpVoices().map(\.id) == [voice.id])
    }

    @Test func restoringRespectsTheLimit() async throws {
        let other = Self.newDevice()
        for index in 0..<OwnVoice.limit {
            _ = try await store(other).createVoice(named: "Other \(index)", reference: excerpt)
        }
        _ = try await device.createVoice(named: "Here", reference: excerpt)
        #expect(await store().ownVoices().count == OwnVoice.limit)
    }

    @Test func creatingWhileListingKeepsTheNewVoice() async throws {
        let synced = store()
        async let listed = synced.ownVoices()
        async let created = synced.createVoice(named: "Rafa", reference: excerpt)
        let voice = try await created
        _ = await listed
        #expect(await synced.ownVoices().map(\.id) == [voice.id])
    }

    @Test func namesFollowTheLatestRename() async throws {
        let synced = store()
        let voice = try await synced.createVoice(named: "Rafa", reference: excerpt)
        try await synced.renameVoice(voice.id, to: "Rafael")
        #expect(await backup.backedUpVoices().first?.name == "Rafael")
        _ = await backup.renameBackup(voice.id, to: "R")
        #expect(await synced.ownVoices().first?.name == "R")
    }

    @Test func aVoiceFileForADeletedVoiceIsDropped() async throws {
        let synced = store()
        let voice = try await synced.createVoice(named: "Rafa", reference: excerpt)
        try await synced.deleteVoice(voice.id)
        let file = FileManager.default.temporaryDirectory.appending(
            path: "\(UUID().uuidString).bin")
        try Data([1]).write(to: file)
        await #expect(throws: TablyError.missingRecord) {
            try await synced.installVoiceFile(file, of: voice.id, language: .english)
        }
        #expect(!FileManager.default.fileExists(atPath: file.path(percentEncoded: false)))
        #expect(device.list().isEmpty)
    }

    @Test func theLibraryMarksRemovedVoices() async throws {
        let library = try LibraryDatabase.open(inMemory: true)
        #expect(
            await library.backUp(
                VoiceBackupRecord(id: "voice", name: "Rafa", created: .now, reference: Data([1]))))
        #expect(
            await library.backUp(
                VoiceBackupRecord(id: "voice", name: "Rafa", created: .now, reference: Data([4]))))
        #expect(await library.reference(of: "voice") == Data([4]))
        #expect(await library.renameBackup("voice", to: "Rafael"))
        #expect(await library.backedUpVoices().map(\.name) == ["Rafael"])
        #expect(await library.removeBackup("voice"))
        #expect(await library.backedUpVoices().map(\.isRemoved) == [true])
        #expect(await library.reference(of: "voice") == nil)
        #expect(
            await library.backUp(
                VoiceBackupRecord(id: "voice", name: "Rafa", created: .now, reference: Data([5]))))
        #expect(await library.backedUpVoices().map(\.isRemoved) == [true])
    }
}
