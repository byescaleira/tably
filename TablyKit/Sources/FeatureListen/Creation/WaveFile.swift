import Foundation
import TablyDomain

#if !os(tvOS)
    enum WaveFile {
        static func data(from samples: [Float], rate: Int = VoiceSample.rate) -> Data {
            func bytes<Value: FixedWidthInteger>(_ value: Value) -> Data {
                withUnsafeBytes(of: value.littleEndian) { Data($0) }
            }
            let size = UInt32(samples.count * 2)
            var data = Data("RIFF".utf8) + bytes(UInt32(36) + size) + Data("WAVE".utf8)
            data += Data("fmt ".utf8) + bytes(UInt32(16)) + bytes(UInt16(1)) + bytes(UInt16(1))
            data +=
                bytes(UInt32(rate)) + bytes(UInt32(rate * 2)) + bytes(UInt16(2)) + bytes(UInt16(16))
            data += Data("data".utf8) + bytes(size)
            data.reserveCapacity(data.count + Int(size))
            for sample in samples {
                data += bytes(Int16(max(-1, min(1, sample)) * Float(Int16.max)))
            }
            return data
        }
    }

    #if DEBUG
        @MainActor
        final class SampleRecorder: VoiceRecording {
            private var task: Task<Void, Never>?

            func start(level: @escaping @MainActor (Float) -> Void) async throws {
                task = Task {
                    var phase = 0.0
                    while !Task.isCancelled {
                        phase += 0.4
                        level(Float(0.05 + 0.04 * sin(phase)))
                        try? await Task.sleep(for: .milliseconds(80))
                    }
                }
            }

            func stop() -> [Float] {
                task?.cancel()
                let rate = Double(VoiceSample.rate)
                return (0..<Int(rate * 12)).map { index in
                    let time = Double(index) / rate
                    let speaking = time.truncatingRemainder(dividingBy: 3) < 2.4 ? 1.0 : 0.05
                    return Float(sin(time * 2 * .pi * 180) * 0.3 * speaking)
                }
            }
        }
    #endif
#endif
