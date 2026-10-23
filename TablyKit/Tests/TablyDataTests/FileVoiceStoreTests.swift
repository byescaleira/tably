import CryptoKit
import Foundation
import Synchronization
import TablyDomain
import Testing

@testable import TablyData

private final class FakeVoiceTransport: VoiceTransport {
    private let files = Mutex<[URL: Data]>([:])
    private let fetches = Mutex(0)

    var catalogFetches: Int { fetches.withLock { $0 } }

    func set(_ data: Data?, for url: URL) {
        files.withLock { $0[url] = data }
    }

    func data(from url: URL) async throws -> Data {
        fetches.withLock { $0 += 1 }
        guard let data = files.withLock({ $0[url] }) else { throw TablyError.offline }
        return data
    }

    func download(_ url: URL, to file: URL, progress: @escaping @Sendable (Int) -> Void)
        async throws
    {
        guard let data = files.withLock({ $0[url] }) else { throw TablyError.offline }
        try FileManager.default.createDirectory(
            at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
        try data.write(to: file)
        progress(data.count)
    }
}

private final class VoiceClock: Sendable {
    private let value = Mutex(Date(timeIntervalSince1970: 1_800_000_000))
    var now: Date { value.withLock { $0 } }
    func advance(_ seconds: TimeInterval) { value.withLock { $0 += seconds } }
}

private final class Reports: Sendable {
    private let values = Mutex<[Double]>([])
    var all: [Double] { values.withLock { $0 } }
    func add(_ value: Double) { values.withLock { $0.append(value) } }
}

struct FileVoiceStoreTests {
    private let transport = FakeVoiceTransport()
    private let clock = VoiceClock()
    private let folder = FileManager.default.temporaryDirectory.appending(
        path: UUID().uuidString, directoryHint: .isDirectory)
    private let catalogURL = URL(filePath: "/voices/catalog.json")

    private func store() -> FileVoiceStore {
        let clock = clock
        return FileVoiceStore(
            folder: folder, catalogURL: catalogURL, transport: transport, now: { clock.now })
    }

    private func hash(_ data: Data) -> String {
        SHA256.hash(data: data).map { String(format: "%02x", $0) }.joined()
    }

    private func file(_ name: String, _ data: Data, hash: String? = nil) -> VoiceFile {
        let url = URL(filePath: "/voices/\(name)")
        transport.set(data, for: url)
        return VoiceFile(url: url, size: data.count, sha256: hash ?? self.hash(data))
    }

    private func phonemizer() throws -> VoicePhonemizer {
        let url = try #require(
            Bundle.module.url(
                forResource: "voice-phonemizer", withExtension: "zip", subdirectory: "Fixtures"))
        let file = file("espeak-ng-data.zip", try Data(contentsOf: url))
        return VoicePhonemizer(url: file.url, size: file.size, sha256: file.sha256, revision: 1)
    }

    private func voice(revision: Int = 1, model: String = "model one", damaged: Bool = false)
        -> Voice
    {
        Voice(
            id: "luna-pt", revision: revision, name: "Luna", language: .portuguese, style: "Calm",
            kind: .character,
            model: file(
                "luna-pt-\(revision).onnx", Data(model.utf8),
                hash: damaged ? String(repeating: "0", count: 64) : nil),
            tokens: file("luna-pt-\(revision).tokens.txt", Data("a 1\nb 2\n".utf8)),
            preview: file("luna-pt-\(revision).preview.m4a", Data("preview".utf8)))
    }

    @Test func catalogIsCachedForSixHoursAndKeptWhenOffline() async throws {
        let bundled = try #require(
            Bundle.module.url(
                forResource: "voice-catalog", withExtension: "json", subdirectory: "Fixtures"))
        transport.set(try Data(contentsOf: bundled), for: catalogURL)
        let voices = store()
        let first = try await voices.catalog(refresh: false)
        #expect(first.voices.map(\.id) == ["ljspeech-en"])
        _ = try await voices.catalog(refresh: false)
        #expect(transport.catalogFetches == 1)
        clock.advance(7 * 60 * 60)
        _ = try await voices.catalog(refresh: false)
        #expect(transport.catalogFetches == 2)
        transport.set(nil, for: catalogURL)
        #expect(try await voices.catalog(refresh: true).voices.count == 1)
        #expect(transport.catalogFetches == 3)
    }

    @Test func catalogFailsWithoutCacheOrConnection() async {
        await #expect(throws: TablyError.offline) { try await store().catalog(refresh: false) }
    }

    @Test func installsTheVoiceWithThePhonemizer() async throws {
        let voices = store()
        let reports = Reports()
        let installed = try await voices.install(voice(), phonemizer: phonemizer()) {
            reports.add($0)
        }
        #expect(installed.id == "luna-pt")
        #expect(installed.installedAt == clock.now)
        #expect(reports.all.last == 1)
        #expect(reports.all == reports.all.sorted())
        let files = try #require(await voices.files(for: "luna-pt"))
        #expect(try String(contentsOf: files.model, encoding: .utf8) == "model one")
        #expect(try String(contentsOf: files.tokens, encoding: .utf8) == "a 1\nb 2\n")
        #expect(
            FileManager.default.fileExists(
                atPath: files.phonemizer.appending(path: "phontab").path(percentEncoded: false)))
        #expect(await voices.installed().map(\.revision) == [1])
        let excluded = try folder.resourceValues(forKeys: [.isExcludedFromBackupKey])
        #expect(excluded.isExcludedFromBackup == true)
    }

    @Test func aDamagedDownloadIsDiscarded() async throws {
        let voices = store()
        await #expect(throws: TablyError.damagedDownload) {
            try await voices.install(voice(damaged: true), phonemizer: phonemizer()) { _ in }
        }
        #expect(await voices.installed().isEmpty)
        #expect(await voices.files(for: "luna-pt") == nil)
        let downloads = folder.appending(path: "Downloads")
        let left = try FileManager.default.contentsOfDirectory(atPath: downloads.path())
        #expect(!left.contains { $0.hasPrefix("luna-pt") })
    }

    @Test func anUpdateReplacesTheOldVoice() async throws {
        let voices = store()
        let phonemizer = try phonemizer()
        _ = try await voices.install(voice(), phonemizer: phonemizer) { _ in }
        _ = try await voices.install(voice(revision: 2, model: "model two"), phonemizer: phonemizer)
        { _ in }
        #expect(await voices.installed().map(\.revision) == [2])
        let files = try #require(await voices.files(for: "luna-pt"))
        #expect(try String(contentsOf: files.model, encoding: .utf8) == "model two")
    }

    @Test func deletingTheLastVoiceRemovesThePhonemizer() async throws {
        let voices = store()
        _ = try await voices.install(voice(), phonemizer: phonemizer()) { _ in }
        let files = try #require(await voices.files(for: "luna-pt"))
        try await voices.delete("luna-pt")
        #expect(await voices.installed().isEmpty)
        #expect(!FileManager.default.fileExists(atPath: files.model.path(percentEncoded: false)))
        #expect(
            !FileManager.default.fileExists(atPath: files.phonemizer.path(percentEncoded: false)))
    }
}
