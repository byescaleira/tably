import Foundation
import Testing

@testable import TablyDomain

struct VoiceCatalogTests {
    private func catalog(version: Int = 1, voices: String) throws -> VoiceCatalog {
        let json = """
            {
              "version": \(version),
              "phonemizer": {
                "url": "https://example.com/espeak-ng-data.zip", "size": 9037020,
                "sha256": "\(String(repeating: "a", count: 64))", "format": "zip", "revision": 1
              },
              "voices": [\(voices)]
            }
            """
        return try JSONDecoder().decode(VoiceCatalog.self, from: Data(json.utf8))
    }

    private func voice(id: String, language: String = "pt-BR", minimumApp: String = "1.0")
        -> String
    {
        let file = """
            { "url": "https://example.com/\(id)", "size": 10, "sha256": "\(String(repeating: "b", count: 64))" }
            """
        return """
            {
              "id": "\(id)", "revision": 2, "name": "Luna", "language": "\(language)",
              "style": "Calm", "kind": "character", "sampleRate": 22050,
              "model": \(file), "tokens": \(file), "preview": \(file), "minimumApp": "\(minimumApp)"
            }
            """
    }

    @Test func readsTheVoicesAndThePhonemizer() throws {
        let catalog = try catalog(voices: voice(id: "luna-pt"))
        #expect(catalog.phonemizer.revision == 1)
        #expect(catalog.phonemizer.file.size == 9_037_020)
        let luna = try #require(catalog.voices.first)
        #expect(luna.id == "luna-pt")
        #expect(luna.revision == 2)
        #expect(luna.language == .portuguese)
        #expect(luna.kind == .character)
        #expect(luna.downloadSize == 20)
    }

    @Test func skipsVoicesThisVersionDoesNotUnderstand() throws {
        let catalog = try catalog(
            voices: [voice(id: "luna-pt"), voice(id: "lena-de", language: "de")].joined(
                separator: ","))
        #expect(catalog.voices.map(\.id) == ["luna-pt"])
    }

    @Test func refusesANewerCatalogFormat() {
        #expect(throws: DecodingError.self) { try catalog(version: 2, voices: "") }
    }

    @Test func hidesVoicesThatNeedANewerApp() throws {
        let catalog = try catalog(
            voices: [voice(id: "luna-pt"), voice(id: "nova-pt", minimumApp: "2.1")].joined(
                separator: ","))
        #expect(catalog.available(on: AppVersion("2.0")).map(\.id) == ["luna-pt"])
        #expect(catalog.available(on: AppVersion("2.1")).count == 2)
        #expect(catalog.available(on: nil).count == 2)
    }

    @Test func memoryStoreInstallsAndDeletes() async throws {
        let catalog = try catalog(voices: voice(id: "luna-pt"))
        let store = MemoryVoiceStore(catalog: catalog)
        let luna = try #require(catalog.voices.first)
        let installed = try await store.install(luna, phonemizer: catalog.phonemizer) { _ in }
        #expect(installed.revision == 2)
        #expect(await store.files(for: "luna-pt") != nil)
        try await store.delete("luna-pt")
        #expect(await store.installed().isEmpty)
    }
}
