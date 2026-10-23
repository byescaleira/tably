import FeatureCore
import SwiftUI
import TablyDesignSystem
import TablyDomain

struct VoiceRow: View {
    @Environment(VoicesModel.self) private var voices
    let item: VoiceItem

    var body: some View {
        AdaptiveRow(spacing: .spaceS) {
            if item.state == .installed {
                Button {
                    voices.activate(item)
                } label: {
                    VoiceLabel(item: item)
                }
                .buttonStyle(.plain)
                .sensoryFeedback(.selection, trigger: item.isChosen)
            } else {
                VoiceLabel(item: item)
            }
            VoiceControls(item: item)
        }
        .contextMenu { VoiceMenu(item: item) }
        #if !os(tvOS)
            .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                if item.isInstalled {
                    Button(voices.deleteTitle, systemImage: "trash") {
                        voices.confirmDeletion(of: item)
                    }
                    .tint(.negative)
                }
            }
        #endif
    }
}

private struct VoiceControls: View {
    @Environment(VoicesModel.self) private var voices
    let item: VoiceItem

    var body: some View {
        HStack(spacing: .spaceS) {
            if item.voice != nil {
                VoiceIconButton(
                    title: voices.previewTitle(of: item), symbol: voices.previewSymbol(of: item)
                ) {
                    voices.togglePreview(item)
                }
            }
            if item.state == .installed {
                Button {
                    voices.activate(item)
                } label: {
                    SelectionMark(isSelected: item.isChosen)
                        .frame(minWidth: .rowHeight, minHeight: .rowHeight)
                        .contentShape(.rect)
                }
                .buttonStyle(.borderless)
                .accessibilityLabel(voices.actionTitle(of: item))
                .accessibilityAddTraits(item.isChosen ? .isSelected : [])
            } else {
                VoiceIconButton(
                    title: voices.actionTitle(of: item), symbol: voices.actionSymbol(of: item)
                ) {
                    voices.activate(item)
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
    let item: VoiceItem

    var body: some View {
        HStack(spacing: .spaceM) {
            if !dynamicTypeSize.isAccessibilitySize {
                SymbolBadge(voices.kindSymbol(item.kind), color: appTint, size: .badgeM)
            }
            VStack(alignment: .leading, spacing: .spaceHairline) {
                AdaptiveRow(spacing: .spaceS) {
                    Text(item.name).font(.rowTitle)
                    if item.isChosen {
                        Chip(voices.inUseTitle, color: appTint)
                            .transition(
                                reduceMotion ? .opacity : .scale.combined(with: .opacity))
                    }
                }
                Text(voices.detail(of: item)).font(.rowDetail).foregroundStyle(.secondary)
                VoiceStatus(item: item)
            }
            Spacer(minLength: .spaceS)
        }
        .animation(reduceMotion ? nil : .snappy, value: item.isChosen)
        .contentShape(.rect)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(voices.accessibilityLabel(of: item))
        .accessibilityAddTraits(item.isChosen ? .isSelected : [])
    }
}

private struct VoiceStatus: View {
    @Environment(VoicesModel.self) private var voices
    @Environment(\.appTint) private var appTint
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let item: VoiceItem

    var body: some View {
        switch item.state {
        case .downloading(let progress):
            VStack(alignment: .leading, spacing: .space2XS) {
                ProgressView(value: progress).tint(appTint)
                Text(voices.status(of: item)).font(.rowDetail).foregroundStyle(.secondary)
                    .monospacedDigit()
                    .contentTransition(.numericText(value: progress))
                    .animation(reduceMotion ? nil : .snappy, value: progress)
            }
        case .failed:
            Text(voices.status(of: item)).font(.rowDetail).foregroundStyle(.negative)
        case .update:
            Text(voices.status(of: item)).font(.rowDetail).foregroundStyle(appTint)
        case .available, .installed:
            Text(voices.status(of: item)).font(.rowDetail).foregroundStyle(.secondary)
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
    let item: VoiceItem

    var body: some View {
        if item.voice != nil {
            Button(voices.previewTitle(of: item), systemImage: voices.previewSymbol(of: item)) {
                voices.togglePreview(item)
            }
        }
        if !item.isChosen || item.state != .installed {
            Button(voices.actionTitle(of: item), systemImage: voices.actionSymbol(of: item)) {
                voices.activate(item)
            }
        }
        if item.isInstalled {
            Divider()
            Button(voices.deleteTitle, systemImage: "trash", role: .destructive) {
                voices.confirmDeletion(of: item)
            }
        }
    }
}
