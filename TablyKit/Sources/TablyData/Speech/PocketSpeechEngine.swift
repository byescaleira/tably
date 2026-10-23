import Foundation
import TablyDomain

#if canImport(FluidAudio)
    import FluidAudio

    actor PocketSpeechEngine: SpeechEngine {
        private let directory: URL?
        private let precision: PocketTtsPrecision
        private var managers: [VoiceLanguage: PocketTtsManager] = [:]

        init(directory: URL? = nil, precision: PocketTtsPrecision = .int8) {
            self.directory = directory
            self.precision = precision
        }

        func prepare(_ language: VoiceLanguage) async throws {
            _ = try await manager(for: language)
        }

        func clone(_ audio: URL, language: VoiceLanguage, into file: URL) async throws {
            let manager = try await manager(for: language)
            try await manager.cloneVoiceToFile(from: audio, to: file)
        }

        func speak(_ text: String, language: VoiceLanguage, voice: SpeechVoice) async throws
            -> SpeechClip
        {
            let manager = try await manager(for: language)
            let audio: Data
            switch voice {
            case .bundled(let name):
                audio = try await manager.synthesize(text: text, voice: name)
            case .cloned(let file):
                let data = try manager.loadClonedVoice(from: file)
                audio = try await manager.synthesize(text: text, voiceData: data)
            }
            return SpeechClip(audio: audio, duration: WaveInfo(audio)?.duration ?? 0)
        }

        private func manager(for language: VoiceLanguage) async throws -> PocketTtsManager {
            if let manager = managers[language] { return manager }
            let manager = PocketTtsManager(
                language: language.pocketLanguage, directory: directory, precision: precision,
                computeUnits: .avoidNeuralEngine)
            try await manager.initialize()
            managers[language] = manager
            return manager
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
