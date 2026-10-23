import FeatureCore
import SwiftUI
import TablyDesignSystem
import TablyDomain

public struct VoicesScreen: View {
    @Environment(VoicesModel.self) private var voices

    public init() {}

    public var body: some View {
        @Bindable var voices = voices
        AdaptiveList {
            VoicesHero()
            #if !os(tvOS)
                if !voices.isLoading { CreateVoiceSection() }
            #endif
            if voices.isLoading {
                VoicesPlaceholder()
            } else {
                ForEach(voices.shelves) { VoicesShelf(shelf: $0) }
            }
        }
        .fontDesign(.rounded)
        .navigationTitle(voices.title)
        #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
        #endif
        .task { await voices.load() }
        .onDisappear { voices.stopPreview() }
        .sheet(isPresented: $voices.isConfirmingDeletion) { VoiceDeletionGuide() }
        .sheet(isPresented: $voices.isConfirmingVoiceDeletion) { OwnVoiceDeletionGuide() }
        #if !os(tvOS)
            .sheet(isPresented: $voices.isCreatingVoice) {
                if let creation = voices.creation {
                    VoiceCreationScreen().environment(creation)
                }
            }
        #endif
        .alert(voices.renameTitle, isPresented: $voices.isRenaming) {
            TextField(voices.nameTitle, text: $voices.newName)
            Button(voices.cancelTitle, role: .cancel) {}
            Button(voices.saveTitle) { Task { await voices.saveName() } }
                .disabled(!voices.canSaveName)
        }
        .alert(voices.previewFailureTitle, isPresented: $voices.previewFailed) {
            Button(voices.okTitle, role: .cancel) {}
        } message: {
            Text(voices.previewFailureMessage)
        }
    }
}

private struct VoicesHero: View {
    @Environment(VoicesModel.self) private var voices
    @Environment(\.appTint) private var appTint
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        Section {
            VStack(alignment: .leading, spacing: .spaceM) {
                SymbolBadge("waveform", color: appTint, size: .badgeXL)
                    .symbolEffect(
                        .variableColor.iterative, options: .nonRepeating, isActive: !reduceMotion)
                Text(voices.heroTitle).font(.titleMedium)
                Text(voices.heroMessage).foregroundStyle(.secondary)
                Chip(voices.storageText, color: appTint)
                    .contentTransition(.numericText())
                    .animation(reduceMotion ? nil : .snappy, value: voices.storageText)
            }
            .padding(.vertical, .spaceS)
            .accessibilityElement(children: .combine)
        } footer: {
            Text(voices.footer)
        }
    }
}

private struct VoicesShelf: View {
    @Environment(VoicesModel.self) private var voices
    let shelf: VoicesModel.Shelf

    var body: some View {
        Section {
            ForEach(shelf.rows) { row in
                VoiceRow(row: row)
            }
        } header: {
            Text(voices.languageTitle(shelf.language))
        }
    }
}

private struct VoicesPlaceholder: View {
    @Environment(VoicesModel.self) private var voices

    var body: some View {
        Section {
            ForEach(voices.placeholders) { VoiceRow(row: $0) }
        }
        .loading(true)
        .disabled(true)
    }
}

private struct VoiceDeletionGuide: View {
    @Environment(VoicesModel.self) private var voices

    var body: some View {
        GuideSheet(
            index: 0, count: 1,
            primary: GuideAction("Remove Download") { Task { await voices.deleteConfirmed() } },
            secondary: GuideAction("Cancel") { voices.deletion = nil }
        ) {
            GuidePage(verbatim: voices.deletionTitle, message: voices.deletionMessage) {
                TablyAnimationView(.voices)
            }
        }
    }
}

private struct OwnVoiceDeletionGuide: View {
    @Environment(VoicesModel.self) private var voices

    var body: some View {
        GuideSheet(
            index: 0, count: 1,
            primary: GuideAction("Delete Voice") { Task { await voices.deleteVoiceConfirmed() } },
            secondary: GuideAction("Cancel") { voices.voiceDeletion = nil }
        ) {
            GuidePage(verbatim: voices.voiceDeletionTitle, message: voices.voiceDeletionMessage) {
                TablyAnimationView(.voices)
            }
        }
    }
}

#if !os(tvOS)
    private struct CreateVoiceSection: View {
        @Environment(VoicesModel.self) private var voices
        @Environment(\.appTint) private var appTint

        var body: some View {
            Section {
                Button {
                    voices.startCreation()
                } label: {
                    IconRow(
                        verbatim: voices.createVoiceTitle, detail: voices.createVoiceDetail,
                        symbol: "mic", color: appTint)
                }
                .buttonStyle(.plain)
                .disabled(!voices.canCreateVoice)
                .accessibilityIdentifier("voices.create")
            } footer: {
                Text(voices.creationFooter)
            }
        }
    }
#endif
