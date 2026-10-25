import Foundation

public struct VoiceSample: Sendable {
    public enum Issue: String, CaseIterable, Hashable, Sendable {
        case tooQuiet, clipped, tooMuchSilence
    }

    public static let rate = 24_000
    static let frame = rate / 20
    static let speechLevel: Float = 0.02
    static let quietLevel: Float = 0.03
    static let clipLevel: Float = 0.99
    static let clipShare = 0.005
    static let speechShare = 0.6

    public let samples: [Float]

    public init(samples: [Float]) {
        self.samples = samples
    }

    public var duration: TimeInterval { Double(samples.count) / Double(Self.rate) }

    public var isLongEnough: Bool { duration >= OwnVoice.minimumDuration }

    public func envelope(bars: Int) -> [Float] {
        guard bars > 0, !samples.isEmpty else { return [] }
        let size = max(samples.count / bars, 1)
        let peaks = stride(from: 0, to: samples.count, by: size).prefix(bars).map { start in
            samples[start..<min(start + size, samples.count)].reduce(0) { max($0, abs($1)) }
        }
        let loudest = peaks.max() ?? 0
        return loudest > 0 ? peaks.map { $0 / loudest } : peaks
    }

    public func bestWindow(seconds: TimeInterval = OwnVoice.maximumDuration) -> Range<Int> {
        let length = min(Int(seconds * Double(Self.rate)), samples.count)
        guard length < samples.count else { return 0..<samples.count }
        let speech = frameLevels().map { $0 >= Self.speechLevel ? 1 : 0 }
        let window = max(length / Self.frame, 1)
        guard speech.count > window else { return 0..<length }
        var count = speech.prefix(window).reduce(0, +)
        var best = (start: 0, count: count)
        for start in 1...(speech.count - window) {
            count += speech[start + window - 1] - speech[start - 1]
            if count > best.count { best = (start, count) }
        }
        let first = min(best.start * Self.frame, samples.count - length)
        return first..<(first + length)
    }

    public func issues(in range: Range<Int>) -> Set<Issue> {
        let clamped = range.clamped(to: 0..<samples.count)
        guard !clamped.isEmpty else { return [.tooQuiet] }
        let part = VoiceSample(samples: Array(samples[clamped]))
        let levels = part.frameLevels()
        var found: Set<Issue> = []
        let speaking = levels.filter { $0 >= Self.speechLevel }
        let level = speaking.isEmpty ? 0 : speaking.reduce(0, +) / Float(speaking.count)
        if level < Self.quietLevel { found.insert(.tooQuiet) }
        let clipped = part.samples.lazy.filter { abs($0) >= Self.clipLevel }.count
        if Double(clipped) / Double(part.samples.count) > Self.clipShare { found.insert(.clipped) }
        if !found.contains(.tooQuiet),
            Double(speaking.count) / Double(max(levels.count, 1)) < Self.speechShare
        {
            found.insert(.tooMuchSilence)
        }
        return found
    }

    public func excerpt(_ range: Range<Int>) -> [Float] {
        Array(samples[range.clamped(to: 0..<samples.count)])
    }

    func frameLevels() -> [Float] {
        stride(from: 0, to: samples.count, by: Self.frame).map { start in
            let slice = samples[start..<min(start + Self.frame, samples.count)]
            let energy = slice.reduce(0) { $0 + $1 * $1 } / Float(slice.count)
            return energy.squareRoot()
        }
    }
}
