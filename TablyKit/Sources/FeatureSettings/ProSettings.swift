import FeatureCore
import FeatureStore
import SwiftUI
import TablyDesignSystem
import TablyDomain

struct ProSettingsSection: View {
    @Environment(StoreModel.self) private var store: StoreModel?
    @Environment(\.featureFlags) private var flags

    var body: some View {
        if let store, flags?.isOn(.pro) != false {
            Section {
                SettingsRow(
                    "Tably Pro", symbol: "crown", color: .retroMustard, value: store.planTitle
                ) {
                    ProSettingsScreen()
                }
                .accessibilityIdentifier("pro.settings")
                if store.paymentNotice != nil {
                    ProManageButton(title: "Update Payment Method", symbol: "creditcard")
                        .accessibilityIdentifier("pro.payment")
                }
            }
        }
    }
}

struct ProSettingsScreen: View {
    @Environment(StoreModel.self) private var store
    @Environment(\.pro) private var pro
    @State private var isSwitching = false

    var body: some View {
        SettingsPage("Tably Pro") {
            Section {
                VStack(alignment: .leading, spacing: .spaceHairline) {
                    Text(store.planTitle).font(.rowTitle)
                    if let detail = store.planDetail {
                        Text(detail).font(.rowDetail).foregroundStyle(.secondary)
                    }
                }
                .accessibilityElement(children: .combine)
                if store.paymentNotice != nil {
                    ProManageButton(title: "Update Payment Method", symbol: "creditcard")
                        .accessibilityIdentifier("pro.payment")
                }
                if let notice = store.renewalNotice {
                    ProManageButton(title: "Turn On Renewal", symbol: "arrow.clockwise")
                        .accessibilityIdentifier("pro.renewal")
                        .accessibilityHint(notice)
                }
                if let planSwitch = store.planSwitch {
                    Button(planSwitch.title, systemImage: "arrow.left.arrow.right") {
                        isSwitching = true
                    }
                    .accessibilityIdentifier("pro.switch")
                }
                if store.canSubscribe {
                    Button(store.subscribeTitle, systemImage: "crown") { pro.present() }
                        .accessibilityIdentifier("pro.subscribe")
                }
            } header: {
                Text("Plan")
            } footer: {
                if let notice = store.renewalNotice { Text(notice) }
            }
            Section {
                ForEach(ProPitch.allCases, id: \.self) { ProPitchRow(pitch: $0) }
            } header: {
                Text("Included")
            }
            Section {
                if store.subscription != nil {
                    ProManageButton(title: "Manage Subscription", symbol: "gearshape")
                }
                Button("Restore Purchases", systemImage: "arrow.down.circle") {
                    Task { _ = await store.restore() }
                }
                .disabled(store.isBuying)
            } footer: {
                Text("Purchases belong to your Apple Account and come back on every device.")
            }
            ProOnly { TasteSection() }
        }
        .sheet(isPresented: $isSwitching) { PlanSwitchScreen() }
    }
}

private struct ProManageButton: View {
    @Environment(TablyNavigation.self) private var navigation: TablyNavigation?
    @Environment(\.openURL) private var openURL
    let title: LocalizedStringKey
    let symbol: String

    var body: some View {
        Button(title, systemImage: symbol) {
            if let navigation {
                navigation.isManagingSubscription = true
            } else if let url = URL(string: "https://apps.apple.com/account/subscriptions") {
                openURL(url)
            }
        }
    }
}

private struct TasteSection: View {
    @Environment(SettingsModel.self) private var settings

    var body: some View {
        @Bindable var settings = settings
        Section {
            Button {
                settings.confirmTasteReset()
            } label: {
                IconRow(
                    "Reset Taste Profile", symbol: "arrow.counterclockwise",
                    color: RetroColor.plum.color)
            }
            .buttonStyle(.plain)
        } header: {
            Text("For You")
        } footer: {
            Text("For You learns from what you like, read and rate on this device.")
        }
        .sheet(isPresented: $settings.isConfirmingTasteReset) { TasteResetGuide() }
    }
}

struct PlanSwitchScreen: View {
    @Environment(StoreModel.self) private var store
    @Environment(\.dismiss) private var dismiss
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @State private var height: CGFloat = 0

    var body: some View {
        if let planSwitch = store.planSwitch {
            ScrollView {
                VStack(spacing: .spaceXL) {
                    VStack(spacing: .spaceM) {
                        TablyAnimationView(.pro).frame(maxWidth: .emptyAnimationWidth)
                        Text(planSwitch.title).font(.titleMedium)
                        Text(planSwitch.message).font(.body).foregroundStyle(.secondary)
                    }
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
                    AdaptiveStack(spacing: .spaceM) {
                        Chip(
                            planSwitch.target == .proYearly ? "Annual" : "Monthly",
                            color: .retroMustard)
                        Spacer(minLength: 0)
                        Text(planSwitch.price).font(.rowTitle)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .padding(.spaceL)
                    .background(
                        Color.retroMustard.opacity(.opacityFill), in: .rect(cornerRadius: .radiusL))
                    VStack(spacing: .spaceS) {
                        Button {
                            Task { if await store.switchPlan() { dismiss() } }
                        } label: {
                            ZStack {
                                Text(planSwitch.confirmTitle).opacity(store.isBuying ? 0 : 1)
                                if store.isBuying { ProgressView() }
                            }
                        }
                        .primaryButton()
                        .disabled(store.isBuying)
                        .accessibilityIdentifier("pro.switch.confirm")
                        Button("Not Now") { dismiss() }
                            .buttonStyle(.borderless)
                            .frame(minHeight: .rowHeight)
                    }
                }
                .padding(.spaceInset)
                .onGeometryChange(for: CGFloat.self) {
                    $0.size.height
                } action: {
                    height = $0
                }
            }
            .scrollBounceBehavior(.basedOnSize)
            .fontDesign(.rounded)
            .presentationDetents(detents)
            .interactiveDismissDisabled(store.isBuying)
        }
    }

    private var detents: Set<PresentationDetent> {
        if dynamicTypeSize.isAccessibilitySize { return [.large] }
        return height > 0 ? [.height(height)] : [.medium]
    }
}
