import FeatureCore
import SwiftUI
import TablyDesignSystem
import TablyDomain

public struct DraftsScreen: View {
    @Environment(DraftsModel.self) private var model
    @Environment(TablyNavigation.self) private var navigation

    public init() {}

    public var body: some View {
        @Bindable var model = model
        Group {
            if model.isEmpty {
                DraftsEmptyState()
            } else {
                DraftsList()
            }
        }
        .background(.groupedBackground)
        .fontDesign(.rounded)
        .navigationTitle(model.screenTitle)
        .disabled(model.isDeleting)
        .task { await model.load() }
        .onChange(of: navigation.sheet == nil) { Task { await model.load() } }
        .sheet(isPresented: $model.isConfirmingDeletion) { DeleteDraftGuide().environment(model) }
    }
}

private struct DraftsList: View {
    @Environment(DraftsModel.self) private var model

    var body: some View {
        List {
            Section {
                ForEach(model.drafts) { draft in
                    DraftRow(draft: draft)
                }
            } footer: {
                FieldFooter(message: model.footer, error: model.errorMessage)
            }
        }
        .readableWidth()
    }
}

private struct DraftRow: View {
    @Environment(DraftsModel.self) private var model
    @Environment(TablyNavigation.self) private var navigation
    let draft: SentDraft

    var body: some View {
        Button {
            navigation.present(.compose(model.target(of: draft)))
        } label: {
            DraftRowLabel(title: model.displayTitle(of: draft), detail: model.details(of: draft))
                .frame(minHeight: .rowHeight)
                .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .deleteAction { model.confirmDeletion(of: draft) }
        .contextMenu {
            Button(model.deleteTitle, systemImage: "trash", role: .destructive) {
                model.confirmDeletion(of: draft)
            }
        }
        .accessibilityActions {
            Button(model.deleteTitle) { model.confirmDeletion(of: draft) }
        }
    }
}

private struct DraftRowLabel: View {
    let title: String
    let detail: String

    var body: some View {
        VStack(alignment: .leading, spacing: .space2XS) {
            Text(title).font(.rowTitle)
            Text(detail).font(.rowDetail).foregroundStyle(.secondary)
        }
        .multilineTextAlignment(.leading)
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

private struct DraftsEmptyState: View {
    @Environment(DraftsModel.self) private var model
    @Environment(SessionModel.self) private var session
    @Environment(TablyNavigation.self) private var navigation

    var body: some View {
        ScrollView {
            EmptyStateView(
                title: model.emptyTitle, description: model.emptyMessage,
                actionTitle: model.newPostTitle,
                action: { navigation.present(.compose(.newPost), isSignedIn: session.isSignedIn) }
            ) {
                DraftRowLabel(title: model.exampleTitle, detail: model.exampleDetails)
            }
            .frame(maxWidth: .readableColumn)
            .frame(maxWidth: .infinity)
        }
        .scrollBounceBehavior(.basedOnSize)
    }
}

private struct DeleteDraftGuide: View {
    @Environment(DraftsModel.self) private var model

    var body: some View {
        GuideSheet(
            index: 0, count: 1, isWorking: model.isDeleting,
            primary: GuideAction("Delete") { Task { await model.deletePending() } },
            secondary: GuideAction("Keep") { model.cancelDeletion() }
        ) {
            GuidePage(verbatim: model.deleteGuideTitle, message: model.deleteGuideMessage) {
                TablyAnimationView(.editor)
            }
        }
    }
}
