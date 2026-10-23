import FeatureCore
import SwiftUI
import TablyDesignSystem
import TablyDomain

public struct PublishScreen: View {
    @Environment(PublishModel.self) private var publish
    @Environment(TablyNavigation.self) private var navigation

    public init() {}

    public var body: some View {
        @Bindable var publish = publish
        @Bindable var tabNews = publish.tabNews
        AdaptiveList {
            PublishHeroSection()
            if !publish.drafts.isEmpty {
                PublishDeviceSection()
            }
            if publish.isSignedIn {
                PublishTabNewsSection()
            }
        }
        .fontDesign(.rounded)
        .navigationTitle(publish.title)
        .disabled(publish.tabNews.isDeleting)
        .task { await publish.load() }
        .onChange(of: navigation.sheet == nil) { Task { await publish.load() } }
        .sheet(isPresented: $publish.isConfirmingDiscard) { DiscardLocalDraftGuide() }
        .sheet(isPresented: $tabNews.isConfirmingDeletion) {
            DeleteDraftGuide().environment(publish.tabNews)
        }
    }
}

private struct PublishHeroSection: View {
    @Environment(PublishModel.self) private var publish
    @Environment(TablyNavigation.self) private var navigation
    @Environment(\.appTint) private var appTint

    var body: some View {
        Section {
            VStack(alignment: .leading, spacing: .spaceM) {
                AdaptiveRow(spacing: .spaceM) {
                    SymbolBadge("square.and.pencil", color: appTint)
                    VStack(alignment: .leading, spacing: .spaceHairline) {
                        Text(publish.heroTitle).font(.rowTitle)
                        Text(publish.heroMessage).font(.rowDetail).foregroundStyle(.secondary)
                    }
                }
                Button(publish.newPostTitle) {
                    navigation.present(.compose(.newPost), isSignedIn: publish.isSignedIn)
                }
                .primaryButton()
            }
            .padding(.vertical, .space2XS)
        } footer: {
            Text(publish.tipsFooter)
        }
    }
}

private struct PublishDeviceSection: View {
    @Environment(PublishModel.self) private var publish
    @Environment(TablyNavigation.self) private var navigation

    var body: some View {
        Section {
            ForEach(publish.drafts, id: \.key) { draft in
                Button {
                    navigation.present(.compose(publish.target(of: draft)))
                } label: {
                    DraftRowLabel(
                        title: publish.displayTitle(of: draft), detail: publish.details(of: draft)
                    )
                    .frame(minHeight: .rowHeight)
                    .contentShape(.rect)
                }
                .buttonStyle(.plain)
                #if !os(tvOS)
                    .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                        Button(publish.discardTitle, systemImage: "trash", role: .destructive) {
                            publish.confirmDiscard(of: draft)
                        }
                        .tint(.negative)
                    }
                #endif
                .contextMenu {
                    Button(publish.discardTitle, systemImage: "trash", role: .destructive) {
                        publish.confirmDiscard(of: draft)
                    }
                }
                .accessibilityActions {
                    Button(publish.discardTitle) { publish.confirmDiscard(of: draft) }
                }
            }
        } header: {
            Text(publish.deviceTitle)
        } footer: {
            Text(publish.deviceFooter)
        }
    }
}

private struct PublishTabNewsSection: View {
    @Environment(PublishModel.self) private var publish

    var body: some View {
        Section {
            if publish.tabNews.drafts.isEmpty {
                Text(publish.tabNews.emptyMessage)
                    .font(.rowDetail)
                    .foregroundStyle(.secondary)
                    .padding(.vertical, .space2XS)
            } else {
                ForEach(publish.tabNews.drafts) { draft in
                    DraftRow(draft: draft)
                }
            }
        } header: {
            Text(publish.tabNewsTitle)
        } footer: {
            if !publish.tabNews.drafts.isEmpty {
                Text(publish.tabNews.footer)
            }
        }
        .environment(publish.tabNews)
    }
}

private struct DiscardLocalDraftGuide: View {
    @Environment(PublishModel.self) private var publish

    var body: some View {
        GuideSheet(
            index: 0, count: 1,
            primary: GuideAction("Discard") { Task { await publish.discardPending() } },
            secondary: GuideAction("Keep") { publish.isConfirmingDiscard = false }
        ) {
            GuidePage(verbatim: publish.discardGuideTitle, message: publish.discardGuideMessage) {
                TablyAnimationView(.editor)
            }
        }
    }
}
