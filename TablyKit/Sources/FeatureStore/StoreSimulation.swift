import Foundation
import TablyDomain

public enum SimulatedPlan: String, CaseIterable, Identifiable, Sendable {
    case real, free, trial, pro, renewalOff, downgradeScheduled, gracePeriod, billingRetry

    public var id: String { rawValue }
}

public enum StoreOverride {
    public static func entitlement(in defaults: UserDefaults = .standard, now: Date = .now)
        -> Entitlement?
    {
        StoreSimulation.stored(in: defaults)?.state(at: now).entitlement
    }
}

struct StoreSimulation: Equatable, Sendable {
    var plan: SimulatedPlan
    var expires: Date

    func state(at now: Date) -> StoreState {
        guard let subscription = subscription else { return StoreState(entitlement: .none) }
        return StoreState(
            entitlement: subscription.entitlement(at: now), subscription: subscription)
    }

    var subscription: ProSubscription? {
        switch plan {
        case .real, .free: nil
        case .trial:
            ProSubscription(
                state: .subscribed, plan: .proYearly, expirationDate: expires, isFreeTrial: true)
        case .pro: ProSubscription(state: .subscribed, plan: .proMonthly, expirationDate: expires)
        case .renewalOff:
            ProSubscription(
                state: .subscribed, plan: .proYearly, willRenew: false, expirationDate: expires,
                expirationReason: .cancelled)
        case .downgradeScheduled:
            ProSubscription(
                state: .subscribed, plan: .proYearly, renewalPlan: .proMonthly,
                expirationDate: expires)
        case .gracePeriod:
            ProSubscription(
                state: .inGracePeriod, plan: .proYearly,
                expirationDate: expires.addingTimeInterval(-16 * 86_400), gracePeriodEnd: expires,
                expirationReason: .billingError)
        case .billingRetry:
            ProSubscription(
                state: .inBillingRetry, plan: .proYearly, expirationDate: expires,
                expirationReason: .billingError)
        }
    }

    static func stored(in defaults: UserDefaults) -> StoreSimulation? {
        #if DEBUG
            guard
                let plan = defaults.string(forKey: Key.plan).flatMap(SimulatedPlan.init(rawValue:)),
                plan != .real
            else { return nil }
            let expires =
                defaults.object(forKey: Key.expires) as? Date ?? plan.expiry(from: .now)
            return StoreSimulation(plan: plan, expires: expires)
        #else
            nil
        #endif
    }

    enum Key {
        static let plan = "tably.developer.store.plan"
        static let expires = "tably.developer.store.expires"
    }
}

extension SimulatedPlan {
    func expiry(from date: Date) -> Date {
        switch self {
        case .trial: date.addingTimeInterval(3 * 86_400)
        case .pro, .renewalOff: date.addingTimeInterval(30 * 86_400)
        case .downgradeScheduled: date.addingTimeInterval(200 * 86_400)
        case .gracePeriod: date.addingTimeInterval(13 * 86_400)
        case .billingRetry: date.addingTimeInterval(-3 * 86_400)
        case .free, .real: date
        }
    }
}
