import FeatureCore
import SwiftUI
import TablyDesignSystem
import TablyDomain

public struct PersonScreen: View {
    @Environment(PersonModel.self) private var person

    public init() {}

    public var body: some View {
        Group {
            if person.showsEmptyState {
                PersonEmptyState()
            } else {
                List {
                    PersonHeroSection()
                    #if os(tvOS)
                        PersonScopeSection()
                    #endif
                    PersonPublicationsSection()
                    PersonFooterSection()
                }
                .listStyle(.plain)
                .readableWidth()
            }
        }
        .fontDesign(.rounded)
        .refreshable { await person.reload() }
        .task(id: person.scope) { await person.start() }
        .navigationTitle(person.username)
        #if !os(tvOS)
            .toolbar { PersonToolbar() }
        #endif
    }
}

private struct PersonHeroSection: View {
    @Environment(PersonModel.self) private var person

    var body: some View {
        Section {
            if person.showsHero {
                PersonHero()
                    .modifier(HiddenSeparator(edges: .all))
            }
            if person.hasBio, let bio = person.bio {
                MarkdownView(bio)
                    .padding(.vertical, .spaceXS)
                    .modifier(HiddenSeparator(edges: .top))
            }
            if let note = person.balanceFooter {
                Text(note)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .modifier(HiddenSeparator(edges: .top))
            }
        }
    }
}

private struct HiddenSeparator: ViewModifier {
    let edges: VerticalEdge.Set

    func body(content: Content) -> some View {
        #if os(tvOS)
            content
        #else
            content.listRowSeparator(.hidden, edges: edges)
        #endif
    }
}

private struct PersonHero: View {
    @Environment(PersonModel.self) private var person
    @Environment(\.appTint) private var appTint

    var body: some View {
        AdaptiveRow(spacing: .spaceL) {
            Image(systemName: person.authorSymbol)
                .font(.icon(.xl))
                .symbolRenderingMode(.hierarchical)
                .foregroundStyle(appTint)
            VStack(alignment: .leading, spacing: .space2XS) {
                if let tabcoins = person.tabcoinsText {
                    Text(tabcoins)
                        .font(.amountRow)
                        .contentTransition(.numericText(value: Double(person.tabcoins ?? 0)))
                }
                if let tabcash = person.tabcashText {
                    Text(tabcash).font(.rowDetail.weight(.semibold)).foregroundStyle(.secondary)
                }
                if let since = person.memberSinceText {
                    Text(since).font(.rowDetail).foregroundStyle(.secondary)
                }
            }
            .monospacedDigit()
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.vertical, .spaceS)
        .loading(person.isLoading)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(person.accessibilityHeader)
    }
}

#if !os(tvOS)
    private struct PersonToolbar: ToolbarContent {
        @Environment(PersonModel.self) private var person

        var body: some ToolbarContent {
            @Bindable var person = person
            ToolbarItem(placement: .primaryAction) {
                Menu {
                    Picker(selection: $person.scope) {
                        ForEach(PersonModel.scopes, id: \.self) { scope in
                            Label(
                                PersonModel.title(of: scope),
                                systemImage: PersonModel.symbol(of: scope)
                            )
                            .tag(scope)
                        }
                    } label: {
                        Text(person.scopeTitle)
                    }
                } label: {
                    Label(
                        PersonModel.title(of: person.scope),
                        systemImage: PersonModel.symbol(of: person.scope))
                }
                .tint(Color.primary)
                .sensoryFeedback(.selection, trigger: person.scope)
            }
            if person.canBlock {
                ToolbarItem(placement: .primaryAction) {
                    Menu {
                        if person.isBlocked {
                            Button(person.unblockTitle, systemImage: "hand.raised.slash") {
                                Task { await person.unblock() }
                            }
                        } else {
                            Button(
                                person.blockTitle, systemImage: "hand.raised", role: .destructive
                            ) {
                                person.block()
                            }
                        }
                    } label: {
                        Label(person.moreTitle, systemImage: "ellipsis")
                    }
                    .tint(Color.primary)
                }
            }
        }
    }
#endif

#if os(tvOS)
    private struct PersonScopeSection: View {
        @Environment(PersonModel.self) private var person

        var body: some View {
            @Bindable var person = person
            Section {
            } header: {
                Picker(person.scopeTitle, selection: $person.scope) {
                    ForEach(PersonModel.scopes, id: \.self) { scope in
                        Text(PersonModel.title(of: scope)).tag(scope)
                    }
                }
                .pickerStyle(.segmented)
                .controlSize(.large)
                .labelsHidden()
                .textCase(nil)
            }
        }
    }
#endif

private struct PersonPublicationsSection: View {
    @Environment(PersonModel.self) private var person

    var body: some View {
        Section {
            if person.listPhase == .loading {
                ForEach(FeedModel.placeholders) { publication in
                    PublicationRow(summary: person.summary(of: publication))
                        .loading(true)
                        .accessibilityHidden(publication.id != FeedModel.placeholders.first?.id)
                        .accessibilityLabel(person.loadingListLabel)
                }
            } else if person.listFailure != nil {
                FailureRow(message: person.listFailureDescription) {
                    await person.loadPublications()
                }
            } else if person.isBlocked {
                EmptySectionView(person.blockedListText, animation: .block)
                Button(person.unblockTitle) { Task { await person.unblock() } }
                    .font(.buttonLabel)
                    .frame(minHeight: .rowHeight)
            } else if person.showsEmptyList {
                EmptySectionView(person.emptyListText, animation: person.emptyListAnimation)
            } else {
                ForEach(person.shownPublications) { publication in
                    PublicationLink(
                        publication: publication, summary: person.summary(of: publication),
                        showsAuthorProfile: false
                    )
                    .task { await person.loadMoreIfNeeded(after: publication) }
                }
            }
        } header: {
            Text(PersonModel.title(of: person.scope))
                .sectionTitle()
                .textCase(nil)
                .accessibilityAddTraits(.isHeader)
        }
    }
}

private struct PersonFooterSection: View {
    @Environment(PersonModel.self) private var person

    var body: some View {
        if person.isLoadingMore {
            Section {
                ProgressView().frame(maxWidth: .infinity)
            }
        } else if person.footerError != nil {
            Section {
                FailureRow(message: person.footerErrorDescription) { await person.retry() }
            }
        }
    }
}

private struct PersonEmptyState: View {
    @Environment(PersonModel.self) private var person
    @Environment(\.close) private var close

    var body: some View {
        Group {
            if let failure = person.failure, let actionTitle = person.emptyStateActionTitle {
                FailureStateView(
                    failure, title: person.emptyStateTitle, message: person.emptyStateDescription,
                    actionTitle: actionTitle, action: perform)
            } else {
                EmptyStateView(
                    title: person.emptyStateTitle, description: person.emptyStateDescription,
                    actionTitle: person.emptyStateActionTitle, action: perform
                ) {
                    VStack(alignment: .leading, spacing: .space2XS) {
                        Text(person.exampleName).font(.rowTitle)
                        Text(person.exampleDetails).font(.rowDetail).foregroundStyle(.secondary)
                    }
                    .multilineTextAlignment(.leading)
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
        }
        .frame(maxWidth: .readableColumn)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(.groupedBackground)
    }

    private func perform() {
        switch person.emptyStateAction {
        case .retry: Task { await person.reload() }
        case .back: close()
        case nil: break
        }
    }
}
