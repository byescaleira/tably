import FeatureCore
import SwiftUI
import TablyDesignSystem
import TablyDomain

public struct ManageSourcesScreen: View {
    @Environment(ManageSourcesModel.self) private var model
    @Environment(\.pro) private var pro

    public init() {}

    public var body: some View {
        @Bindable var model = model
        List {
            Section {
                if model.sources.isEmpty {
                    EmptySectionView(model.emptyTitle, animation: .posts)
                } else {
                    ForEach(model.sources) { SourceRow(source: $0) }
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
        .task { await model.start() }
        #if !os(tvOS)
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button(model.addTitle, systemImage: "plus") {
                        if model.canAdd { model.isAdding = true } else { pro.present() }
                    }
                    .tint(Color.primary)
                    .accessibilityHint(model.addHint)
                    .accessibilityValue(model.canAdd ? "" : pro.requirement)
                }
            }
            .sheet(isPresented: $model.isAdding) {
                ModelHost(AddSourceModel(library: model.library, isPro: { model.isProOn })) {
                    AddSourceScreen()
                }
            }
        #endif
    }
}

private struct SourceRow: View {
    @Environment(ManageSourcesModel.self) private var model
    @Environment(\.appTint) private var appTint
    let source: Source

    var body: some View {
        AdaptiveRow(spacing: .spaceM) {
            SymbolBadge("dot.radiowaves.up.forward", color: appTint)
            VStack(alignment: .leading, spacing: .spaceHairline) {
                Text(verbatim: source.title).font(.rowTitle)
                Text(model.detail(of: source)).font(.rowDetail).foregroundStyle(.secondary)
            }
        }
        .accessibilityElement(children: .combine)
        #if !os(tvOS)
            .swipeActions {
                Button(model.removeTitle, systemImage: "trash", role: .destructive) {
                    Task { await model.remove(source) }
                }
            }
            .contextMenu {
                Button(model.removeTitle, systemImage: "trash", role: .destructive) {
                    Task { await model.remove(source) }
                }
            }
            .accessibilityActions {
                Button(model.removeTitle) { Task { await model.remove(source) } }
            }
        #endif
    }
}
