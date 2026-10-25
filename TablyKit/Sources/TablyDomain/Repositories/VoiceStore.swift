import Foundation
import Synchronization

public protocol VoiceStore: Sendable {
    func voices() async -> [Voice]
    func ownVoices() async -> [OwnVoice]
    func createVoice(named name: String, reference: [Float]) async throws -> OwnVoice
    func installVoiceFile(_ file: URL, of id: String, language: VoiceLanguage) async throws
    func renameVoice(_ id: String, to name: String) async throws
    func deleteVoice(_ id: String) async throws
}

public final class MemoryVoiceStore: VoiceStore {
    private let standard: [Voice]
    private let directory: URL
    private let own: Mutex<[OwnVoice]>

    public init(
        _ voices: [Voice] = [], own: [OwnVoice] = [],
        directory: URL = FileManager.default.temporaryDirectory.appending(
            path: UUID().uuidString, directoryHint: .isDirectory)
    ) {
        standard = voices
        self.directory = directory
        self.own = Mutex(own)
    }

    public func voices() async -> [Voice] { standard }

    public func ownVoices() async -> [OwnVoice] { own.withLock { $0 } }

    public func createVoice(named name: String, reference: [Float]) async throws -> OwnVoice {
        guard own.withLock({ $0.count }) < OwnVoice.limit else { throw TablyError.notAllowed }
        let id = UUID().uuidString.lowercased()
        let folder = directory.appending(path: id, directoryHint: .isDirectory)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let file = folder.appending(path: "reference.raw")
        try reference.withUnsafeBufferPointer { Data(buffer: $0) }.write(to: file)
        let voice = OwnVoice(id: id, name: name, created: .now, reference: file)
        own.withLock { $0.append(voice) }
        return voice
    }

    public func installVoiceFile(_ file: URL, of id: String, language: VoiceLanguage) async throws {
        defer { try? FileManager.default.removeItem(at: file) }
        let target = directory.appending(path: id, directoryHint: .isDirectory)
            .appending(path: "\(language.rawValue).bin")
        try own.withLock { list in
            guard let index = list.firstIndex(where: { $0.id == id }) else {
                throw TablyError.missingRecord
            }
            try? FileManager.default.removeItem(at: target)
            try FileManager.default.copyItem(at: file, to: target)
            list[index].files[language] = target
        }
    }

    public func renameVoice(_ id: String, to name: String) async throws {
        try own.withLock { list in
            guard let index = list.firstIndex(where: { $0.id == id }) else {
                throw TablyError.missingRecord
            }
            list[index].name = name
        }
    }

    public func deleteVoice(_ id: String) async throws {
        own.withLock { $0.removeAll { $0.id == id } }
        try? FileManager.default.removeItem(
            at: directory.appending(path: id, directoryHint: .isDirectory))
    }
}
