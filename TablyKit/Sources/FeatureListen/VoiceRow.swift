import FeatureCore
import SwiftUI
import TablyDesignSystem
import TablyDomain

struct VoiceRow: View {
    @Environment(VoicesModel.self) private var voices
    let row: VoicesModel.Row

    var body: some View {
        AdaptiveRow(spacing: .spaceS) {
            if row.state.isReady {
                Button {
                    voices.activate(row)
                } label: {
                    VoiceLabel(row: row)
                }
                .buttonStyle(.plain)
                .sensoryFeedback(.selection, trigger: row.isChosen)
            } else {
                VoiceLabel(row: row)
            }
            VoiceControls(row: row)
        }
        .contextMenu { VoiceMenu(row: row) }
        #if !os(tvOS)
            .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                if voices.isOwn(row) {
                    Button(voices.deleteVoiceTitle, systemImage: "trash") {
                        voices.confirmVoiceDeletion(of: row)
                    }
                    .tint(.negative)
                    Button(voices.renameTitle, systemImage: "pencil") {
                        voices.startRenaming(row)
                    }
                } else if row.state.isReady {
                    Button(voices.deleteTitle, systemImage: "trash") {
                        voices.confirmDeletion(of: row)
                    }
                    .tint(.negative)
                }
            }
        #endif
    }
}

private struct VoiceControls: View {
    @Environment(VoicesModel.self) private var voices
    let row: VoicesModel.Row

    var body: some View {
        HStack(spacing: .spaceS) {
            if row.state.isReady {
                if voices.preparing == row.id {
                    Button {
                        voices.togglePreview(row)
                    } label: {
                        ProgressView()
                            .frame(minWidth: .rowHeight, minHeight: .rowHeight)
                            .contentShape(.rect)
                    }
                    .buttonStyle(.borderless)
                    .accessibilityLabel(voices.previewTitle(of: row))
                } else {
                    VoiceIconButton(
                        title: voices.previewTitle(of: row), symbol: voices.previewSymbol(of: row)
                    ) {
                        voices.togglePreview(row)
                    }
                }
                Button {
                    voices.activate(row)
                } label: {
                    SelectionMark(isSelected: row.isChosen)
                        .frame(minWidth: .rowHeight, minHeight: .rowHeight)
                        .contentShape(.rect)
                }
                .buttonStyle(.borderless)
                .accessibilityLabel(voices.actionTitle(of: row))
                .accessibilityAddTraits(row.isChosen ? .isSelected : [])
            } else {
                VoiceIconButton(
                    title: voices.actionTitle(of: row), symbol: voices.actionSymbol(of: row)
                ) {
                    voices.activate(row)
                }
            }
        }
    }
}

private struct VoiceLabel: View {
    @Environment(VoicesModel.self) private var voices
    @Environment(\.appTint) private var appTint
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let row: VoicesModel.Row

    var body: some View {
        HStack(spacing: .spaceM) {
            if !dynamicTypeSize.isAccessibilitySize {
                SymbolBadge(voices.kindSymbol(row.voice.kind), color: appTint, size: .badgeM)
            }
            VStack(alignment: .leading, spacing: .spaceHairline) {
                AdaptiveRow(spacing: .spaceS) {
                    Text(row.voice.name).font(.rowTitle)
                    if row.isChosen {
                        Chip(voices.inUseTitle, color: appTint)
                            .transition(
                                reduceMotion ? .opacity : .scale.combined(with: .opacity))
                    }
                }
                Text(voices.detail(of: row)).font(.rowDetail).foregroundStyle(.secondary)
                VoiceStatus(row: row)
            }
            Spacer(minLength: .spaceS)
        }
        .animation(reduceMotion ? nil : .snappy, value: row.isChosen)
        .contentShape(.rect)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(voices.accessibilityLabel(of: row))
        .accessibilityAddTraits(row.isChosen ? .isSelected : [])
    }
}

private struct VoiceStatus: View {
    @Environment(VoicesModel.self) private var voices
    @Environment(\.appTint) private var appTint
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let row: VoicesModel.Row

    var body: some View {
        switch row.state {
        case .downloading(let progress):
            VStack(alignment: .leading, spacing: .space2XS) {
                ProgressBar(value: progress, color: appTint)
                Text(voices.status(of: row)).font(.rowDetail).foregroundStyle(.secondary)
                    .monospacedDigit()
                    .contentTransition(.numericText(value: progress))
                    .animation(reduceMotion ? nil : .snappy, value: progress)
            }
        case .failed:
            Text(voices.status(of: row)).font(.rowDetail).foregroundStyle(.negative)
        case .missing, .ready:
            Text(voices.status(of: row)).font(.rowDetail).foregroundStyle(.secondary)
        }
    }
}

private struct VoiceIconButton: View {
    @Environment(\.appTint) private var appTint
    let title: String
    let symbol: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Label(title, systemImage: symbol)
                .labelStyle(.iconOnly)
                .font(.icon(.m))
                .foregroundStyle(appTint)
                .contentTransition(.symbolEffect(.replace))
                .frame(minWidth: .rowHeight, minHeight: .rowHeight)
                .contentShape(.rect)
        }
        .buttonStyle(.borderless)
    }
}

private struct VoiceMenu: View {
    @Environment(VoicesModel.self) private var voices
    let row: VoicesModel.Row

    var body: some View {
        if row.state.isReady {
            Button(voices.previewTitle(of: row), systemImage: voices.previewSymbol(of: row)) {
                voices.togglePreview(row)
            }
        }
        if !row.isChosen {
            Button(voices.actionTitle(of: row), systemImage: voices.actionSymbol(of: row)) {
                voices.activate(row)
            }
        }
        if voices.isOwn(row) {
            #if !os(tvOS)
                Button(voices.renameTitle, systemImage: "pencil") { voices.startRenaming(row) }
                Divider()
                Button(voices.deleteVoiceTitle, systemImage: "trash", role: .destructive) {
                    voices.confirmVoiceDeletion(of: row)
                }
            #endif
        } else if row.state.isReady {
            Divider()
            Button(voices.deleteTitle, systemImage: "trash", role: .destructive) {
                voices.confirmDeletion(of: row)
            }
        }
    }
}
