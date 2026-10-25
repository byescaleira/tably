import FeatureCore
import FeatureSettings
import FeatureStore
import StoreKit
import SwiftUI

struct ProPresentation: ViewModifier {
    @Environment(StoreModel.self) private var store
    @Environment(SavedLibrary.self) private var saved
    @Environment(SettingsModel.self) private var settings: SettingsModel?
    @Environment(LibraryState.self) private var library
    @Environment(TablyNavigation.self) private var navigation
    @Environment(OnboardingModel.self) private var onboarding
    @Environment(LaunchProgress.self) private var launch
    @Environment(\.featureFlags) private var flags
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.openURL) private var openURL

    func body(content: Content) -> some View {
        @Bindable var navigation = navigation
        content
            .sheet(isPresented: $navigation.isShowingPaywall) {
                PaywallScreen().environment(store)
            }
            #if os(iOS) || os(visionOS)
                .manageSubscriptionsSheet(isPresented: $navigation.isManagingSubscription)
            #elseif os(macOS)
                .onChange(of: navigation.isManagingSubscription) { _, isManaging in
                    guard isManaging else { return }
                    navigation.isManagingSubscription = false
                    if let url = URL(string: "https://apps.apple.com/account/subscriptions") {
                        openURL(url)
                    }
                }
            #endif
            .task(
                id: OfferKey(
                    launch: launch.isDismissed, onboarding: onboarding.isDone,
                    store: store.hasRefreshed, presenting: onboarding.isPresented)
            ) {
                await offer()
            }
            .onChange(of: scenePhase) { _, phase in
                guard phase == .active else { return }
                Task { await store.refresh() }
                Task { await saved.refresh() }
            }
            .task(id: ProStyleKey(isPro: isPro, isKnown: store.hasRefreshed)) {
                guard store.hasRefreshed else { return }
                settings?.isProActive = isPro
                library.filtersEnabled = isPro
                await settings?.dropProStyle()
            }
            .environment(\.pro, ProGate.access(store: store, flags: flags, navigation: navigation))
    }

    private var isPro: Bool { ProGate.isPro(store: store, flags: flags) }

    private func offer() async {
        guard launch.isDismissed, onboarding.isDone, !onboarding.isPresented,
            flags?.isOn(.pro) != false, store.isPaywallOfferDue()
        else { return }
        try? await Task.sleep(for: .milliseconds(500))
        guard !Task.isCancelled, navigation.sheet == nil, navigation.guide == nil,
            !navigation.isShowingPaywall
        else { return }
        store.markPaywallOffered()
        navigation.isShowingPaywall = true
    }
}

private struct ProStyleKey: Hashable {
    let isPro: Bool
    let isKnown: Bool
}

private struct OfferKey: Hashable {
    let launch: Bool
    let onboarding: Bool
    let store: Bool
    let presenting: Bool
}

public struct StandaloneProAccess: ViewModifier {
    @Environment(StoreModel.self) private var store
    @Environment(\.featureFlags) private var flags
    @State private var isShowingPaywall = false

    public init() {}

    public func body(content: Content) -> some View {
        content
            .sheet(isPresented: $isShowingPaywall) { PaywallScreen().environment(store) }
            .environment(
                \.pro,
                ProAccess(
                    entitlement: store.entitlement, isEnforced: flags?.isOn(.pro) != false,
                    isOnHold: store.isOnHold
                ) {
                    isShowingPaywall = true
                })
    }
}
