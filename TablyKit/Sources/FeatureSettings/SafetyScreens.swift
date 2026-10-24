import FeatureCore
import SwiftUI
import TablyDesignSystem
import TablyDomain

struct ContentSafetySection: View {
    @Environment(LibraryState.self) private var library: LibraryState?

    var body: some View {
        if let library {
            Section {
                SettingsRow("Hidden Posts", symbol: "eye.slash", color: RetroColor.slate.color) {
                    SafetyListScreen(model: SafetyListModel(kind: .hidden, library: library))
                }
                SettingsRow(
                    "Blocked People", symbol: "person.crop.circle.badge.xmark",
                    color: RetroColor.cherry.color
                ) {
                    SafetyListScreen(model: SafetyListModel(kind: .blocked, library: library))
                }
                FiltersRow()
            } header: {
                Text("Content")
            } footer: {
                Text(
                    "Hide a post or block a person from the menu of a post, a comment or a profile."
                )
            }
        }
    }
}

struct SafetyListScreen: View {
    @State private var model: SafetyListModel

    init(model: SafetyListModel) {
        _model = State(initialValue: model)
    }

    var body: some View {
        List {
            Section {
                if model.isEmpty {
                    EmptySectionView(model.emptyTitle, animation: .block)
                } else if model.kind == .hidden {
                    ForEach(model.hidden, id: \.reference) { record in
                        HiddenRow(record: record)
                    }
                } else {
                    ForEach(model.blocked, id: \.username) { record in
                        BlockedRow(record: record)
                    }
                }
            } footer: {
                Text(model.footer)
            }
        }
        .readableWidth()
        .fontDesign(.rounded)
        .navigationTitle(model.title)
        #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
        #endif
        .environment(model)
        .task { await model.load() }
    }
}

private struct HiddenRow: View {
    @Environment(SafetyListModel.self) private var model
    @Environment(\.appTint) private var appTint
    let record: HiddenRecord

    var body: some View {
        PublicationRow(summary: model.summary(of: record))
            .contextMenu {
                Button(model.showAgainTitle, systemImage: "eye") {
                    Task { await model.showAgain(record) }
                }
            }
            #if !os(tvOS)
                .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                    Button(model.showAgainTitle, systemImage: "eye") {
                        Task { await model.showAgain(record) }
                    }
                    .tint(appTint)
                }
            #endif
            .accessibilityActions {
                Button(model.showAgainTitle) { Task { await model.showAgain(record) } }
            }
    }
}

private struct BlockedRow: View {
    @Environment(SafetyListModel.self) private var model
    @Environment(\.appTint) private var appTint
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    let record: BlockRecord

    var body: some View {
        AdaptiveRow(spacing: .spaceM) {
            HStack(spacing: .spaceM) {
                if !dynamicTypeSize.isAccessibilitySize {
                    Image(systemName: model.symbol(of: record))
                        .font(.icon(.l))
                        .symbolRenderingMode(.hierarchical)
                        .foregroundStyle(.secondary)
                        .accessibilityHidden(true)
                }
                VStack(alignment: .leading, spacing: .spaceHairline) {
                    Text(verbatim: model.handle(of: record)).font(.rowTitle)
                    Text(model.detail(of: record)).font(.rowDetail).foregroundStyle(.secondary)
                }
                Spacer(minLength: .spaceS)
            }
            Button(model.unblockTitle) { Task { await model.unblock(record) } }
                .buttonStyle(.borderless)
                .foregroundStyle(appTint)
                .font(.rowDetail.weight(.semibold))
                .frame(minHeight: .rowHeight)
        }
        .accessibilityElement(children: .combine)
        .accessibilityActions {
            Button(model.unblockTitle) { Task { await model.unblock(record) } }
        }
    }
}
