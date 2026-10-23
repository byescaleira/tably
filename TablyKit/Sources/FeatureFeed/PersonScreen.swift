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
                    PersonPublicationsSection()
                    PersonFooterSection()
                }
                .readableWidth()
            }
        }
        .fontDesign(.rounded)
        .refreshable { await person.reload() }
        .task(id: person.scope) { await person.start() }
        .navigationTitle(person.username)
    }
}

private struct PersonHeroSection: View {
    @Environment(PersonModel.self) private var person

    var body: some View {
        Section {
            if person.hasBio, let bio = person.bio {
                MarkdownView(bio)
            }
        } header: {
            if person.showsHero {
                VStack(spacing: .spaceS) {
                    PersonHero()
                    if let note = person.balanceFooter {
                        Text(note)
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                            .textCase(nil)
                            .padding(.bottom, .spaceS)
                    }
                }
            }
        }
    }
}

private struct PersonHero: View {
    @Environment(PersonModel.self) private var person
    @Environment(\.appTint) private var appTint

    var body: some View {
        VStack(spacing: .spaceS) {
            if let chip = person.heroChip {
                Chip(chip, color: appTint, shape: .capsule)
            }
            if let tabcoins = person.tabcoinsText {
                Text(tabcoins)
                    .font(.amountHero)
                    .foregroundStyle(Color.primary)
                    .contentTransition(.numericText(value: Double(person.tabcoins ?? 0)))
                    .amountLine()
            }
            if let caption = person.heroCaption {
                Text(caption).font(.subheadline).foregroundStyle(Color.secondary)
            }
        }
        .textCase(nil)
        .multilineTextAlignment(.center)
        .frame(maxWidth: .infinity)
        .padding(.vertical, .spaceL)
        .loading(person.isLoading)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(person.accessibilityHeader)
    }
}

private struct PersonScopePicker: View {
    @Environment(PersonModel.self) private var person

    var body: some View {
        @Bindable var person = person
        Picker("Show", selection: $person.scope) {
            ForEach(PersonModel.scopes, id: \.self) { scope in
                Text(PersonModel.title(of: scope)).tag(scope)
            }
        }
        .pickerStyle(.segmented)
        .controlSize(.large)
        .labelsHidden()
        .sensoryFeedback(.selection, trigger: person.scope)
    }
}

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
                Text(person.listFailureDescription).foregroundStyle(.secondary)
                RetryButton { await person.loadPublications() }
            } else if person.showsEmptyList {
                EmptySectionView(person.emptyListText, animation: person.emptyListAnimation)
            } else {
                ForEach(person.publications) { publication in
                    PublicationLink(
                        publication: publication, summary: person.summary(of: publication),
                        showsAuthorProfile: false
                    )
                    .task { await person.loadMoreIfNeeded(after: publication) }
                }
            }
        } header: {
            PersonScopePicker().textCase(nil)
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
                RetryButton { await person.retry() }
            } footer: {
                Text(person.footerErrorDescription)
            }
        }
    }
}

private struct PersonEmptyState: View {
    @Environment(PersonModel.self) private var person
    @Environment(\.close) private var close

    var body: some View {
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
