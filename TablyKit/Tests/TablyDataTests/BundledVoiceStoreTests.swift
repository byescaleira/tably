import Foundation
import TablyDomain
import Testing

@testable import TablyData

struct BundledVoiceStoreTests {
    @Test func shipsTheStandardVoiceInEachLanguage() async throws {
        let voices = await BundledVoiceStore().voices()
        #expect(voices.map(\.language) == [.portuguese, .english])
        #expect(voices.allSatisfy { $0.kind == .standard && $0.name == "Tabby" })
        for voice in voices {
            let size =
                try FileManager.default.attributesOfItem(
                    atPath: voice.file.path(percentEncoded: false))[.size] as? Int
            #expect(size == 512_000)
        }
    }
}
