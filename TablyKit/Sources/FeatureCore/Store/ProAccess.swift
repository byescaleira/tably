import SwiftUI
import TablyDomain

public struct ProAccess {
    public let entitlement: Entitlement
    public let isEnforced: Bool
    public let isOnHold: Bool
    private let presenter: () -> Void

    public init(
        entitlement: Entitlement, isEnforced: Bool, isOnHold: Bool = false,
        present: @escaping () -> Void
    ) {
        self.entitlement = entitlement
        self.isEnforced = isEnforced
        self.isOnHold = isOnHold
        presenter = present
    }

    public var isPro: Bool { !isEnforced || entitlement.isActive }

    public func present() {
        presenter()
    }

    public func perform(_ action: () -> Void) {
        if isPro { action() } else { present() }
    }

    public var lockedValue: String? {
        isPro ? nil : "Pro"
    }

    public var requirement: String {
        isPro ? "" : String(appLocalized: "Requires Tably Pro")
    }

    public var actionTitle: String {
        isOnHold
            ? String(appLocalized: "Update Payment Method") : String(appLocalized: "See Tably Pro")
    }
}

extension EnvironmentValues {
    @Entry public var pro = ProAccess(entitlement: .none, isEnforced: false, present: {})
}

public struct ProOnly<Content: View>: View {
    @Environment(\.pro) private var pro
    private let content: Content

    public init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }

    public var body: some View {
        if pro.isPro { content }
    }
}
