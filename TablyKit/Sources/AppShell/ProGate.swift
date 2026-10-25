import FeatureCore
import FeatureStore
import SwiftUI
import TablyDomain

@MainActor
enum ProGate {
    static func isPro(store: StoreModel, flags: FeatureFlags?) -> Bool {
        flags?.isOn(.pro) == false || store.entitlement.isActive
    }

    static func access(
        store: StoreModel, flags: FeatureFlags?, navigation: TablyNavigation
    ) -> ProAccess {
        ProAccess(
            entitlement: store.entitlement, isEnforced: flags?.isOn(.pro) != false,
            isOnHold: store.isOnHold
        ) { [isOnHold = store.isOnHold] in
            navigation.presentPro(isOnHold: isOnHold)
        }
    }
}
