import SwiftUI
import TablyDesignSystem

public enum ProShowcase: Sendable {
    case library, sources, filters, appearance

    public var title: String {
        switch self {
        case .library: String(appLocalized: "Read anywhere, on every device")
        case .sources: String(appLocalized: "Follow every source you like")
        case .filters: String(appLocalized: "A feed without the noise")
        case .appearance: String(appLocalized: "Make Tably yours")
        }
    }

    public var message: String {
        switch self {
        case .library:
            String(
                appLocalized:
                    "Your likes and history stay free on this device. With Tably Pro, save posts to read offline and keep your library in iCloud."
            )
        case .sources:
            String(
                appLocalized:
                    "Three sources stay free. With Tably Pro, add as many as you want.")
        case .filters:
            String(
                appLocalized:
                    "Hiding posts and blocking people stay free. With Tably Pro, mute words and topics across Tably."
            )
        case .appearance:
            String(
                appLocalized:
                    "The standard themes stay free. With Tably Pro, choose exclusive icons, colors and reading themes."
            )
        }
    }

    public var pitches: [ProPitch] {
        switch self {
        case .library: [.saved, .offline, .sync]
        case .sources: [.sources, .sync]
        case .filters: [.filters, .sync]
        case .appearance: [.icons, .themes]
        }
    }
}

public enum ProPitch: CaseIterable, Sendable {
    case saved, offline, sync, sources, filters, icons, themes, listen

    public var title: String {
        switch self {
        case .saved: String(appLocalized: "Save posts for later")
        case .offline: String(appLocalized: "Read without a connection")
        case .sync: String(appLocalized: "Your library in iCloud")
        case .sources: String(appLocalized: "Unlimited sources")
        case .filters: String(appLocalized: "Mute words and topics")
        case .icons: String(appLocalized: "Exclusive app icons")
        case .themes: String(appLocalized: "Reading themes")
        case .listen: String(appLocalized: "Listen to posts")
        }
    }

    public var message: String {
        switch self {
        case .saved:
            String(
                appLocalized: "Keep the posts you want in one list, in the order you saved them.")
        case .offline:
            String(
                appLocalized:
                    "Saved posts download with their comments and images, ready on a plane or the subway."
            )
        case .sync:
            String(
                appLocalized:
                    "Saved posts, likes, history, sources and filters on your iPhone, iPad, Mac and Apple TV."
            )
        case .sources:
            String(
                appLocalized: "Add every blog and feed you follow, and import them all from OPML.")
        case .filters:
            String(
                appLocalized:
                    "Posts with the words you mute leave the Feed, Home, Trending and Sources.")
        case .icons: String(appLocalized: "A collection of icons only Pro members can pick.")
        case .themes:
            String(appLocalized: "Sepia, Paper and Night for reading, plus exclusive colors.")
        case .listen:
            String(appLocalized: "Hear posts and comments like a podcast, with natural voices.")
        }
    }

    public var symbol: String {
        switch self {
        case .saved: "bookmark.fill"
        case .offline: "arrow.down.circle.fill"
        case .sync: "icloud.fill"
        case .sources: "dot.radiowaves.up.forward"
        case .filters: "line.3.horizontal.decrease.circle.fill"
        case .icons: "app.badge.fill"
        case .themes: "paintpalette.fill"
        case .listen: "headphones"
        }
    }
}

public struct ProShowcaseSection: View {
    @Environment(\.pro) private var pro
    private let showcase: ProShowcase

    public init(_ showcase: ProShowcase) {
        self.showcase = showcase
    }

    public var body: some View {
        if !pro.isPro {
            Section {
                ProShowcaseHero(showcase: showcase)
                ForEach(showcase.pitches, id: \.self) { ProPitchRow(pitch: $0) }
                Button(pro.actionTitle, action: pro.present)
                    .primaryButton()
                    .padding(.vertical, .spaceS)
            } header: {
                Text(verbatim: "Tably Pro").sectionTitle()
            }
        }
    }
}

private struct ProShowcaseHero: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var isShown = false
    let showcase: ProShowcase

    var body: some View {
        VStack(spacing: .spaceM) {
            SymbolBadge("crown.fill", color: .retroMustard, size: .badgeXL, style: .filled)
                .symbolEffect(.bounce, value: isShown)
            VStack(spacing: .spaceXS) {
                Text(showcase.title).font(.titleMedium)
                Text(showcase.message).font(.subheadline).foregroundStyle(.secondary)
            }
            .multilineTextAlignment(.center)
            .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, .spaceM)
        .accessibilityElement(children: .combine)
        .task { isShown = !reduceMotion }
    }
}

public struct ProPitchRow: View {
    let pitch: ProPitch

    public init(pitch: ProPitch) {
        self.pitch = pitch
    }

    public var body: some View {
        HStack(alignment: .top, spacing: .spaceM) {
            SymbolBadge(pitch.symbol, color: .retroMustard, size: .badgeM)
            VStack(alignment: .leading, spacing: .spaceHairline) {
                Text(pitch.title).font(.rowTitle)
                Text(pitch.message).font(.footnote).foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.vertical, .space2XS)
        .accessibilityElement(children: .combine)
    }
}
