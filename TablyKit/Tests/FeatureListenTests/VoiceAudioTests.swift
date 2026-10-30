#if !os(tvOS)
    import AVFoundation
    import Synchronization
    import Testing

    @testable import FeatureListen

    struct VoiceAudioTests {
        @Test func theTapRunsOffTheMainActor() async throws {
            let format = try #require(
                AVAudioFormat(standardFormatWithSampleRate: 48_000, channels: 1))
            let buffer = try #require(AVAudioPCMBuffer(pcmFormat: format, frameCapacity: 64))
            buffer.frameLength = 64
            let received = Mutex(0)
            let block = VoiceAudio.tap { chunk in
                received.withLock { $0 = Int(chunk.frameLength) }
            }
            await Task.detached { block(buffer, AVAudioTime(sampleTime: 0, atRate: 48_000)) }.value
            #expect(received.withLock { $0 } == 64)
        }

        @Test func theLevelOfSilenceIsZero() {
            #expect(VoiceAudio.level(of: []) == 0)
            #expect(VoiceAudio.level(of: [0, 0, 0]) == 0)
        }
    }
#endif
