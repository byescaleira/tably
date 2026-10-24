import Foundation

public enum Entitlement: Equatable, Sendable {
    case none
    case trial(expires: Date)
    case active(expires: Date)
    case expired(Date)

    public var isActive: Bool {
        switch self {
        case .trial, .active: true
        case .none, .expired: false
        }
    }

    public var expires: Date? {
        switch self {
        case .trial(let date), .active(let date), .expired(let date): date
        case .none: nil
        }
    }
}

public enum PurchaseResult: Equatable, Sendable {
    case purchased, pending, cancelled
}

public enum ShopItem: String, CaseIterable, Identifiable, Sendable {
    case proMonthly = "tably.pro.monthly"
    case proYearly = "tably.pro.yearly"

    public var id: String { rawValue }

    public var planLevel: Int {
        switch self {
        case .proYearly: 1
        case .proMonthly: 2
        }
    }
}

public enum ShopCatalog {
    public static let plans: [ShopItem] = [.proYearly, .proMonthly]
}

public struct ProSubscription: Equatable, Sendable {
    public enum State: Sendable {
        case subscribed, expired, inGracePeriod, inBillingRetry, revoked
    }

    public enum ExpirationReason: Sendable {
        case cancelled, billingError, priceIncrease, unavailable, unknown
    }

    public static let renewalTolerance: TimeInterval = 86_400

    public var state: State
    public var plan: ShopItem
    public var willRenew: Bool
    public var renewalPlan: ShopItem?
    public var expirationDate: Date?
    public var gracePeriodEnd: Date?
    public var expirationReason: ExpirationReason?
    public var isFreeTrial: Bool

    public init(
        state: State, plan: ShopItem, willRenew: Bool = true, renewalPlan: ShopItem? = nil,
        expirationDate: Date? = nil, gracePeriodEnd: Date? = nil,
        expirationReason: ExpirationReason? = nil, isFreeTrial: Bool = false
    ) {
        self.state = state
        self.plan = plan
        self.willRenew = willRenew
        self.renewalPlan = renewalPlan
        self.expirationDate = expirationDate
        self.gracePeriodEnd = gracePeriodEnd
        self.expirationReason = expirationReason
        self.isFreeTrial = isFreeTrial
    }

    public var accessEnds: Date? {
        switch state {
        case .subscribed:
            expirationDate.map { willRenew ? $0.addingTimeInterval(Self.renewalTolerance) : $0 }
        case .inGracePeriod: gracePeriodEnd ?? expirationDate
        case .expired, .inBillingRetry, .revoked: nil
        }
    }

    public func grantsPro(at now: Date) -> Bool {
        switch state {
        case .subscribed, .inGracePeriod: (accessEnds ?? .distantFuture) > now
        case .expired, .inBillingRetry, .revoked: false
        }
    }

    public var hasPaymentIssue: Bool {
        state == .inGracePeriod || state == .inBillingRetry
    }

    public var scheduledPlan: ShopItem? {
        guard willRenew, let renewalPlan, renewalPlan != plan else { return nil }
        return renewalPlan
    }

    public func entitlement(at now: Date) -> Entitlement {
        guard grantsPro(at: now) else {
            let ended = [expirationDate, gracePeriodEnd].compactMap(\.self).filter { $0 <= now }
            return ended.max().map(Entitlement.expired) ?? .none
        }
        let shown = state == .inGracePeriod ? gracePeriodEnd ?? expirationDate : expirationDate
        let ends = shown ?? .distantFuture
        return isFreeTrial ? .trial(expires: ends) : .active(expires: ends)
    }
}
