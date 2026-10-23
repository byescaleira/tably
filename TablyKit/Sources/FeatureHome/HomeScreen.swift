import FeatureCore
import SwiftUI
import TablyDesignSystem
import TablyDomain

public struct HomeScreen: View {
    @Environment(HomeModel.self) private var home
    @Environment(\.scenePhase) private var scenePhase

    public init() {}

    public var body: some View {
        AdaptiveList {
            if home.isSignedIn {
                HomeBalanceSection()
            } else {
                HomeInvitationSection()
            }
            if !home.shownContinuing.isEmpty {
                HomeContinuingSection()
            }
            HomeHighlightsSection()
        }
        .fontDesign(.rounded)
        .refreshable { await home.refresh() }
        .task { await home.start() }
        .task(id: home.libraryRevision) { await home.loadContinuing() }
        .onChange(of: scenePhase) { _, phase in
            guard phase == .active else { return }
            Task { await home.start() }
        }
        .navigationTitle(home.title)
    }
}

private struct HomeBalanceSection: View {
    @Environment(HomeModel.self) private var home
    @Environment(\.appTint) private var appTint

    var body: some View {
        Section {
        } header: {
            VStack(spacing: .spaceS) {
                Chip(home.balanceChip, color: appTint, shape: .capsule)
                Text(home.tabcoinsText)
                    .font(.amountHero)
                    .foregroundStyle(Color.primary)
                    .contentTransition(.numericText(value: home.tabcoinsValue))
                    .amountLine()
                Text(home.tabcashText).font(.subheadline).foregroundStyle(.secondary)
            }
            .textCase(nil)
            .multilineTextAlignment(.center)
            .frame(maxWidth: .infinity)
            .padding(.vertical, .spaceL)
            .loading(home.isLoadingBalance)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(home.balanceAccessibilityLabel)
        }
    }
}

private struct HomeInvitationSection: View {
    @Environment(HomeModel.self) private var home
    @Environment(TablyNavigation.self) private var navigation
    @Environment(\.appTint) private var appTint

    var body: some View {
        Section {
            VStack(alignment: .leading, spacing: .spaceS) {
                AdaptiveRow(spacing: .spaceM) {
                    SymbolBadge("person.crop.circle", color: appTint)
                    VStack(alignment: .leading, spacing: .spaceHairline) {
                        Text(home.invitationTitle).font(.rowTitle)
                        Text(home.invitationMessage).font(.rowDetail).foregroundStyle(.secondary)
                    }
                }
                #if !os(tvOS)
                    Button(home.signInTitle) { navigation.present(.signIn) }
                        .primaryButton()
                #endif
            }
            .padding(.vertical, .space2XS)
        }
    }
}

private struct HomeContinuingSection: View {
    @Environment(HomeModel.self) private var home

    var body: some View {
        Section {
            ForEach(home.shownContinuing, id: \.reference) { record in
                PublicationLink(publication: record.publication, summary: home.summary(of: record))
            }
        } header: {
            Text(home.continuingTitle)
        }
    }
}

private struct HomeHighlightsSection: View {
    @Environment(HomeModel.self) private var home
    @Environment(TablyNavigation.self) private var navigation

    var body: some View {
        Section {
            if home.failure != nil {
                VStack(alignment: .leading, spacing: .spaceS) {
                    Text(home.failureTitle).font(.rowTitle)
                    Text(home.failureMessage).font(.rowDetail).foregroundStyle(.secondary)
                    RetryButton { Task { await home.load() } }
                }
                .padding(.vertical, .space2XS)
            } else if home.isLoading {
                ForEach(home.highlights) { publication in
                    PublicationRow(summary: home.summary(of: publication))
                        .loading(true)
                        .accessibilityHidden(publication.id != home.highlights.first?.id)
                        .accessibilityLabel(Text("Loading posts"))
                }
            } else {
                ForEach(home.highlights) { publication in
                    PublicationLink(
                        publication: publication, summary: home.summary(of: publication))
                }
            }
        } header: {
            AdaptiveStack(spacing: .spaceS) {
                Text(home.highlightsTitle).frame(maxWidth: .infinity, alignment: .leading)
                Button(home.seeAllTitle) { navigation.selectedSection = .feed }
                    .font(.subheadline.weight(.semibold))
                    .textCase(nil)
            }
        }
    }
}
