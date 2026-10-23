import Foundation
import TablyDomain

#if DEBUG
    enum SampleVoiceStore {
        static func make() -> MemoryVoiceStore {
            let directory = FileManager.default.temporaryDirectory.appending(
                path: "SampleVoices", directoryHint: .isDirectory)
            let id = "sample-own"
            let folder = directory.appending(path: id, directoryHint: .isDirectory)
            let file = folder.appending(path: "\(VoiceLanguage.english.rawValue).bin")
            try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
            try? Data([0]).write(to: file)
            let own = OwnVoice(
                id: id, name: "Rafa", created: .now,
                reference: folder.appending(path: "reference.raw"), files: [.english: file])
            return MemoryVoiceStore(BundledVoiceStore.list(), own: [own], directory: directory)
        }
    }
#endif
