import CoreTransferable
import FeatureCore
import Foundation
import Observation
import PhotosUI
import SwiftUI
import TablyDomain

#if !os(tvOS)
    @MainActor @Observable
    public final class VoiceCreationModel {
        public enum Step: Int, CaseIterable, Hashable, Sendable {
            case source, recording, excerpt, consent, name, done
        }

        public static let longestRecording: TimeInterval = 15
        static let meterLength = 28
        static let barCount = 48

        public let library: VoiceLibrary
        public private(set) var step = Step.source
        public private(set) var sample: VoiceSample?
        public private(set) var window: Range<Int> = 0..<0
        public private(set) var levels: [Float] = []
        public private(set) var elapsed: TimeInterval = 0
        public private(set) var isRecording = false
        public private(set) var isLoading = false
        public private(set) var isCreating = false
        public private(set) var isPlaying = false
        public private(set) var created: OwnVoice?
        public private(set) var failure: String?
        public var hasConsent = false
        public var name = ""
        public var isChoosingFile = false
        public var isChoosingPhoto = false
        @ObservationIgnored private let recorder: any VoiceRecording
        @ObservationIgnored private let importer: any VoiceImporting
        @ObservationIgnored private let player: any PreviewPlaying
        @ObservationIgnored private var clock: Task<Void, Never>?
        @ObservationIgnored private var started = Date.now

        public init(
            library: VoiceLibrary, recorder: (any VoiceRecording)? = nil,
            importer: (any VoiceImporting)? = nil, player: (any PreviewPlaying)? = nil
        ) {
            self.library = library
            self.recorder = recorder ?? Self.defaultRecorder()
            self.importer = importer ?? MediaImporter()
            self.player = player ?? AudioPreviewPlayer()
            name = String(appLocalized: "My Voice")
        }

        public var isShowingFailure: Bool {
            get { failure != nil }
            set { if !newValue { failure = nil } }
        }

        public private(set) var bars: [Float] = []
        public private(set) var issues: [VoiceSample.Issue] = []

        public var windowStart: Double {
            guard let count = sample?.samples.count, count > 0 else { return 0 }
            return Double(window.lowerBound) / Double(count)
        }

        public var windowLength: Double {
            guard let count = sample?.samples.count, count > 0 else { return 0 }
            return Double(window.count) / Double(count)
        }

        public var canGoBack: Bool {
            [.excerpt, .consent, .name].contains(step) && !isCreating
        }

        public var trimmedName: String { name.trimmingCharacters(in: .whitespacesAndNewlines) }

        public var canCreate: Bool {
            !trimmedName.isEmpty && trimmedName.count <= OwnVoice.nameLimit && !isCreating
        }

        public var meterLevels: [Float] {
            Array(repeating: 0, count: max(Self.meterLength - levels.count, 0)) + levels
        }

        public func dragWindow(at location: Double, width: Double) {
            moveWindow(to: location / max(width, 1) - windowLength / 2)
        }

        public func isSelected(bar index: Int) -> Bool {
            let position = (Double(index) + 0.5) / Double(Self.barCount)
            return position >= windowStart && position <= windowStart + windowLength
        }

        public func record() async {
            stopPlayback()
            levels = []
            elapsed = 0
            step = .recording
            do {
                try await recorder.start { [weak self] level in self?.meter(level) }
                isRecording = true
                started = .now
                clock = Task { [weak self] in
                    while !Task.isCancelled {
                        try? await Task.sleep(for: .milliseconds(100))
                        guard let self, isRecording else { return }
                        elapsed = Date.now.timeIntervalSince(started)
                        if elapsed >= Self.longestRecording { stopRecording() }
                    }
                }
            } catch {
                step = .source
                failure = Self.message(for: error, fallback: microphoneFailure)
            }
        }

        public func stopRecording() {
            guard isRecording else { return }
            isRecording = false
            clock?.cancel()
            use(recorder.stop())
        }

        public func importFile(_ url: URL) async {
            stopPlayback()
            isLoading = true
            defer { isLoading = false }
            do {
                use(try await importer.samples(from: url))
            } catch {
                failure = Self.message(for: error, fallback: importFailure)
            }
        }

        public func moveWindow(to start: Double) {
            guard let sample, !window.isEmpty else { return }
            let count = sample.samples.count
            let first = Int((start * Double(count)).rounded())
            let clamped = min(max(first, 0), count - window.count)
            window = clamped..<(clamped + window.count)
            updateIssues()
        }

        public func next() async {
            switch step {
            case .source, .recording:
                break
            case .excerpt:
                stopPlayback()
                step = .consent
            case .consent:
                if hasConsent { step = .name }
            case .name:
                await create()
            case .done:
                stopPlayback()
            }
        }

        public func back() {
            stopPlayback()
            switch step {
            case .excerpt: step = .source
            case .consent: step = .excerpt
            case .name: step = .consent
            case .source, .recording, .done: break
            }
        }

        public func startOver() {
            stopPlayback()
            sample = nil
            bars = []
            issues = []
            window = 0..<0
            step = .source
        }

        public func importPhoto(_ item: PhotosPickerItem) async {
            stopPlayback()
            isLoading = true
            defer { isLoading = false }
            guard let movie = try? await item.loadTransferable(type: PickedMovie.self) else {
                failure = importFailure
                return
            }
            defer { try? FileManager.default.removeItem(at: movie.url) }
            do {
                use(try await importer.samples(from: movie.url))
            } catch {
                failure = Self.message(for: error, fallback: importFailure)
            }
        }

        public func togglePlayback() {
            if isPlaying {
                stopPlayback()
                return
            }
            guard let sample else { return }
            isPlaying = true
            player.play(WaveFile.data(from: sample.excerpt(window))) { [weak self] _ in
                self?.isPlaying = false
            }
        }

        public func playPreview() async {
            stopPlayback()
            guard let voice = created?.voices.first else { return }
            isPlaying = true
            do {
                let clip = try await library.speak(
                    VoicesModel.previewText(for: voice.language), with: voice)
                player.play(clip.audio) { [weak self] _ in self?.isPlaying = false }
            } catch {
                isPlaying = false
            }
        }

        public func stopPlayback() {
            player.stop()
            isPlaying = false
        }

        public func close() {
            if isRecording {
                isRecording = false
                clock?.cancel()
                _ = recorder.stop()
            }
            stopPlayback()
        }

        private func create() async {
            guard canCreate, let sample else { return }
            isCreating = true
            defer { isCreating = false }
            do {
                created = try await library.createVoice(
                    named: trimmedName, reference: sample.excerpt(window))
                step = .done
                await playPreview()
            } catch {
                failure = Self.message(for: error, fallback: creationFailure)
            }
        }

        private func use(_ samples: [Float]) {
            let candidate = VoiceSample(samples: samples)
            guard candidate.isLongEnough else {
                step = .source
                failure = tooShortMessage
                return
            }
            sample = candidate
            bars = candidate.envelope(bars: Self.barCount)
            window = candidate.bestWindow()
            updateIssues()
            step = .excerpt
        }

        private func updateIssues() {
            guard let sample else { return }
            let found = sample.issues(in: window)
            issues = VoiceSample.Issue.allCases.filter(found.contains)
        }

        private func meter(_ level: Float) {
            levels.append(min(level * 6, 1))
            if levels.count > Self.meterLength {
                levels.removeFirst(levels.count - Self.meterLength)
            }
        }

        private static func message(for error: any Error, fallback: String) -> String {
            if let error = error as? TablyError, error == .offline {
                return error.errorDescription ?? fallback
            }
            return fallback
        }

        private static func defaultRecorder() -> any VoiceRecording {
            #if DEBUG
                if UserDefaults.standard.bool(forKey: "tably.developer.sampleRecording") {
                    return SampleRecorder()
                }
            #endif
            return MicrophoneRecorder()
        }
    }

    nonisolated struct PickedMovie: Transferable {
        let url: URL

        static var transferRepresentation: some TransferRepresentation {
            FileRepresentation(importedContentType: .movie) { received in
                let copy = FileManager.default.temporaryDirectory.appending(
                    path: "\(UUID().uuidString).\(received.file.pathExtension)")
                try FileManager.default.copyItem(at: received.file, to: copy)
                return PickedMovie(url: copy)
            }
        }
    }
#endif
