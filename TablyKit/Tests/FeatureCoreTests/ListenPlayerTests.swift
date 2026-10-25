import Foundation
import TablyDomain
import TablyMarkdown
import Testing

@testable import FeatureCore

@MainActor
private final class FakeAudioOutput: SpeechAudioOutput {
    private(set) var scheduled: [Int] = []
    private(set) var isRunning = false
    private(set) var ended = false
    private(set) var rate = 1.0
    private var pending: [@MainActor () -> Void] = []

    func schedule(_ frame: SpeechFrame, played: @escaping @MainActor () -> Void) {
        scheduled.append(frame.line)
        pending.append(played)
    }

    func start() { isRunning = true }
    func pause() { isRunning = false }
    func reset() {
        pending = []
        scheduled = []
    }
    func end() {
        reset()
        ended = true
    }
    func setRate(_ rate: Double) { self.rate = rate }

    func playNext() {
        guard !pending.isEmpty else { return }
        pending.removeFirst()()
    }
}

@MainActor
struct ListenPlayerTests {
    private let output = FakeAudioOutput()
    private let defaults = UserDefaults(suiteName: UUID().uuidString) ?? .standard
    private let voice = Voice(
        id: "tabby-pt-BR", name: "Tabby", language: .portuguese, kind: .standard,
        file: URL(filePath: "/voices/pt.bin"))

    private func player(ready: Bool = true) -> (ListenPlayer, MemorySpeechEngine) {
        let engine = MemorySpeechEngine(ready: ready ? [.portuguese: 900] : [:])
        let library = VoiceLibrary(
            store: MemoryVoiceStore([voice]), engine: engine, defaults: defaults)
        return (ListenPlayer(library: library, output: output, defaults: defaults), engine)
    }

    private var script: SpeechScript {
        SpeechScript(
            reference: PublicationReference(username: "ana", slug: "post"),
            title: "Como aprendi Swift em 30 dias", author: "ana",
            document: MarkdownParser.parse(
                "Primeira frase do post, bem simples. Segunda frase do mesmo parágrafo."))
    }

    private func waitForFrames(_ count: Int) async {
        while output.scheduled.count < count { await Task.yield() }
    }

    @Test func streamsEveryLineAndFollowsWhatIsPlaying() async {
        let (player, engine) = player()
        let lines = script.lines.count
        #expect(await player.start(script))
        await waitForFrames(lines)
        #expect(player.phase == .playing)
        #expect(output.isRunning)
        #expect(output.scheduled == Array(0..<lines))
        #expect(engine.spoken.first == "Como aprendi Swift em 30 dias")
        for expected in 1..<lines {
            output.playNext()
            #expect(player.index == expected)
        }
        while player.phase != .finished {
            output.playNext()
            await Task.yield()
        }
        #expect(player.progress == 1)
    }

    @Test func pausesResumesAndJumps() async {
        let (player, _) = player()
        _ = await player.start(script)
        await waitForFrames(script.lines.count)
        player.toggle()
        #expect(player.phase == .paused)
        #expect(!output.isRunning)
        player.toggle()
        #expect(player.phase == .playing)
        player.jump(to: 3)
        #expect(player.index == 3)
        #expect(player.wasRead(script.lines[2]))
        #expect(!player.wasRead(script.lines[3]))
        await waitForFrames(script.lines.count - 3)
        #expect(output.scheduled.first == 3)
        #expect(player.currentLine?.text == "Segunda frase do mesmo parágrafo.")
    }

    @Test func listeningToTheSamePostAgainTogglesIt() async {
        let (player, _) = player()
        _ = await player.start(script)
        await waitForFrames(script.lines.count)
        _ = await player.start(script)
        #expect(player.phase == .paused)
        #expect(player.isListening(to: script.reference))
        #expect(!player.isPlaying(script.reference))
    }

    @Test func withoutADownloadedVoiceItAsksForOne() async {
        let (player, _) = player(ready: false)
        #expect(await !player.start(script))
        #expect(player.script == nil)
    }

    @Test func aFailedStreamShowsItsReason() async {
        let (player, engine) = player()
        engine.fail(with: .onFetch)
        _ = await player.start(script)
        while case .loading = player.phase { await Task.yield() }
        #expect(player.phase == .failed("Couldn't read this part. Try again."))
        #expect(player.isFailed)
    }

    @Test func speedIsRememberedAndApplied() {
        let (player, _) = player()
        player.rate = 1.5
        #expect(output.rate == 1.5)
        let reopened = ListenPlayer(
            library: VoiceLibrary(
                store: MemoryVoiceStore([voice]), engine: MemorySpeechEngine(),
                defaults: defaults),
            output: output, defaults: defaults)
        #expect(reopened.rate == 1.5)
    }

    @Test func stopEndsTheAudioAndClearsThePlayer() async {
        let (player, _) = player()
        _ = await player.start(script)
        await waitForFrames(script.lines.count)
        player.isPresented = true
        player.stop()
        #expect(output.ended)
        #expect(player.script == nil)
        #expect(player.phase == .idle)
        #expect(!player.isPresented)
    }

    private var scriptWithComments: SpeechScript {
        SpeechScript(
            reference: PublicationReference(username: "ana", slug: "post"),
            title: "Como aprendi Swift em 30 dias", author: "ana",
            document: MarkdownParser.parse("Primeira frase do post, bem simples."),
            comments: [
                SpeechComment(
                    author: "bia", isReply: false,
                    document: MarkdownParser.parse("Gostei muito do post, obrigado."))
            ])
    }

    @Test func commentsCanBeLeftOutAndTheChoiceIsRemembered() async {
        let (player, _) = player()
        player.readsComments = false
        let script = scriptWithComments
        let postLines = script.firstComment ?? 0
        #expect(await player.start(script))
        await waitForFrames(postLines)
        #expect(output.scheduled == Array(0..<postLines))
        #expect(player.hasComments)
        #expect(player.lines.count == postLines)
        let reopened = ListenPlayer(
            library: player.library, output: FakeAudioOutput(), defaults: defaults)
        #expect(!reopened.readsComments)
    }

    @Test func turningCommentsOnWhilePlayingReadsThemToo() async {
        let (player, _) = player()
        player.readsComments = false
        let script = scriptWithComments
        _ = await player.start(script)
        await waitForFrames(script.firstComment ?? 0)
        player.readsComments = true
        await waitForFrames(script.lines.count)
        #expect(output.scheduled == Array(0..<script.lines.count))
        #expect(player.lines.count == script.lines.count)
    }

    @Test func turningCommentsOffInsideThemEndsAtThePost() async {
        let (player, _) = player()
        let script = scriptWithComments
        let postLines = script.firstComment ?? 0
        _ = await player.start(script)
        await waitForFrames(script.lines.count)
        player.jump(to: script.lines.count - 1)
        player.toggle()
        player.readsComments = false
        #expect(player.phase == .finished)
        #expect(player.index == postLines - 1)
        #expect(player.progress == 1)
    }
}
