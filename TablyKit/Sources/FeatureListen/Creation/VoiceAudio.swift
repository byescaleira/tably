import AVFoundation
import Foundation
import Synchronization
import TablyDomain

#if !os(tvOS)
    @MainActor
    public protocol VoiceRecording: AnyObject {
        func start(level: @escaping @MainActor (Float) -> Void) async throws
        func stop() -> [Float]
    }

    public protocol VoiceImporting: Sendable {
        func samples(from url: URL) async throws -> [Float]
    }

    @MainActor
    final class MicrophoneRecorder: VoiceRecording {
        private let engine = AVAudioEngine()
        private let collected = SampleBuffer()

        func start(level: @escaping @MainActor (Float) -> Void) async throws {
            guard await AVAudioApplication.requestRecordPermission() else {
                throw TablyError.notAllowed
            }
            do {
                #if !os(macOS)
                    try AVAudioSession.sharedInstance().setCategory(.playAndRecord, mode: .default)
                    try AVAudioSession.sharedInstance().setActive(true)
                #endif
                let input = engine.inputNode
                let format = input.outputFormat(forBus: 0)
                guard let resampler = Resampler(from: format) else { throw TablyError.onFetch }
                collected.reset()
                let buffer = collected
                let collect: @Sendable (AVAudioPCMBuffer) -> Void = { chunk in
                    let samples = resampler.convert(chunk)
                    buffer.append(samples)
                    let value = VoiceAudio.level(of: samples)
                    Task { @MainActor in level(value) }
                }
                if #available(iOS 27, macOS 27, visionOS 27, *) {
                    try input.installAudioTap(onBus: 0, bufferSize: 2_048, format: format) {
                        chunk, _ in collect(AVAudioPCMBuffer(copying: chunk))
                    }
                } else {
                    input.installTap(
                        onBus: 0, bufferSize: 2_048, format: format, block: VoiceAudio.tap(collect))
                }
                engine.prepare()
                try engine.start()
            } catch {
                release()
                throw error
            }
        }

        func stop() -> [Float] {
            release()
            return collected.take()
        }

        private func release() {
            engine.inputNode.removeTap(onBus: 0)
            engine.stop()
            #if !os(macOS)
                try? AVAudioSession.sharedInstance().setActive(
                    false, options: .notifyOthersOnDeactivation)
            #endif
        }
    }

    struct MediaImporter: VoiceImporting {
        static let longest: TimeInterval = 120
        static let chunk: AVAudioFrameCount = 48_000

        func samples(from url: URL) async throws -> [Float] {
            let isScoped = url.startAccessingSecurityScopedResource()
            defer { if isScoped { url.stopAccessingSecurityScopedResource() } }
            if let file = try? AVAudioFile(forReading: url) {
                return try Self.read(file)
            }
            let audio = try await Self.extractAudio(from: url)
            defer { try? FileManager.default.removeItem(at: audio) }
            return try Self.read(AVAudioFile(forReading: audio))
        }

        private static func read(_ file: AVAudioFile) throws -> [Float] {
            guard let resampler = Resampler(from: file.processingFormat),
                let buffer = AVAudioPCMBuffer(
                    pcmFormat: file.processingFormat, frameCapacity: chunk)
            else { throw TablyError.invalidInput("audio") }
            let limit = AVAudioFramePosition(longest * file.processingFormat.sampleRate)
            var samples: [Float] = []
            while file.framePosition < min(file.length, limit) {
                try Task.checkCancellation()
                try file.read(into: buffer, frameCount: chunk)
                guard buffer.frameLength > 0 else { break }
                samples += resampler.convert(buffer)
            }
            guard !samples.isEmpty else { throw TablyError.invalidInput("audio") }
            return samples
        }

        private static func extractAudio(from url: URL) async throws -> URL {
            let asset = AVURLAsset(url: url)
            guard try await !asset.loadTracks(withMediaType: .audio).isEmpty,
                let session = AVAssetExportSession(
                    asset: asset, presetName: AVAssetExportPresetAppleM4A)
            else { throw TablyError.invalidInput("audio") }
            session.timeRange = CMTimeRange(
                start: .zero, duration: CMTime(seconds: longest, preferredTimescale: 600))
            let output = FileManager.default.temporaryDirectory.appending(
                path: "\(UUID().uuidString).m4a")
            do {
                try await session.export(to: output, as: .m4a)
            } catch {
                try? FileManager.default.removeItem(at: output)
                throw error
            }
            return output
        }
    }

    enum VoiceAudio {
        nonisolated static func tap(
            _ collect: @escaping @Sendable (AVAudioPCMBuffer) -> Void
        ) -> AVAudioNodeTapBlock {
            { chunk, _ in collect(chunk) }
        }

        static func level(of samples: [Float]) -> Float {
            guard !samples.isEmpty else { return 0 }
            return (samples.reduce(0) { $0 + $1 * $1 } / Float(samples.count)).squareRoot()
        }
    }

    private final class Resampler: @unchecked Sendable {
        private let converter: AVAudioConverter
        private let target: AVAudioFormat
        private let lock = Mutex(())

        init?(from source: AVAudioFormat) {
            guard
                let target = AVAudioFormat(
                    commonFormat: .pcmFormatFloat32, sampleRate: Double(VoiceSample.rate),
                    channels: 1, interleaved: false),
                let converter = AVAudioConverter(from: source, to: target)
            else { return nil }
            self.converter = converter
            self.target = target
        }

        func convert(_ chunk: AVAudioPCMBuffer) -> [Float] {
            lock.withLock { _ in
                let ratio = target.sampleRate / chunk.format.sampleRate
                let capacity = AVAudioFrameCount(Double(chunk.frameLength) * ratio) + 1
                guard let output = AVAudioPCMBuffer(pcmFormat: target, frameCapacity: capacity)
                else {
                    return []
                }
                var pending: AVAudioPCMBuffer? = chunk
                _ = converter.convert(to: output, error: nil) { _, status in
                    guard let next = pending else {
                        status.pointee = .noDataNow
                        return nil
                    }
                    pending = nil
                    status.pointee = .haveData
                    return next
                }
                guard let channel = output.floatChannelData?[0] else { return [] }
                return Array(UnsafeBufferPointer(start: channel, count: Int(output.frameLength)))
            }
        }
    }

    private final class SampleBuffer: Sendable {
        private let samples = Mutex<[Float]>([])

        func reset() { samples.withLock { $0 = [] } }

        func append(_ chunk: [Float]) { samples.withLock { $0 += chunk } }

        func take() -> [Float] { samples.withLock { $0 } }
    }
#endif
