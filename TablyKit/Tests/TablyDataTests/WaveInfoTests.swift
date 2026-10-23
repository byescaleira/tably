import Foundation
import Testing

@testable import TablyData

struct WaveInfoTests {
    private func wave(
        rate: UInt32, channels: UInt16, bits: UInt16, samples: Int, extra: Bool = false
    )
        -> Data
    {
        func le<T: FixedWidthInteger>(_ value: T) -> Data {
            withUnsafeBytes(of: value.littleEndian) { Data($0) }
        }
        let dataSize = UInt32(samples * Int(channels) * Int(bits / 8))
        var data = Data("RIFF".utf8) + le(UInt32(36) + dataSize) + Data("WAVE".utf8)
        data += Data("fmt ".utf8) + le(UInt32(16)) + le(UInt16(1)) + le(channels) + le(rate)
        data += le(rate * UInt32(channels) * UInt32(bits / 8)) + le(channels * bits / 8) + le(bits)
        if extra { data += Data("LIST".utf8) + le(UInt32(3)) + Data([1, 2, 3, 0]) }
        data += Data("data".utf8) + le(dataSize) + Data(count: Int(dataSize))
        return data
    }

    @Test func readsTheDurationOfMonoAudio() throws {
        let info = try #require(
            WaveInfo(wave(rate: 24_000, channels: 1, bits: 16, samples: 36_000)))
        #expect(info.sampleRate == 24_000)
        #expect(info.duration == 1.5)
    }

    @Test func skipsOtherChunksAndOddPadding() throws {
        let info = try #require(
            WaveInfo(wave(rate: 44_100, channels: 2, bits: 32, samples: 44_100, extra: true)))
        #expect(info.channels == 2)
        #expect(info.duration == 1)
    }

    @Test func refusesDataThatIsNotWave() {
        #expect(WaveInfo(Data("not a wave file".utf8)) == nil)
    }
}
