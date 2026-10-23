import Foundation
import TablyDomain

#if canImport(FluidAudio)
    import FluidAudio

    actor PocketSpeechEngine: SpeechEngine {
        private let directory: URL
        private let precision: PocketTtsPrecision = .int8
        private var managers: [VoiceLanguage: PocketTtsManager] = [:]

        init(directory: URL) {
            self.directory = directory
        }

        static func standard() -> PocketSpeechEngine {
            let base =
                FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)
                .first ?? FileManager.default.temporaryDirectory
            try? FileManager.default.removeItem(at: base.appending(path: "fluidaudio"))
            return PocketSpeechEngine(
                directory: base.appending(path: "Voices", directoryHint: .isDirectory))
        }

        nonisolated func downloadSize(of language: VoiceLanguage) -> Int {
            switch language {
            case .portuguese: 1_560_000_000
            case .english: 433_000_000
            }
        }

        func modelState(of language: VoiceLanguage) async -> VoiceModelState {
            guard isComplete(language) else { return .missing }
            return .ready(size: Self.size(of: languageRoot(language)))
        }

        func downloadModel(
            for language: VoiceLanguage, progress: @escaping @Sendable (Double) -> Void
        ) async throws {
            try FileManager.default.createDirectory(
                at: directory, withIntermediateDirectories: true)
            excludeFromBackup()
            _ = try await PocketTtsResourceDownloader.ensureModels(
                language: language.pocketLanguage, directory: directory, precision: precision
            ) { update in
                progress(min(max(update.fractionCompleted, 0), 0.99))
            }
            try Task.checkCancellation()
            removeExampleVoices(language)
            progress(1)
        }

        func deleteModel(for language: VoiceLanguage) async throws {
            managers[language] = nil
            try? FileManager.default.removeItem(at: languageRoot(language))
        }

        func speak(_ text: String, voice: Voice) async throws -> SpeechClip {
            let manager = try await manager(for: voice.language)
            let data = try manager.loadClonedVoice(from: voice.file)
            let audio = try await manager.synthesize(text: text, voiceData: data)
            return SpeechClip(audio: audio, duration: WaveInfo(audio)?.duration ?? 0)
        }

        func warmUp(_ language: VoiceLanguage) async {
            _ = try? await manager(for: language)
        }

        func cloneVoice(from reference: URL, language: VoiceLanguage, to file: URL) async throws {
            let manager = try await manager(for: language)
            let data = try await manager.cloneVoice(from: reference)
            try FileManager.default.createDirectory(
                at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
            try manager.saveClonedVoice(data, to: file)
        }

        nonisolated func stream(_ requests: [SpeechRequest])
            -> AsyncThrowingStream<SpeechFrame, any Error>
        {
            AsyncThrowingStream { continuation in
                let task = Task {
                    do {
                        var start = requests.startIndex
                        while start < requests.endIndex {
                            let voice = requests[start].voice
                            var end = start
                            while end < requests.endIndex, requests[end].voice == voice { end += 1 }
                            try await speak(Array(requests[start..<end]), voice: voice) {
                                continuation.yield($0)
                            }
                            start = end
                        }
                        continuation.finish()
                    } catch {
                        continuation.finish(throwing: error)
                    }
                }
                continuation.onTermination = { _ in task.cancel() }
            }
        }

        private func speak(
            _ run: [SpeechRequest], voice: Voice, yield: @Sendable (SpeechFrame) -> Void
        ) async throws {
            let manager = try await manager(for: voice.language)
            let data = try manager.loadClonedVoice(from: voice.file)
            let session = try await manager.makeSession(voiceData: data)
            for request in run { session.enqueue(request.text) }
            session.finish()
            try await withTaskCancellationHandler {
                for try await frame in session.frames {
                    try Task.checkCancellation()
                    let position = min(frame.utteranceIndex ?? 0, run.count - 1)
                    yield(SpeechFrame(line: run[position].line, samples: frame.samples))
                }
            } onCancel: {
                Task { await session.cancel() }
            }
        }

        private func manager(for language: VoiceLanguage) async throws -> PocketTtsManager {
            if let manager = managers[language] { return manager }
            guard isComplete(language) else { throw TablyError.missingRecord }
            let manager = PocketTtsManager(
                language: language.pocketLanguage, directory: directory, precision: precision,
                computeUnits: .uniform(.cpuOnly))
            try await manager.initialize()
            managers[language] = manager
            return manager
        }

        private func isComplete(_ language: VoiceLanguage) -> Bool {
            let root = languageRoot(language)
            return ModelNames.PocketTTS.requiredModels(precision: precision).allSatisfy {
                FileManager.default.fileExists(
                    atPath: root.appending(path: $0).path(percentEncoded: false))
            }
        }

        private func languageRoot(_ language: VoiceLanguage) -> URL {
            directory
                .appending(path: PocketTtsConstants.defaultModelsSubdirectory)
                .appending(path: Repo.pocketTts.folderName)
                .appending(path: language.pocketLanguage.repoSubdirectory)
        }

        private func removeExampleVoices(_ language: VoiceLanguage) {
            let constants = languageRoot(language).appending(path: "constants_bin")
            let files =
                (try? FileManager.default.contentsOfDirectory(
                    at: constants, includingPropertiesForKeys: nil)) ?? []
            for file in files where file.pathExtension == "safetensors" {
                try? FileManager.default.removeItem(at: file)
            }
        }

        private func excludeFromBackup() {
            var values = URLResourceValues()
            values.isExcludedFromBackup = true
            var folder = directory
            try? folder.setResourceValues(values)
        }

        private static func size(of folder: URL) -> Int {
            let keys: Set<URLResourceKey> = [.totalFileAllocatedSizeKey, .isRegularFileKey]
            guard
                let items = FileManager.default.enumerator(
                    at: folder, includingPropertiesForKeys: Array(keys))
            else { return 0 }
            var total = 0
            for case let item as URL in items {
                let values = try? item.resourceValues(forKeys: keys)
                if values?.isRegularFile == true { total += values?.totalFileAllocatedSize ?? 0 }
            }
            return total
        }
    }

    extension VoiceLanguage {
        fileprivate var pocketLanguage: PocketTtsLanguage {
            switch self {
            case .portuguese: .portuguese24L
            case .english: .english
            }
        }
    }
