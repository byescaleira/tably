import Foundation
import Testing

@testable import TablyDomain

struct VoiceSampleTests {
    private let rate = VoiceSample.rate

    private func tone(seconds: Double, level: Float) -> [Float] {
        (0..<Int(seconds * Double(rate))).map { Float(sin(Double($0) / 8)) * level }
    }

    private func silence(seconds: Double) -> [Float] {
        [Float](repeating: 0, count: Int(seconds * Double(rate)))
    }

    @Test func picksTheTenSecondsWithTheMostSpeech() {
        let sample = VoiceSample(
            samples: silence(seconds: 4) + tone(seconds: 10, level: 0.3) + silence(seconds: 3))
        let window = sample.bestWindow()
        #expect(window.count == 10 * rate)
        #expect(abs(window.lowerBound - 4 * rate) <= VoiceSample.frame)
        #expect(sample.issues(in: window).isEmpty)
    }

    @Test func shortRecordingsAreUsedWhole() {
        let sample = VoiceSample(samples: tone(seconds: 6, level: 0.3))
        #expect(sample.bestWindow() == 0..<sample.samples.count)
        #expect(sample.isLongEnough)
        #expect(!VoiceSample(samples: tone(seconds: 3, level: 0.3)).isLongEnough)
    }

    @Test func warnsAboutQuietClippedAndSilentAudio() {
        let quiet = VoiceSample(samples: tone(seconds: 6, level: 0.025))
        #expect(quiet.issues(in: 0..<quiet.samples.count) == [.tooQuiet])
        let loud = VoiceSample(samples: tone(seconds: 6, level: 1.4).map { min(max($0, -1), 1) })
        #expect(loud.issues(in: 0..<loud.samples.count).contains(.clipped))
        let gaps = VoiceSample(samples: tone(seconds: 2, level: 0.3) + silence(seconds: 6))
        #expect(gaps.issues(in: 0..<gaps.samples.count) == [.tooMuchSilence])
    }

    @Test func drawsANormalizedEnvelope() {
        let sample = VoiceSample(samples: tone(seconds: 1, level: 0.2) + silence(seconds: 1))
        let bars = sample.envelope(bars: 20)
        #expect(bars.count == 20)
        #expect(bars.max() == 1)
        #expect(bars.suffix(5).allSatisfy { $0 == 0 })
        #expect(VoiceSample(samples: []).envelope(bars: 10).isEmpty)
    }
}
