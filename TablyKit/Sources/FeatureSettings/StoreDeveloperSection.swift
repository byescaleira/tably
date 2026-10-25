#if DEBUG
    import FeatureCore
    import FeatureStore
    import SwiftUI

    struct StoreDeveloperSection: View {
        @Environment(StoreModel.self) private var store: StoreModel?

        var body: some View {
            if let store {
                @Bindable var store = store
                Section {
                    Picker(selection: $store.simulatedPlan) {
                        ForEach(SimulatedPlan.allCases) { Text($0.title).tag($0) }
                    } label: {
                        Text(verbatim: "Tably Pro")
                    }
                    LabeledContent("Entitlement", value: store.entitlementSummary)
                    if store.isSimulating {
                        Button("Reset Simulation", role: .destructive) { store.resetSimulation() }
                    }
                } header: {
                    Text("Store")
                } footer: {
                    Text(store.simulationStatus)
                }
            }
        }
    }
#endif
