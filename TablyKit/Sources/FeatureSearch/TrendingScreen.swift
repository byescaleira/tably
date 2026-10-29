import FeatureCore
import SwiftUI
import TablyDesignSystem
import TablyDomain

public struct TrendingScreen: View {
    @Environment(TrendingModel.self) private var model

    public init() {}

    public var body: some View {
        Group {
            if let failure = model.failure {
                FailureStateView(
                    failure, title: model.failureTitle, message: model.failureMessage,
                    actionTitle: model.retryTitle
                ) {
                    Task { await model.refresh() }
                }
            } else if model.isEmpty {
                AnimatedEmptyStateView(
                    .search, title: model.emptyTitle, description: model.emptyDescription
                ) {}
            } else {
                ScrollView {
                    VStack(spacing: .spaceXL) {
                        #if os(tvOS)
                            PeriodMenu()
                        #endif
                        TopicCloud()
                        if let footer = model.footer {
                            Text(footer)
                                .font(.rowDetail)
                                .foregroundStyle(.secondary)
                                .multilineTextAlignment(.center)
                        }
                    }
                    .padding(.horizontal, .spaceInset)
                    .padding(.vertical, .spaceXL)
                }
                .readableWidth()
                .background(.groupedBackground)
            }
        }
        .fontDesign(.rounded)
        .refreshable { await model.refresh() }
        .refreshCommand { await model.refresh() }
        .task(id: model.period) { await model.start() }
        .navigationTitle(model.title)
        #if !os(tvOS)
            .toolbar {
                ToolbarItem(placement: .primaryAction) { PeriodMenu() }
            }
        #endif
    }
}

private struct PeriodMenu: View {
    @Environment(TrendingModel.self) private var model

    var body: some View {
        @Bindable var model = model
        Menu {
            Picker(selection: $model.period) {
                ForEach(TopicPeriod.allCases) { period in
                    Text(TrendingModel.title(of: period)).tag(period)
                }
            } label: {
                Text(model.periodMenuTitle)
            }
        } label: {
            Label(model.periodTitle, systemImage: "calendar")
        }
        .accessibilityLabel(model.periodLabel)
        .tint(Color.primary)
        .sensoryFeedback(.selection, trigger: model.period)
    }
}

private struct TopicCloud: View {
    @Environment(TrendingModel.self) private var model
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        FlowLayout(spacing: .spaceM, alignment: .center) {
            ForEach(model.arranged(isAccessibilitySize: dynamicTypeSize.isAccessibilitySize)) {
                topic in
                TopicWord(topic: topic)
                    .accessibilitySortPriority(Double(-model.rank(of: topic)))
            }
        }
        .loading(model.isLoading)
        .accessibilityElement(children: model.isLoading ? .ignore : .contain)
        .accessibilityLabel(model.isLoading ? Text("Loading trends") : Text(model.title))
    }
}

private struct TopicWord: View {
    @Environment(TrendingModel.self) private var model
    @Environment(\.open) private var open
    @Environment(\.navigationSection) private var section
    @Environment(\.appTint) private var appTint
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.pro) private var pro
    @ScaledMetric(relativeTo: .body) private var baseSize: CGFloat = .topicBase
    let topic: Topic

    var body: some View {
        let scale = model.scale(of: topic, isAccessibilitySize: dynamicTypeSize.isAccessibilitySize)
        Button {
            open(.topic(model.reference(of: topic)), in: section)
        } label: {
            TopicLabel(
                title: topic.title,
                symbol: model.symbol(
                    of: topic, isAccessibilitySize: dynamicTypeSize.isAccessibilitySize)
            )
            .font(.system(size: baseSize * scale, weight: weight(scale), design: .rounded))
            .foregroundStyle(color)
            .lineLimit(1)
            .minimumScaleFactor(0.5)
            .padding(.vertical, .space2XS)
            .frame(minWidth: .rowHeight, minHeight: .rowHeight)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(model.label(of: topic))
        .accessibilityInputLabels([topic.title])
        .disabled(model.isLoading)
        #if !os(tvOS)
            .contextMenu {
                Button(model.muteTitle(topic), systemImage: "speaker.slash") {
                    pro.perform { Task { await model.mute(topic) } }
                }
            }
        #endif
    }

    private var color: Color {
        model.tier(of: topic) == .highlighted ? appTint : .primary
    }

    private func weight(_ scale: Double) -> Font.Weight {
        switch TrendingModel.weight(of: scale) {
        case 3: .bold
        case 2: .semibold
        default: .regular
        }
    }
}

struct TopicLabel: View {
    let title: String
    let symbol: String?

    var body: some View {
        if let symbol {
            Label {
                Text(verbatim: title)
            } icon: {
                Image(systemName: symbol)
                    .imageScale(.small)
                    .accessibilityHidden(true)
            }
            .labelStyle(.titleAndIcon)
        } else {
            Text(verbatim: title)
        }
    }
}
