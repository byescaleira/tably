import Charts
import FeatureCore
import SwiftUI
import TablyDesignSystem
import TablyDomain

public struct HomeScreen: View {
    @Environment(HomeModel.self) private var home
    @Environment(\.scenePhase) private var scenePhase

    @Environment(SourceLibrary.self) private var sources: SourceLibrary?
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
            if !home.shownSuggestions.isEmpty {
                HomeSuggestionsSection()
            }
            HomeHighlightsSection()
            if let sources, !sources.articles.isEmpty {
                HomeSourcesSection(sources: sources)
            }
            if !home.bars.isEmpty {
                HomeEvolutionSection()
            }
            if !home.shownVotes.isEmpty {
                HomeVotesSection()
            }
            if !home.shownLikes.isEmpty {
                HomeLikesSection()
            }
        }
        .fontDesign(.rounded)
        .refreshable {
            async let posts: Void = home.refresh()
            async let articles: Void? = sources?.refresh()
            _ = await (posts, articles)
        }
        .refreshCommand { await home.refresh() }
        .task { await home.start() }
        .task { await sources?.refreshIfStale() }
        .task(
            id: HomeLibraryKey(
                revision: home.libraryRevision, owner: home.person?.id,
                tabcoins: home.person?.tabcoins)
        ) {
            await home.loadLibrary()
        }
        .onChange(of: scenePhase) { _, phase in
            guard phase == .active else { return }
            Task { await home.start() }
        }
        .navigationTitle(home.title)
        #if !os(tvOS)
            .toolbar { WriteMenu() }
        #endif
    }
}

private struct HomeLibraryKey: Hashable {
    let revision: Int
    let owner: String?
    let tabcoins: Int?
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
                if let change = home.weekChangeText {
                    Chip(
                        change,
                        color: home.isWeekChangeFlat
                            ? .secondary : home.isWeekChangeNegative ? .negative : .positive)
                }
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
    @Environment(\.showGuide) private var showGuide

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
                if let showGuide {
                    Button(home.tabcoinsGuideTitle) { showGuide(.tabcoins) }
                        .font(.buttonLabel)
                        .buttonStyle(.borderless)
                        .frame(maxWidth: .infinity, minHeight: .rowHeight)
                }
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

private struct HomeSourcesSection: View {
    @Environment(HomeModel.self) private var home
    @Environment(TablyNavigation.self) private var navigation
    let sources: SourceLibrary

    var body: some View {
        Section {
            ForEach(sources.latest(HomeModel.sourcesCount), id: \.key) { article in
                SourceArticleLink(article: article, now: sources.currentDate)
            }
        } header: {
            HomeSectionHeader(title: home.sourcesTitle) { navigation.showSources() }
        }
    }
}

private struct HomeHighlightsSection: View {
    @Environment(HomeModel.self) private var home
    @Environment(TablyNavigation.self) private var navigation

    var body: some View {
        Section {
            if home.failure != nil {
                FailureRow(title: home.failureTitle, message: home.failureMessage) {
                    await home.load()
                }
            } else if home.hasNoHighlights {
                EmptySectionView(
                    home.emptyHighlightsText, message: home.emptyHighlightsMessage,
                    animation: .posts)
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
            HomeSectionHeader(title: home.highlightsTitle) { navigation.selectedSection = .feed }
        }
    }
}

private struct HomeEvolutionSection: View {
    @Environment(HomeModel.self) private var home
    @Environment(\.appTint) private var appTint
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        Section {
            Chart(home.bars) { bar in
                BarMark(
                    x: .value(home.evolutionTitle, bar.day, unit: .day),
                    y: .value(home.evolutionTitle, bar.tabcoins)
                )
                .foregroundStyle(appTint)
                .accessibilityLabel(home.barLabel(bar))
                .accessibilityValue(home.barValue(bar))
            }
            .chartXAxis {
                AxisMarks(
                    values: .stride(
                        by: .day,
                        count: home.axisDayStride(
                            isAccessibilitySize: dynamicTypeSize.isAccessibilitySize))
                ) { value in
                    if let day = value.as(Date.self) {
                        AxisValueLabel(home.dayLabel(day))
                    }
                }
            }
            .chartYAxis {
                AxisMarks(
                    values: .automatic(
                        desiredCount: home.axisValueCount(
                            isAccessibilitySize: dynamicTypeSize.isAccessibilitySize)))
            }
            .frame(minHeight: .chartHeight)
            .padding(.vertical, .spaceS)
        } header: {
            Text(home.evolutionTitle)
        } footer: {
            Text(home.evolutionFooter)
        }
    }
}

private struct HomeVotesSection: View {
    @Environment(HomeModel.self) private var home
    @Environment(TablyNavigation.self) private var navigation

    var body: some View {
        Section {
            ForEach(home.shownVotes, id: \.self) { vote in
                PublicationLink(publication: vote.publication, summary: home.summary(of: vote))
            }
        } header: {
            HomeSectionHeader(title: home.votesTitle) {
                home.showInLibrary(.rated)
                navigation.selectedSection = .library
            }
        }
    }
}

private struct HomeLikesSection: View {
    @Environment(HomeModel.self) private var home
    @Environment(TablyNavigation.self) private var navigation

    var body: some View {
        Section {
            ForEach(home.shownLikes, id: \.self) { like in
                PublicationLink(publication: like.publication, summary: home.summary(of: like))
            }
        } header: {
            HomeSectionHeader(title: home.likesTitle) {
                home.showInLibrary(.liked)
                navigation.selectedSection = .library
            }
        }
    }
}

private struct HomeSectionHeader: View {
    @Environment(HomeModel.self) private var home
    let title: String
    let seeAll: () -> Void

    var body: some View {
        AdaptiveStack(spacing: .spaceS) {
            Text(title).frame(maxWidth: .infinity, alignment: .leading)
            Button(action: seeAll) {
                Text(home.seeAllTitle)
                    .frame(minHeight: .rowHeight)
                    .contentShape(.rect)
            }
            .font(.sectionAction)
            .textCase(nil)
            .accessibilityLabel(home.seeAllLabel(title))
        }
    }
}

private struct HomeSuggestionsSection: View {
    @Environment(HomeModel.self) private var home

    var body: some View {
        Section {
            ForEach(home.shownSuggestions) { suggestion in
                PublicationLink(
                    publication: suggestion.publication, summary: home.summary(of: suggestion))
            }
        } header: {
            Text(home.suggestionsTitle)
        } footer: {
            Text(home.suggestionsFooter)
        }
    }
}
