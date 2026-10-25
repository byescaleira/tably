import FeatureCore
import SwiftUI
import TablyDesignSystem
import TablyDomain

struct PaywallTimeline: View {
    let days: Int

    var body: some View {
        VStack(alignment: .leading, spacing: .spaceL) {
            PaywallStep(
                symbol: "lock.open.fill", color: .retroOlive, title: String(appLocalized: "Today"),
                detail: String(appLocalized: "Full access to everything in Tably Pro."))
            PaywallStep(
                symbol: "bell.fill", color: .retroMustard,
                title: String(appLocalized: "Day \(days - 2)"),
                detail: String(appLocalized: "A reminder before the charge."))
            PaywallStep(
                symbol: "creditcard.fill", color: .retroDenim,
                title: String(appLocalized: "Day \(days)"),
                detail: String(appLocalized: "Your subscription starts. Cancel anytime before."))
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(alignment: .leading) {
            Rectangle()
                .fill(Color.secondary.opacity(.opacitySoft))
                .frame(width: .spaceHairline)
                .padding(.vertical, .badgeM / 2)
                .padding(.leading, .badgeM / 2 - .spaceHairline / 2)
        }
        .padding(.spaceL)
        .background(.sheetCard, in: .rect(cornerRadius: .radiusL))
    }
}

private struct PaywallStep: View {
    let symbol: String
    let color: Color
    let title: String
    let detail: String

    var body: some View {
        HStack(alignment: .top, spacing: .spaceM) {
            SymbolBadge(symbol, color: color, size: .badgeM, style: .filled)
            VStack(alignment: .leading, spacing: .spaceHairline) {
                Text(title).font(.rowTitle)
                Text(detail).font(.rowDetail).foregroundStyle(.secondary)
            }
            .fixedSize(horizontal: false, vertical: true)
        }
        .accessibilityElement(children: .combine)
    }
}

struct PaywallPlans: View {
    @Environment(StoreModel.self) private var store
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        @Bindable var store = store
        VStack(spacing: .spaceS) {
            ForEach(store.plans) { plan in
                PaywallPlanCard(plan: plan, isSelected: store.selectedPlan == plan.item) {
                    store.selectedPlan = plan.item
                }
            }
        }
        .animation(reduceMotion ? nil : .smooth, value: store.selectedPlan)
    }
}

private struct PaywallPlanCard: View {
    @Environment(\.appTint) private var appTint
    let plan: PaywallPlan
    let isSelected: Bool
    let select: () -> Void

    @ViewBuilder private var title: some View {
        Text(plan.title).font(.rowTitle)
        if plan.isBestValue { Chip("Best value", color: .retroOlive).fixedSize() }
    }

    var body: some View {
        Button(action: select) {
            HStack(spacing: .spaceM) {
                SelectionMark(isSelected: isSelected)
                VStack(alignment: .leading, spacing: .space2XS) {
                    ViewThatFits(in: .horizontal) {
                        HStack(spacing: .spaceS) { title }
                        VStack(alignment: .leading, spacing: .space2XS) { title }
                    }
                    Text(plan.priceText).font(.rowDetail).foregroundStyle(.secondary)
                }
                Spacer(minLength: 0)
                VStack(alignment: .trailing, spacing: .space2XS) {
                    if let monthly = plan.monthlyEquivalent {
                        Text(monthly).font(.rowTitle)
                    }
                    if let saving = plan.savingText {
                        Text(saving).font(.chipLabel).foregroundStyle(Color.retroOlive)
                    }
                }
            }
            .multilineTextAlignment(.leading)
            .padding(.spaceL)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .background(
            isSelected ? appTint.opacity(.opacityFill) : .sheetCard,
            in: .rect(cornerRadius: .radiusL)
        )
        .overlay {
            RoundedRectangle(cornerRadius: .radiusL)
                .strokeBorder(isSelected ? appTint : .clear, lineWidth: .spaceHairline)
        }
        .accessibilityAddTraits(isSelected ? .isSelected : [])
        .accessibilityIdentifier("pro.plan.\(plan.item == .proYearly ? "yearly" : "monthly")")
    }
}
