import AVFoundation
import Foundation
import TablyDomain
import Testing

@testable import TablyData

struct DeviceVoiceStoreTests {
    private let store = DeviceVoiceStore(
        directory: FileManager.default.temporaryDirectory.appending(
            path: UUID().uuidString, directoryHint: .isDirectory))

    @Test func keepsTheExcerptAndDetailsOfANewVoice() async throws {
        let samples = (0..<24_000 * 6).map { Float(sin(Double($0) / 20)) * 0.3 }
        let voice = try await store.createVoice(named: "Rafa", reference: samples)
        let file = try AVAudioFile(forReading: voice.reference)
        #expect(file.length == AVAudioFramePosition(samples.count))
        #expect(file.processingFormat.sampleRate == 24_000)
        #expect(file.processingFormat.channelCount == 1)
        let listed = await store.ownVoices()
        #expect(listed.map(\.name) == ["Rafa"])
        #expect(listed.first?.files.isEmpty == true)
    }

    @Test func listsTheLanguagesWithAVoiceFile() async throws {
        let voice = try await store.createVoice(named: "Rafa", reference: [0, 0.1])
        try Data([1]).write(to: store.voiceFile(of: voice.id, language: .english))
        let listed = try #require(await store.ownVoices().first)
        #expect(listed.files.keys.map(\.self) == [.english])
        #expect(listed.voices.map(\.id) == ["\(voice.id)-en"])
    }

    @Test func renamesAndDeletes() async throws {
        let voice = try await store.createVoice(named: "Rafa", reference: [0, 0.1])
        try await store.renameVoice(voice.id, to: "Rafael")
        #expect(await store.ownVoices().map(\.name) == ["Rafael"])
        try await store.deleteVoice(voice.id)
        #expect(await store.ownVoices().isEmpty)
        await #expect(throws: TablyError.missingRecord) {
            try await store.renameVoice(voice.id, to: "Ghost")
        }
    }

    @Test func foldersWithoutDetailsAreCleanedUp() async throws {
        let orphan = store.directory.appending(path: "orphan", directoryHint: .isDirectory)
        try FileManager.default.createDirectory(at: orphan, withIntermediateDirectories: true)
        try Data([1]).write(to: orphan.appending(path: "en.bin"))
        #expect(await store.ownVoices().isEmpty)
        #expect(!FileManager.default.fileExists(atPath: orphan.path(percentEncoded: false)))
    }
}
