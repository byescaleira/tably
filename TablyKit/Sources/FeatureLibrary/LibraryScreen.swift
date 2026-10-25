import FeatureCore
import SwiftUI
import TablyDesignSystem
import TablyDomain

public struct LibraryScreen: View {
    @Environment(LibraryModel.self) private var library

    public init() {}

    public var body: some View {
        @Bindable var library = library
        Group {
            if library.isEmpty {
                LibraryEmptyState()
            } else {
                List {
                    #if os(tvOS)
                        LibraryScopeSection()
                    #endif
                    LibraryItemsSection()
                    if library.shownScope == .saved { ProShowcaseSection(.library) }
                }
                .listStyle(.plain)
                .readableWidth()
            }
        }
        .fontDesign(.rounded)
        .navigationTitle(library.title)
        #if !os(tvOS)
            .toolbar { LibraryToolbar() }
        #endif
        .task(
            id: LibraryLoadKey(
                scope: library.shownScope, revision: library.revision,
                saved: library.savedRevision)
        ) {
            await library.load()
        }
        .sheet(isPresented: $library.isConfirmingClear) { ClearHistoryGuide() }
        .sheet(isPresented: $library.isConfirmingRemoveSaved) { RemoveSavedGuide() }
        .onChange(of: library.requestedScope, initial: true) { library.applyRequestedScope() }
    }
}

private struct LibraryLoadKey: Hashable {
    let scope: LibraryModel.Scope
    let revision: Int
    let saved: Int
}

private struct LibraryItemsSection: View {
    @Environment(LibraryModel.self) private var library

    var body: some View {
        Section {
            ForEach(library.items) { item in
                PublicationLink(
                    publication: item.publication, summary: library.summary(of: item),
                    removeTitle: library.removeTitle,
                    onRemove: { Task { await library.remove(item) } }
                )
                #if !os(tvOS)
                    .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                        Button(library.removeTitle, systemImage: "minus.circle", role: .destructive)
                        {
                            Task { await library.remove(item) }
                        }
                        .tint(.negative)
                    }
                #endif
            }
        } footer: {
            if let footer = library.footer {
                Text(footer).font(.footnote).foregroundStyle(.secondary)
            }
        }
    }
}

#if !os(tvOS)
    private struct LibraryToolbar: ToolbarContent {
        @Environment(LibraryModel.self) private var library

        var body: some ToolbarContent {
            @Bindable var library = library
            ToolbarItem(placement: .primaryAction) {
                Menu {
                    Picker(selection: $library.scope) {
                        ForEach(library.scopes) { scope in
                            Label(
                                LibraryModel.title(of: scope),
                                systemImage: LibraryModel.symbol(of: scope)
                            )
                            .tag(scope)
                        }
                    } label: {
                        Text(library.scopeTitle)
                    }
                    if library.shownScope == .read, !library.isEmpty {
                        Divider()
                        Button(library.clearTitle, systemImage: "trash", role: .destructive) {
                            library.confirmClear()
                        }
                    }
                    if library.shownScope == .saved, !library.isEmpty {
                        Divider()
                        Button(library.removeSavedTitle, systemImage: "trash", role: .destructive) {
                            library.confirmRemoveSaved()
                        }
                    }
                } label: {
                    Label(
                        LibraryModel.title(of: library.shownScope),
                        systemImage: LibraryModel.symbol(of: library.shownScope))
                }
                .tint(Color.primary)
                .sensoryFeedback(.selection, trigger: library.scope)
            }
        }
    }
#endif

#if os(tvOS)
    private struct LibraryScopeSection: View {
        @Environment(LibraryModel.self) private var library

        var body: some View {
            @Bindable var library = library
            Section {
            } header: {
                Picker(library.scopeTitle, selection: $library.scope) {
                    ForEach(library.scopes) { scope in
                        Text(LibraryModel.title(of: scope)).tag(scope)
                    }
                }
                .pickerStyle(.segmented)
                .labelsHidden()
                .textCase(nil)
            }
        }
    }
#endif

private struct LibraryEmptyState: View {
    @Environment(LibraryModel.self) private var library
    @Environment(\.pro) private var pro

    var body: some View {
        VStack(spacing: .spaceL) {
            #if os(tvOS)
                List { LibraryScopeSection() }.frame(maxHeight: .rowHeight * 2)
            #endif
            if library.shownScope == .saved, !pro.isPro {
                List { ProShowcaseSection(.library) }
            } else {
                EmptyStateView(title: library.emptyTitle, description: library.emptyMessage) {
                    PublicationRow(summary: library.example)
                }
            }
        }
        .frame(maxWidth: .readableColumn)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(.groupedBackground)
    }
}

private struct ClearHistoryGuide: View {
    @Environment(LibraryModel.self) private var library

    var body: some View {
        GuideSheet(
            index: 0, count: 1,
            primary: GuideAction("Clear History") { Task { await library.clearReads() } },
            secondary: GuideAction("Cancel") { library.isConfirmingClear = false }
        ) {
            GuidePage(verbatim: library.clearGuideTitle, message: library.clearGuideMessage) {
                TablyAnimationView(.posts)
            }
        }
    }
}

private struct RemoveSavedGuide: View {
    @Environment(LibraryModel.self) private var library

    var body: some View {
        GuideSheet(
            index: 0, count: 1,
            primary: GuideAction("Remove All") {
                Task { await library.removeAllSaved() }
            },
            secondary: GuideAction("Cancel") { library.isConfirmingRemoveSaved = false }
        ) {
            GuidePage(
                verbatim: library.removeSavedGuideTitle, message: library.removeSavedGuideMessage
            ) {
                TablyAnimationView(.offline)
            }
        }
    }
}
