#if DEBUG
    import FeatureCore
    import Foundation
    import TablyDomain

    extension StoreModel {
        public var isSimulating: Bool { simulation != nil }

        public var simulatedPlan: SimulatedPlan {
            get { simulation?.plan ?? .real }
            set {
                guard newValue != .real else { return resetSimulation() }
                let updated = StoreSimulation(plan: newValue, expires: newValue.expiry(from: now()))
                simulation = updated
                defaults.set(updated.plan.rawValue, forKey: StoreSimulation.Key.plan)
                defaults.set(updated.expires, forKey: StoreSimulation.Key.expires)
            }
        }

        public var simulationStatus: String {
            isSimulating
                ? String(appLocalized: "Simulating: \(simulatedPlan.title)")
                : String(appLocalized: "Showing the real StoreKit state.")
        }

        public var entitlementSummary: String {
            [planTitle, planDetail].compactMap { $0 }.joined(separator: " · ")
        }

        public func resetSimulation() {
            simulation = nil
            defaults.removeObject(forKey: StoreSimulation.Key.plan)
            defaults.removeObject(forKey: StoreSimulation.Key.expires)
        }
    }

    extension SimulatedPlan {
        public var title: String {
            switch self {
            case .real: String(appLocalized: "Real (StoreKit)")
            case .free: String(appLocalized: "Free")
            case .trial: String(appLocalized: "Trial")
            case .pro: String(appLocalized: "Pro")
            case .renewalOff: String(appLocalized: "Renewal Off")
            case .downgradeScheduled: String(appLocalized: "Downgrade Scheduled")
            case .gracePeriod: String(appLocalized: "Grace Period")
            case .billingRetry: String(appLocalized: "Billing Retry")
            }
        }
    }
#endif
