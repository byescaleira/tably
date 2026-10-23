import Foundation
import TablyDomain

struct BundledVoiceStore: VoiceStore {
    func voices() async -> [Voice] {
        VoiceLanguage.allCases.compactMap { language in
            Bundle.module.url(
                forResource: "tabby-\(language.rawValue)", withExtension: "bin",
                subdirectory: "Resources/Voices"
            ).map { file in
                Voice(
                    id: "tabby-\(language.rawValue)", name: "Tabby", language: language,
                    kind: .standard, file: file)
            }
        }
    }
}
