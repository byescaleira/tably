import Foundation
import Synchronization

public protocol VoiceStore: Sendable {
    func catalog(refresh: Bool) async throws -> VoiceCatalog
    func installed() async -> [InstalledVoice]
    func install(
        _ voice: Voice, phonemizer: VoicePhonemizer,
        progress: @escaping @Sendable (Double) -> Void
    ) async throws -> InstalledVoice
    func delete(_ id: String) async throws
    func files(for id: String) async -> VoiceFiles?
}

public final class MemoryVoiceStore: VoiceStore {
    private struct State {
        var catalog: VoiceCatalog?
        var installed: [String: InstalledVoice] = [:]
        var failure: TablyError?
    }

    private let state: Mutex<State>

    public init(catalog: VoiceCatalog? = nil, installed: [InstalledVoice] = []) {
        state = Mutex(
            State(
                catalog: catalog,
                installed: Dictionary(uniqueKeysWithValues: installed.map { ($0.id, $0) })))
    }

    public func fail(with error: TablyError?) {
        state.withLock { $0.failure = error }
    }

    public func catalog(refresh: Bool) async throws -> VoiceCatalog {
        try state.withLock { state in
            if let failure = state.failure { throw failure }
            guard let catalog = state.catalog else { throw TablyError.onFetch }
            return catalog
        }
    }

    public func installed() async -> [InstalledVoice] {
        state.withLock { $0.installed.values.sorted { $0.name < $1.name } }
    }

    public func install(
        _ voice: Voice, phonemizer: VoicePhonemizer,
        progress: @escaping @Sendable (Double) -> Void
    ) async throws -> InstalledVoice {
        if let failure = state.withLock({ $0.failure }) { throw failure }
        progress(0.5)
        progress(1)
        let installed = InstalledVoice(voice, size: voice.downloadSize)
        state.withLock { $0.installed[voice.id] = installed }
        return installed
    }

    public func delete(_ id: String) async throws {
        state.withLock { $0.installed[id] = nil }
    }

    public func files(for id: String) async -> VoiceFiles? {
        guard state.withLock({ $0.installed[id] }) != nil else { return nil }
        let folder = URL(filePath: "/voices/\(id)", directoryHint: .isDirectory)
        return VoiceFiles(
            model: folder.appending(path: "model.onnx"),
            tokens: folder.appending(path: "tokens.txt"),
            phonemizer: URL(filePath: "/voices/phonemizer", directoryHint: .isDirectory))
    }
}
