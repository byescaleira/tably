import Foundation
import Observation
import TablyDomain

@MainActor @Observable
public final class ListenPlayer {
    public enum Phase: Equatable, Sendable {
        case idle, loading, playing, paused, finished
        case failed(String)
    }

    public static let rates: [Double] = [0.75, 1, 1.25, 1.5, 2]

    public private(set) var script: SpeechScript?
    public private(set) var index = 0 {
        didSet { syncNowPlaying() }
    }
    public private(set) var phase = Phase.idle {
        didSet { syncNowPlaying() }
    }
    public var isPresented = false
    public var rate: Double {
        didSet {
            defaults.set(rate, forKey: Key.rate)
            output.setRate(rate)
            syncNowPlaying()
        }
    }
    public var readsComments: Bool {
        didSet {
            defaults.set(readsComments, forKey: Key.comments)
            applyCommentChoice()
        }
    }
    public let library: VoiceLibrary
    @ObservationIgnored private var restartsOnResume = false
    @ObservationIgnored private let output: any SpeechAudioOutput
    @ObservationIgnored private let defaults: UserDefaults
    @ObservationIgnored private var queued: [Int] = []
    @ObservationIgnored private var isStreamFinished = false
    @ObservationIgnored private var streamTask: Task<Void, Never>?
    @ObservationIgnored private var generation = 0
    @ObservationIgnored private let nowPlaying = NowPlaying()

    public init(
        library: VoiceLibrary, output: (any SpeechAudioOutput)? = nil,
        defaults: UserDefaults = .standard
    ) {
        self.library = library
        self.output = output ?? StreamAudioOutput()
        self.defaults = defaults
        let saved = defaults.double(forKey: Key.rate)
        rate = Self.rates.contains(saved) ? saved : 1
        readsComments = defaults.object(forKey: Key.comments) as? Bool ?? true
        self.output.setRate(rate)
    }

    public var hasComments: Bool { script?.firstComment != nil }

    public var lines: [SpeechLine] { Array(script?.lines.prefix(playableCount) ?? []) }

    var playableCount: Int {
        guard let script else { return 0 }
        return readsComments ? script.lines.count : script.firstComment ?? script.lines.count
    }

    public var currentLine: SpeechLine? {
        guard let lines = script?.lines, lines.indices.contains(index) else { return nil }
        return lines[index]
    }

    public var progress: Double {
        let count = playableCount
        guard count > 0 else { return 0 }
        return phase == .finished ? 1 : min(Double(index) / Double(count), 1)
    }

    public var isPlaying: Bool { phase == .playing || phase == .loading }

    public var isFailed: Bool {
        if case .failed = phase { true } else { false }
    }

    public func isPlaying(_ reference: PublicationReference) -> Bool {
        isListening(to: reference) && isPlaying
    }

    public func wasRead(_ line: SpeechLine) -> Bool { line.id < index }

    public func isListening(to reference: PublicationReference) -> Bool {
        script?.reference == reference && phase != .idle
    }

    public func canListen(_ script: SpeechScript) -> Bool {
        script.languages.contains { voice(for: $0) != nil }
    }

    public func start(_ script: SpeechScript) async -> Bool {
        if !library.isLoaded { await library.load() }
        guard canListen(script) else { return false }
        await listen(script)
        return true
    }

    public func listen(_ script: SpeechScript, from line: Int = 0) async {
        if !library.isLoaded { await library.load() }
        attachRemoteControls()
        if self.script?.id == script.id, phase != .idle, phase != .finished {
            toggle()
            return
        }
        self.script = script
        play(from: line)
    }

    public func prepare(_ script: SpeechScript) async {
        if !library.isLoaded { await library.load() }
        guard let language = script.lines.first?.language, canListen(script) else { return }
        await library.warmUp(language)
    }

    public func toggle() {
        switch phase {
        case .playing, .loading:
            output.pause()
            phase = .paused
        case .paused where restartsOnResume:
            if index < playableCount { play(from: index) } else { phase = .finished }
        case .paused:
            output.start()
            phase = queued.isEmpty ? (isStreamFinished ? .finished : .loading) : .playing
        case .finished:
            play(from: 0)
        case .failed:
            play(from: index)
        case .idle:
            break
        }
    }

