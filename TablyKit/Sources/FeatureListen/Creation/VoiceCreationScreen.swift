import FeatureCore
import PhotosUI
import SwiftUI
import TablyDesignSystem
import TablyDomain

#if !os(tvOS)
    public struct VoiceCreationScreen: View {
        @Environment(VoiceCreationModel.self) private var creation
        @Environment(\.dismiss) private var dismiss

        public init() {}

        public var body: some View {
            @Bindable var creation = creation
            GuideSheet(
                index: creation.step.rawValue, count: VoiceCreationModel.Step.allCases.count,
                isWorking: creation.isCreating,
                back: creation.canGoBack ? { creation.back() } : nil,
                primary: primary, secondary: secondary
            ) {
                GuidePage(verbatim: creation.title, message: creation.message) {
                    CreationArtwork()
                } content: {
                    CreationContent()
                }
            }
            .fileImporter(
                isPresented: $creation.isChoosingFile, allowedContentTypes: [.audio, .movie]
            ) { result in
                guard case .success(let url) = result else { return }
                Task { await creation.importFile(url) }
            }
            .alert(creation.failureTitle, isPresented: $creation.isShowingFailure) {
                Button(creation.okTitle, role: .cancel) {}
            } message: {
                Text(creation.failure ?? "")
            }
            .onDisappear { creation.close() }
        }

        private var primary: GuideAction {
            switch creation.step {
            case .source: GuideAction("Record") { Task { await creation.record() } }
            case .recording: GuideAction("Stop") { creation.stopRecording() }
            case .excerpt: GuideAction("Continue") { Task { await creation.next() } }
            case .consent:
                GuideAction("Continue", isEnabled: creation.hasConsent) {
                    Task { await creation.next() }
                }
            case .name:
                GuideAction("Create Voice", isEnabled: creation.canCreate) {
                    Task { await creation.next() }
                }
            case .done:
                GuideAction("Done") {
                    creation.stopPlayback()
                    dismiss()
                }
            }
        }

        private var secondary: GuideAction? {
            switch creation.step {
            case .source: GuideAction("Cancel") { dismiss() }
            case .excerpt: GuideAction("Start Over") { creation.startOver() }
            case .recording, .consent, .name, .done: nil
            }
        }
    }

    private struct CreationArtwork: View {
        @Environment(VoiceCreationModel.self) private var creation

        var body: some View {
            switch creation.step {
            case .recording: LevelMeter()
            case .excerpt: EmptyView()
            case .source, .consent, .name, .done: TablyAnimationView(.voices)
            }
        }
    }

    private struct CreationContent: View {
        @Environment(VoiceCreationModel.self) private var creation

        var body: some View {
            @Bindable var creation = creation
            switch creation.step {
            case .source:
                SourceChoices()
            case .recording:
                Text(creation.elapsedText)
                    .font(.headline.weight(.semibold))
                    .monospacedDigit()
                    .foregroundStyle(.secondary)
                    .contentTransition(.numericText(value: creation.elapsed))
            case .excerpt:
                VStack(spacing: .spaceL) {
                    ExcerptWaveform()
                    ExcerptDetails()
                }
            case .consent:
                Toggle(creation.consentTitle, isOn: $creation.hasConsent)
                    .font(.rowTitle)
                    .padding(.spaceL)
                    .contentSurface(in: .rect(cornerRadius: .radiusM))
            case .name:
                TextField(creation.nameTitle, text: $creation.name)
                    .font(.rowTitle)
                    .submitLabel(.done)
                    .padding(.spaceL)
                    .contentSurface(in: .capsule)
                    .disabled(creation.isCreating)
            case .done:
                PlaybackButton(title: creation.playTitle) { Task { await creation.playPreview() } }
            }
        }
    }

    private struct SourceChoices: View {
        @Environment(VoiceCreationModel.self) private var creation
        @State private var item: PhotosPickerItem?

        var body: some View {
            @Bindable var creation = creation
            HStack(spacing: .spaceM) {
                Button {
                    creation.isChoosingFile = true
                } label: {
                    SourceTile(title: "Files", symbol: "folder")
                }
                Button {
                    creation.isChoosingPhoto = true
                } label: {
                    SourceTile(title: "Photos", symbol: "photo.on.rectangle")
                }
            }
            .buttonStyle(.plain)
            .photosPicker(
                isPresented: $creation.isChoosingPhoto, selection: $item, matching: .videos
            )
            .disabled(creation.isLoading)
            .overlay {
                if creation.isLoading { ProgressView() }
            }
            .onChange(of: item) {
                guard let item else { return }
                self.item = nil
                Task {
                    guard let movie = try? await item.loadTransferable(type: PickedMovie.self)
                    else {
                        return
                    }
                    await creation.importFile(movie.url)
                    try? FileManager.default.removeItem(at: movie.url)
                }
            }
        }
    }

    private struct SourceTile: View {
        @Environment(\.appTint) private var appTint
        let title: LocalizedStringKey
        let symbol: String

        var body: some View {
            VStack(spacing: .spaceS) {
                SymbolBadge(symbol, color: appTint, size: .badgeM)
                Text(title).font(.rowTitle)
            }
            .frame(maxWidth: .infinity, minHeight: .ring)
            .padding(.vertical, .spaceS)
            .contentShape(.rect)
            .surface(in: .rect(cornerRadius: .radiusM), interactive: true)
        }
    }

    private struct LevelMeter: View {
        @Environment(VoiceCreationModel.self) private var creation
        @Environment(\.appTint) private var appTint
        @Environment(\.accessibilityReduceMotion) private var reduceMotion

        var body: some View {
            let levels = creation.levels
            let padding = Array(
                repeating: Float(0), count: VoiceCreationModel.meterLength - levels.count)
            HStack(alignment: .center, spacing: .space2XS) {
                ForEach(Array((padding + levels).enumerated()), id: \.offset) { _, level in
                    Capsule()
                        .fill(appTint.opacity(level > 0 ? 1 : .opacitySoft))
                        .frame(height: max(.spaceXS, CGFloat(level) * .ring))
                }
            }
            .frame(height: .ring)
            .animation(reduceMotion ? nil : .snappy, value: creation.levels)
        }
    }

    private struct ExcerptWaveform: View {
        @Environment(VoiceCreationModel.self) private var creation
        @Environment(\.appTint) private var appTint

        var body: some View {
            GeometryReader { proxy in
                HStack(alignment: .center, spacing: .spaceHairline) {
                    ForEach(Array(creation.bars.enumerated()), id: \.offset) { index, level in
                        Capsule()
                            .fill(
                                creation.isSelected(bar: index)
                                    ? AnyShapeStyle(appTint) : AnyShapeStyle(.quaternary)
                            )
                            .frame(height: max(.spaceXS, CGFloat(level) * proxy.size.height))
                    }
                }
                .frame(maxHeight: .infinity)
                .contentShape(.rect)
                .gesture(
                    DragGesture(minimumDistance: 0).onChanged { value in
                        let center = value.location.x / max(proxy.size.width, 1)
                        creation.moveWindow(to: center - creation.windowLength / 2)
                    })
            }
            .frame(height: .ring)
            .accessibilityElement()
            .accessibilityLabel(Text(creation.excerptText))
            .accessibilityAdjustableAction { direction in
                let step = creation.windowLength / 5
                switch direction {
                case .increment: creation.moveWindow(to: creation.windowStart + step)
                case .decrement: creation.moveWindow(to: creation.windowStart - step)
                @unknown default: break
                }
            }
        }
    }

    private struct ExcerptDetails: View {
        @Environment(VoiceCreationModel.self) private var creation

        var body: some View {
            VStack(alignment: .leading, spacing: .spaceM) {
                PlaybackButton(title: creation.playTitle) { creation.togglePlayback() }
                ForEach(creation.issues, id: \.self) { issue in
                    Label(creation.issueText(issue), systemImage: "exclamationmark.triangle")
                        .font(.rowDetail)
                        .foregroundStyle(.warning)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private struct PlaybackButton: View {
        @Environment(VoiceCreationModel.self) private var creation
        @Environment(\.appTint) private var appTint
        let title: String
        let action: () -> Void

        var body: some View {
            Button(action: action) {
                HStack(spacing: .spaceS) {
                    Image(systemName: creation.playSymbol)
                        .contentTransition(.symbolEffect(.replace))
                    Text(title)
                    Spacer(minLength: .spaceS)
                    if creation.step == .excerpt {
                        Text(creation.excerptText).foregroundStyle(Color.secondary)
                            .monospacedDigit()
                    }
                }
                .font(.rowTitle)
                .padding(.horizontal, .spaceL)
                .frame(maxWidth: .infinity, minHeight: .rowHeight)
                .contentShape(.capsule)
            }
            .buttonStyle(.plain)
            .foregroundStyle(appTint)
            .surface(in: .capsule, interactive: true)
        }
    }

    private nonisolated struct PickedMovie: Transferable {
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