#endif

struct WaveInfo: Equatable {
    let sampleRate: Int
    let channels: Int
    let bitsPerSample: Int
    let dataSize: Int

    var duration: TimeInterval {
        let bytesPerSecond = sampleRate * channels * max(bitsPerSample / 8, 1)
        return bytesPerSecond > 0 ? Double(dataSize) / Double(bytesPerSecond) : 0
    }

    init?(_ data: Data) {
        guard data.count >= 12, Self.text(data, 0) == "RIFF", Self.text(data, 8) == "WAVE"
        else { return nil }
        var offset = 12
        var format: (rate: Int, channels: Int, bits: Int)?
        while offset + 8 <= data.count {
            let identifier = Self.text(data, offset)
            let size = Int(Self.number(UInt32.self, data, offset + 4))
            if identifier == "fmt ", offset + 24 <= data.count {
                format = (
                    Int(Self.number(UInt32.self, data, offset + 12)),
                    Int(Self.number(UInt16.self, data, offset + 10)),
                    Int(Self.number(UInt16.self, data, offset + 22))
                )
            }
            if identifier == "data", let format {
                sampleRate = format.rate
                channels = format.channels
                bitsPerSample = format.bits
                dataSize = min(size, data.count - offset - 8)
                return
            }
            offset += 8 + size + size % 2
        }
        return nil
    }

    private static func text(_ data: Data, _ offset: Int) -> String {
        String(decoding: data.subdata(in: offset..<(offset + 4)), as: UTF8.self)
    }

    private static func number<Value: FixedWidthInteger>(_: Value.Type, _ data: Data, _ offset: Int)
        -> Value
    {
        data.withUnsafeBytes { bytes in
            Value(littleEndian: bytes.loadUnaligned(fromByteOffset: offset, as: Value.self))
        }
    }
}