    public func pause() {
        if isPlaying { toggle() }
    }

    public func resume() {
        if phase == .paused || phase == .finished { toggle() }
    }

    public func next() {
        guard index + 1 < playableCount else { return }
        jump(to: index + 1)
    }

    public func previous() {
        jump(to: max(index - 1, 0))
    }

    public func jump(to line: Int) {
        guard line >= 0, line < playableCount else { return }
        play(from: line)
    }

    public func stop() {
        streamTask?.cancel()
        streamTask = nil
        output.end()
        generation += 1
        queued = []
        script = nil
        index = 0
        phase = .idle
        isPresented = false
    }

    private func play(from line: Int) {
        guard let script, line >= 0, line < playableCount else { return }
        restartsOnResume = false
        streamTask?.cancel()
        output.reset()
        generation += 1
        let current = generation
        queued = []
        isStreamFinished = false
        index = line
        let requests = script.lines[line..<playableCount].compactMap { line in
            voice(for: line.language).map {
                SpeechRequest(line: line.id, text: line.text, voice: $0)
            }
        }
        guard !requests.isEmpty else {
            phase = .failed(failureMessage(hasVoice: false))
            return
        }
        phase = .loading
        let stream = library.stream(requests)
        streamTask = Task { [weak self] in
            do {
                for try await frame in stream {
                    guard let self, current == generation else { return }
                    enqueue(frame, generation: current)
                }
                guard let self, current == generation else { return }
                isStreamFinished = true
                if queued.isEmpty { phase = .finished }
            } catch {
                guard let self, current == generation, !(error is CancellationError) else {
                    return
                }
                phase = .failed(failureMessage(hasVoice: true))
            }
        }
    }

    private func enqueue(_ frame: SpeechFrame, generation current: Int) {
        queued.append(frame.line)
        output.schedule(frame) { [weak self] in self?.played(generation: current) }
        if phase == .loading {
            if let first = queued.first, first != index { index = first }
            phase = .playing
            output.start()
        }
    }

    private func played(generation current: Int) {
        guard current == generation, !queued.isEmpty else { return }
        queued.removeFirst()
        if let next = queued.first {
            if next != index { index = next }
        } else if isStreamFinished {
            phase = .finished
        } else if phase == .playing {
            phase = .loading
        }
    }

    private func attachRemoteControls() {
        nowPlaying.attach(
            NowPlaying.Actions(
                play: { [weak self] in self?.resume() },
                pause: { [weak self] in self?.pause() },
                toggle: { [weak self] in self?.toggle() },
                next: { [weak self] in self?.next() },
                previous: { [weak self] in self?.previous() }))
    }

    private func syncNowPlaying() {
        nowPlaying.update(
            script: phase == .idle ? nil : script, index: index, count: playableCount,
            isPlaying: phase == .playing, rate: rate)
    }

    private func voice(for language: VoiceLanguage) -> Voice? {
        if library.model(for: language).isReady, let voice = library.chosenVoice(for: language) {
            return voice
        }
        return library.readyLanguages.lazy.compactMap { self.library.chosenVoice(for: $0) }.first
    }

    private func failureMessage(hasVoice: Bool) -> String {
        hasVoice
            ? String(appLocalized: "Couldn't read this part. Try again.")
            : String(appLocalized: "Download a voice in Voices to listen to posts.")
    }

    private func applyCommentChoice() {
        guard script != nil, phase != .idle else { return }
        guard index < playableCount else {
            streamTask?.cancel()
            output.reset()
            generation += 1
            queued = []
            index = max(playableCount - 1, 0)
            phase = .finished
            return
        }
        switch phase {
        case .playing, .loading: play(from: index)
        case .paused: restartsOnResume = true
        case .idle, .finished, .failed: break
        }
    }

    private enum Key {
        static let comments = "tably.listen.comments"
        static let rate = "tably.listen.rate"
    }
}
