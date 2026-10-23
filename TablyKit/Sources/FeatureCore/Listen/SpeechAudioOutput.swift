import AVFoundation
import Foundation
import TablyDomain

@MainActor
public protocol SpeechAudioOutput: AnyObject {
    func schedule(_ frame: SpeechFrame, played: @escaping @MainActor () -> Void)
    func start()
    func pause()
    func reset()
    func end()
    func setRate(_ rate: Double)
}

@MainActor
public final class StreamAudioOutput: SpeechAudioOutput {
    private let engine = AVAudioEngine()
    private let node = AVAudioPlayerNode()
    private let pitch = AVAudioUnitTimePitch()
    private let format = AVAudioFormat(
        commonFormat: .pcmFormatFloat32, sampleRate: Double(SpeechFrame.sampleRate), channels: 1,
        interleaved: false)
    private var generation = 0

    public init() {
        engine.attach(node)
        engine.attach(pitch)
        try? engine.connectNode(node, to: pitch, format: format)
        try? engine.connectNode(pitch, to: engine.mainMixerNode, format: format)
    }

    public func schedule(_ frame: SpeechFrame, played: @escaping @MainActor () -> Void) {
        guard let format,
            let buffer = AVAudioPCMBuffer(
                pcmFormat: format, frameCapacity: AVAudioFrameCount(frame.samples.count)),
            let channel = buffer.floatChannelData?[0]
        else {
            played()
            return
        }
        buffer.frameLength = AVAudioFrameCount(frame.samples.count)
        frame.samples.withUnsafeBufferPointer { samples in
            guard let base = samples.baseAddress else { return }
            channel.update(from: base, count: samples.count)
        }
        let current = generation
        node.scheduleBuffer(buffer, completionCallbackType: .dataPlayedBack) { [weak self] _ in
            Task { @MainActor in
                guard let self, current == self.generation else { return }
                played()
            }
        }
    }

    public func start() {
        activateSession()
        if !engine.isRunning { try? engine.start() }
        try? node.playAudio()
    }

    public func pause() {
        node.pause()
    }

    public func reset() {
        generation += 1
        node.stop()
    }

    public func end() {
        reset()
        engine.stop()
        #if !os(macOS)
            try? AVAudioSession.sharedInstance().setActive(
                false, options: .notifyOthersOnDeactivation)
        #endif
    }

    public func setRate(_ rate: Double) {
        pitch.rate = Float(rate)
    }

    private func activateSession() {
        #if !os(macOS)
            try? AVAudioSession.sharedInstance().setCategory(.playback, mode: .spokenAudio)
            try? AVAudioSession.sharedInstance().setActive(true)
        #endif
    }
}
