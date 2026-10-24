import FeatureCore
import StoreKit
import SwiftUI
import TablyDesignSystem
import TablyDomain

public struct PaywallScreen: View {
    @Environment(StoreModel.self) private var store
    @Environment(\.dismiss) private var dismiss

    public init() {}

    public var body: some View {
        @Bindable var store = store
        NavigationStack {
            ScrollView {
                VStack(spacing: .spaceXL) {
                    PaywallHero()
                    PaywallComparison()
                    if let days = store.trialDays { PaywallTimeline(days: days) }
                    PaywallPlans()
                }
                .padding(.horizontal, .spaceInset)
                .padding(.bottom, .spaceXL)
            }
            .readableWidth()
            #if !os(tvOS)
                .safeAreaBar(edge: .bottom) { PaywallBar() }
            #endif
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button("Close", systemImage: "xmark") { dismiss() }
                }
            }
            #if os(tvOS)
                .safeAreaInset(edge: .bottom) { PaywallBar() }
            #endif
        }
        .fontDesign(.rounded)
        .interactiveDismissDisabled(store.isBuying)
        .errorAlert($store.error)
        #if os(macOS)
            .frame(minWidth: 520, minHeight: 720)
        #endif
    }
}

private struct PaywallHero: View {
    @Environment(StoreModel.self) private var store

    var body: some View {
        VStack(spacing: .spaceM) {
            TablyAnimationView(.pro).frame(maxWidth: .emptyAnimationWidth)
            Text(verbatim: "Tably Pro").font(.titleLarge)
            Text("Saved posts offline, iCloud, filters and themes on top of everything free")
                .font(.body)
                .foregroundStyle(.secondary)
            if let days = store.trialDays {
                Chip("\(days) days free, cancel anytime", color: .retroMustard, shape: .capsule)
            }
        }
        .multilineTextAlignment(.center)
        .frame(maxWidth: .infinity)
    }
}

private struct PaywallBar: View {
    @Environment(StoreModel.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var isShowingNothingToRestore = false

    var body: some View {
        VStack(spacing: .spaceS) {
            Button {
                Task { if await store.subscribe() { dismiss() } }
            } label: {
                ZStack {
                    Text(store.subscribeTitle).opacity(store.isBuying ? 0 : 1)
                    if store.isBuying { ProgressView() }
                }
            }
            .primaryButton()
            .disabled(store.selected == nil || store.isBuying)
            .accessibilityIdentifier("pro.subscribe")
            if let billing = store.billingText {
                Text(billing).font(.footnote).foregroundStyle(.secondary)
            }
            if let pending = store.pendingText {
                Text(pending).font(.footnote).foregroundStyle(.secondary)
            }
            PaywallLinks(restore: restore)
        }
        .multilineTextAlignment(.center)
        .padding(.horizontal, .spaceInset)
        .padding(.top, .spaceS)
        .padding(.bottom, .spaceM)
        .alert("Restore Purchases", isPresented: $isShowingNothingToRestore) {
        } message: {
            Text("No purchases to restore on this Apple Account.")
        }
    }

    private func restore() async {
        if await store.restore() {
            dismiss()
        } else if store.error == nil {
            isShowingNothingToRestore = true
        }
    }
}

private struct PaywallLinks: View {
    @Environment(StoreModel.self) private var store
    @State private var isRedeeming = false
    let restore: () async -> Void

    var body: some View {
        HStack(spacing: .spaceS) {
            Button("Restore") { Task { await restore() } }
            #if os(iOS) || os(visionOS)
                Text(verbatim: "·")
                Button("Redeem Code") { isRedeeming = true }
                    .offerCodeRedemption(options: [], isPresented: $isRedeeming) { _ in
                        Task { await store.refresh() }
                    }
            #endif
            #if !os(tvOS)
                if let url = StorePolicy.terms {
                    Text(verbatim: "·")
                    Link("Terms", destination: url)
                }
                if let url = StorePolicy.privacy {
                    Text(verbatim: "·")
                    Link("Privacy", destination: url)
                }
            #endif
        }
        .font(.caption)
        .buttonStyle(.plain)
        .foregroundStyle(.secondary)
        .disabled(store.isBuying)
    }
}

public enum StorePolicy {
    public static var terms: URL? { url("TablyTermsURL") }
    public static var privacy: URL? { url("TablyPrivacyURL") }

    private static func url(_ key: String) -> URL? {
        guard let value = Bundle.main.object(forInfoDictionaryKey: key) as? String, !value.isEmpty
        else { return nil }
        return URL(string: value)
    }
}
