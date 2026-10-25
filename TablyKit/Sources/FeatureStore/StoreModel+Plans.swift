import FeatureCore
import Foundation
import TablyDomain

public struct PaywallPlan: Identifiable, Hashable {
    public let item: ShopItem
    public let product: StoreProduct
    public let savingPercent: Int?

    public var id: ShopItem { item }
    public var isBestValue: Bool { savingPercent != nil }

    public var title: String {
        item == .proYearly ? String(appLocalized: "Annual") : String(appLocalized: "Monthly")
    }

    public var priceText: String {
        item == .proYearly
            ? String(appLocalized: "\(product.displayPrice)/year")
            : String(appLocalized: "\(product.displayPrice)/month")
    }

    public var monthlyEquivalent: String? {
        guard let period = product.period, period != .month else { return nil }
        let monthly = product.formatted(product.price / Decimal(period.months))
        return String(appLocalized: "\(monthly)/month")
    }

    public var savingText: String? {
        savingPercent.map { String(appLocalized: "Save \($0)%") }
    }
}

extension StoreModel {
    static let paywallOfferKey = "tably.paywall.lastOffer"
    static let paywallOfferInterval: TimeInterval = 7 * 86_400
    static let paywallOffersKey = "tably.paywall.offers"

    public var plans: [PaywallPlan] {
        ShopCatalog.plans.compactMap { item in
            products[item].map {
                PaywallPlan(item: item, product: $0, savingPercent: saving(for: $0))
            }
        }
    }

    public var selected: PaywallPlan? {
        plans.first { $0.item == selectedPlan }
    }

    public var trialDays: Int? {
        guard subscription == nil, introEligible.contains(selectedPlan) else { return nil }
        return products[selectedPlan]?.trialDays
    }

    public var subscribeTitle: String {
        trialDays.map { String(appLocalized: "Start \($0)-day free trial") }
            ?? String(appLocalized: "Subscribe")
    }

    public var billingText: String? {
        guard let selected else { return nil }
        return trialDays == nil
            ? String(appLocalized: "\(selected.priceText). Cancel anytime.")
            : String(appLocalized: "Then \(selected.priceText). Cancel anytime.")
    }

    public var pendingText: String? {
        isPending ? String(appLocalized: "Waiting for approval from your family organizer.") : nil
    }

    public var canSubscribe: Bool { !entitlement.isActive && !isOnHold }

    public func isPaywallOfferDue() -> Bool {
        guard canSubscribe, hasRefreshed,
            defaults.object(forKey: Self.paywallOffersKey) == nil
                || defaults.bool(forKey: Self.paywallOffersKey)
        else { return false }
        guard let last = defaults.object(forKey: Self.paywallOfferKey) as? Date else { return true }
        return now().timeIntervalSince(last) >= Self.paywallOfferInterval
    }

    public func markPaywallOffered() {
        defaults.set(now(), forKey: Self.paywallOfferKey)
    }

    private func saving(for product: StoreProduct) -> Int? {
        guard let period = product.period, period != .month,
            let monthly = products[.proMonthly], monthly.price > 0
        else { return nil }
        let reference = monthly.price * Decimal(period.months)
        let saving = (reference - product.price) / reference * 100
        let rounded = Int(NSDecimalNumber(decimal: saving).doubleValue)
        return rounded > 0 ? rounded : nil
    }
}
