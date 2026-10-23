import FeatureCore
import SwiftUI
import TablyDesignSystem
import TablyDomain

public struct VoicesScreen: View {
    @Environment(VoicesModel.self) private var voices

    public init() {}

    public var body: some View {
        @Bindable var voices = voices
        Group {
            if voices.failure != nil {
                VoicesFailure()
            } else {
                AdaptiveList {
                    VoicesHero()
                    if voices.isLoading {
                        VoicesPlaceholder()
                    } else {
                        ForEach(voices.shelves) { VoicesShelf(shelf: $0) }
                    }
                }
                .refreshable { await voices.refresh() }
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
            ForEach(shelf.items) { item in
                VoiceRow(item: item)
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
            ForEach(voices.placeholders) { VoiceRow(item: $0) }
        }
        .loading(true)
        .disabled(true)
    }
}

private struct VoicesFailure: View {
    @Environment(VoicesModel.self) private var voices

    var body: some View {
        EmptyStateView(
            title: voices.failureTitle, description: voices.failure ?? "",
            actionTitle: voices.retryTitle,
            action: { Task { await voices.refresh() } }
        ) {
            VoiceRow(item: voices.failurePlaceholder).disabled(true)
        }
        .background(.groupedBackground)
    }
}

private struct VoiceDeletionGuide: View {
    @Environment(VoicesModel.self) private var voices

    var body: some View {
        GuideSheet(
            index: 0, count: 1,
            primary: GuideAction("Delete") { Task { await voices.deleteConfirmed() } },
            secondary: GuideAction("Cancel") { voices.deletion = nil }
        ) {
            GuidePage(verbatim: voices.deletionTitle, message: voices.deletionMessage) {
                TablyAnimationView(.voices)
            }
        }
    }
}
