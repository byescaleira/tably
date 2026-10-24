import FeatureCore
import FeatureSettings
import Observation
import SwiftUI
import TablyDesignSystem
import TablyDomain

@MainActor @Observable
public final class LaunchProgress {
    public enum Step: CaseIterable, Sendable {
        case database, session, library

        var status: LocalizedStringKey {
            switch self {
            case .database: "Preparing your data"
            case .session: "Checking your account"
            case .library: "Loading your library"
            }
        }
    }

    public private(set) var finished: Set<Step> = []
    public private(set) var isDismissed = false

    public init() {}

    public var fraction: Double { Double(finished.count) / Double(Step.allCases.count) }
    public var isComplete: Bool { finished.count == Step.allCases.count }
    public var status: LocalizedStringKey {
        (Step.allCases.first { !finished.contains($0) } ?? .library).status
    }

    public func finish(_ step: Step) {
        finished.insert(step)
    }

    public func dismiss() {
        isDismissed = true
    }
}

public struct SplashScreen<Footer: View>: View {
    @Environment(SettingsModel.self) private var settings: SettingsModel?
    @Environment(\.appTint) private var appTint
    private let progress: Double?
    private let status: LocalizedStringKey?
    private let footer: Footer

    public init(
        progress: Double? = nil, status: LocalizedStringKey? = nil,
        @ViewBuilder footer: () -> Footer
    ) {
        self.progress = progress
        self.status = status
        self.footer = footer()
    }

    public var body: some View {
        VStack(spacing: .spaceL) {
            AppIconImage(icon: settings?.appIcon ?? .standard, size: .badgeXL * 2)
                .shadow(color: .black.opacity(.opacityFill), radius: .spaceM, y: .spaceS)
            Text(verbatim: "Tably")
                .font(.titleLarge)
                .fontDesign(.rounded)
            VStack(spacing: .spaceS) {
                if let progress {
                    ProgressView(value: progress)
                        .tint(appTint)
                        .frame(maxWidth: .ring * 2)
                }
                if let status {
                    Text(status)
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .contentTransition(.opacity)
                }
            }
            .animation(.easeOut(duration: 0.25), value: progress)
            footer
        }
        .fontDesign(.rounded)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(.groupedBackground)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Opening Tably")
        .accessibilityValue(status.map { Text($0) } ?? Text(verbatim: ""))
    }
}

public struct LaunchFailureScreen: View {
    private let message: String
    private let retry: () -> Void

    public init(message: String, retry: @escaping () -> Void) {
        self.message = message
        self.retry = retry
    }

    public var body: some View {
        AnimatedEmptyStateView(
            .trouble, title: String(appLocalized: "Couldn't open Tably"), description: message
        ) {
            Button("Try Again", action: retry).primaryButton()
        }
        .fontDesign(.rounded)
    }
}

extension SplashScreen where Footer == EmptyView {
    public init(progress: Double? = nil, status: LocalizedStringKey? = nil) {
        self.init(progress: progress, status: status) { EmptyView() }
    }
}
