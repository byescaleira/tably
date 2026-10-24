import FeatureCore
import Foundation
import TablyDomain

public struct PlanSwitch: Equatable, Sendable {
    public let target: ShopItem
    public let isUpgrade: Bool
    public let title: String
    public let message: String
    public let price: String
    public let confirmTitle: String
}

extension StoreModel {
    public var planTitle: String {
        guard let subscription else {
            return switch entitlement {
            case .none: String(appLocalized: "Not Subscribed")
            case .trial: String(appLocalized: "Free Trial")
            case .active: String(appLocalized: "Active")
            case .expired: String(appLocalized: "Expired")
            }
        }
        switch subscription.state {
        case .inBillingRetry: return String(appLocalized: "On Hold")
        case .expired, .revoked: return String(appLocalized: "Expired")
        case .subscribed, .inGracePeriod:
            return subscription.isFreeTrial
                ? String(appLocalized: "Free Trial") : String(appLocalized: "Active")
        }
    }

    public var planDetail: String? {
        guard let subscription else {
            return switch entitlement {
            case .trial(let date): String(appLocalized: "Trial ends on \(Self.day(date))")
            case .active(let date):
                date == .distantFuture
                    ? nil : String(appLocalized: "Renews on \(Self.day(date))")
            case .expired(let date): String(appLocalized: "Expired on \(Self.day(date))")
            case .none: nil
            }
        }
        let expires = subscription.expirationDate.map(Self.day) ?? ""
        switch subscription.state {
        case .inBillingRetry:
            return String(appLocalized: "Pro returns once the payment goes through")
        case .inGracePeriod:
            let ends = (subscription.gracePeriodEnd ?? subscription.expirationDate).map(Self.day)
            return String(appLocalized: "Pro until \(ends ?? "") while Apple retries the payment")
        case .expired, .revoked:
            return String(appLocalized: "Expired on \(expires)")
        case .subscribed:
            if subscription.isFreeTrial {
                return String(appLocalized: "Trial ends on \(expires)")
            }
            if !subscription.willRenew {
                return String(appLocalized: "Pro until \(expires) (renewal off)")
            }
            if subscription.scheduledPlan == .proMonthly {
                return String(appLocalized: "Switches to Monthly on \(expires)")
            }
            if subscription.scheduledPlan == .proYearly {
                return String(appLocalized: "Switches to Annual on \(expires)")
            }
            return String(appLocalized: "Renews on \(expires)")
        }
    }

    public var paymentNotice: String? {
        subscription?.hasPaymentIssue == true
            ? String(appLocalized: "Update Payment Method") : nil
    }

    public var renewalNotice: String? {
        guard let subscription, subscription.state == .subscribed, !subscription.willRenew,
            let expires = subscription.expirationDate
        else { return nil }
        return String(appLocalized: "Keep Tably Pro after \(Self.day(expires)).")
    }

    public var planSwitch: PlanSwitch? {
        guard let subscription, subscription.state == .subscribed, subscription.willRenew,
            !subscription.isFreeTrial,
            let target = ShopCatalog.plans.first(where: {
                $0 != subscription.plan && $0 != subscription.scheduledPlan
            }),
            let product = products[target], let renews = subscription.expirationDate
        else { return nil }
        let isUpgrade = target.planLevel < subscription.plan.planLevel
        let price =
            target == .proYearly
            ? String(appLocalized: "\(product.displayPrice)/year")
            : String(appLocalized: "\(product.displayPrice)/month")
        return isUpgrade
            ? PlanSwitch(
                target: target, isUpgrade: true, title: String(appLocalized: "Switch to Annual"),
                message: String(
                    appLocalized:
                        "Annual starts today. Apple refunds the unused part of your monthly plan in proportion."
                ),
                price: price, confirmTitle: String(appLocalized: "Switch for \(price)"))
            : PlanSwitch(
                target: target, isUpgrade: false,
                title: String(appLocalized: "Switch to Monthly"),
                message: String(
                    appLocalized:
                        "You keep Annual until \(Self.day(renews)). Monthly starts on that day."),
                price: price,
                confirmTitle: String(appLocalized: "Switch on \(Self.day(renews))"))
    }

    public func switchPlan() async -> Bool {
        guard let planSwitch else { return false }
        return await buy(planSwitch.target)
    }

    static func day(_ date: Date) -> String {
        date.formatted(Date.FormatStyle(locale: .app).day().month(.wide).year())
    }
}
