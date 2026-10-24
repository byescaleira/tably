import FeatureCore
import StoreKit
import SwiftUI
import TablyDesignSystem
import TablyResource

struct AboutValuesSection: View {
    @Environment(\.featureFlags) private var flags

    var body: some View {
        Section {
            IconRow(
                "Read without an account", detail: "Posts and comments open without signing in.",
                symbol: "book", color: .retroTeal)
            IconRow(
                "Your library stays yours",
                detail: "What you like, read and rate lives on your devices and in your iCloud.",
                symbol: "lock", color: .retroDenim)
            if flags?.isOn(.voices) == true {
                IconRow(
                    "Voices made on device",
                    detail: "Listening never sends the text of a post anywhere.",
                    symbol: "waveform", color: .retroPlum)
            }
            IconRow(
                "No tracking",
                detail: "Tably adds no ads of its own and sells or shares nothing about you.",
                symbol: "hand.raised", color: .retroOlive)
        } header: {
            Text("What Tably Stands For").sectionTitle()
        }
    }
}

#if !os(tvOS)
    struct AboutShareSection: View {
        var body: some View {
            Section {
                VStack(spacing: .spaceM) {
                    VStack(spacing: .spaceXS) {
                        Text("Know someone who'd like Tably?").font(.titleMedium)
                        Text("Tably grows by word of mouth, one friend at a time.")
                            .foregroundStyle(.secondary)
                    }
                    TablyAnimationView(.launch, loops: true)
                        .frame(maxWidth: 200)
                        .accessibilityHidden(true)
                    AboutShareButton()
                }
                .multilineTextAlignment(.center)
                .frame(maxWidth: .infinity)
                .padding(.vertical, .spaceS)
            }
        }
    }

    private struct AboutShareButton: View {
        @Environment(SettingsModel.self) private var settings
        @Environment(AboutModel.self) private var about

        var body: some View {
            if let url = settings.info.appStoreURL {
                ShareLink(
                    item: url, message: Text(about.shareMessage),
                    preview: SharePreview(
                        "Tably", image: TablyResourceImage.appIcon(settings.appIcon.previewName))
                ) {
                    label
                }
                .primaryButton()
            } else {
                ShareLink(item: about.shareMessage) { label }
                    .primaryButton()
            }
        }

        private var label: some View {
            Label("Share Tably with a friend", systemImage: "square.and.arrow.up")
        }
    }
#endif

struct AboutLinksSection: View {
    @Environment(SettingsModel.self) private var settings
    @Environment(\.appTint) private var appTint

    var body: some View {
        Section {
            AboutRateRow()
            DisclosureLink {
                WhatsNewScreen()
            } label: {
                IconRow("What's New", symbol: "sparkles", color: .companion)
            }
            ForEach(Array(settings.info.links.enumerated()), id: \.element.id) { index, link in
                Link(destination: link.url) {
                    AboutLinkLabel(
                        title: link.title, symbol: link.symbol,
                        color: index.isMultiple(of: 2) ? appTint : .companion)
                }
            }
        } header: {
            Text("Help and Feedback").sectionTitle()
        }
    }
}

private struct AboutRateRow: View {
    @Environment(SettingsModel.self) private var settings
    @Environment(\.appTint) private var appTint
    @Environment(\.openURL) private var openURL
    #if !os(tvOS)
        @Environment(\.requestReview) private var requestReview
    #endif

    var body: some View {
        #if os(tvOS)
            if let url = settings.info.reviewURL {
                Button {
                    openURL(url)
                } label: {
                    label
                }
            }
        #else
            Button {
                if let url = settings.info.reviewURL { openURL(url) } else { requestReview() }
            } label: {
                label
            }
        #endif
    }

    private var label: some View {
        AboutLinkLabel(title: "Rate Tably", symbol: "star", color: appTint)
    }
}

struct AboutCreditsSection: View {
    @Environment(AboutModel.self) private var about

    var body: some View {
        Section {
            IconRow(
                "Made by one person in Brazil",
                detail: "Every message reaches the person who writes the code.", symbol: "person",
                color: .retroMustard)
            if let url = about.tabNewsURL {
                Link(destination: url) {
                    AboutLinkLabel(
                        title: "TabNews", detail: "Posts and comments, by their authors",
                        symbol: "newspaper", color: .retroOrange)
                }
            }
            if let url = about.pocketURL {
                Link(destination: url) {
                    AboutLinkLabel(
                        title: "Pocket TTS by Kyutai", detail: "Voice model · CC BY 4.0",
                        symbol: "waveform", color: .retroTeal)
                }
            }
            if let url = about.fluidAudioURL {
                Link(destination: url) {
                    AboutLinkLabel(
                        title: "FluidAudio", detail: "On-device voice · Apache License 2.0",
                        symbol: "cpu", color: .retroDenim)
                }
            }
            if let url = about.lottieURL {
                Link(destination: url) {
                    AboutLinkLabel(
                        title: "Lottie by Airbnb", detail: "Animations · Apache License 2.0",
                        symbol: "wand.and.sparkles", color: .retroPlum)
                }
            }
        } header: {
            Text("Credits").sectionTitle()
        } footer: {
            Text("Thank you for trusting Tably.")
                .frame(maxWidth: .infinity)
                .multilineTextAlignment(.center)
                .padding(.top, .spaceL)
        }
    }
}

private struct AboutLinkLabel: View {
    let title: LocalizedStringKey
    var detail: LocalizedStringKey?
    let symbol: String
    let color: Color

    var body: some View {
        HStack(spacing: .spaceS) {
            IconRow(title, detail: detail, symbol: symbol, color: color)
            Image(systemName: "arrow.up.right")
                .font(.footnote.weight(.semibold))
                .foregroundStyle(.tertiary)
                .accessibilityHidden(true)
        }
    }
}
