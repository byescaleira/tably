import SwiftUI
import TablyDomain

public enum Guide: String, CaseIterable, Identifiable, Sendable {
    case tour, tabcoins, library, translate, listen, participate, publish, safety
    case appearance, privacy

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .tour: String(appLocalized: "Meet Tably")
        case .tabcoins: String(appLocalized: "Tabcoins and Tabcash")
        case .library: String(appLocalized: "Your Library")
        case .translate: String(appLocalized: "Read in Your Language")
        case .listen: String(appLocalized: "Listen to Posts")
        case .participate: String(appLocalized: "Rate and Comment")
        case .publish: String(appLocalized: "Write a Post")
        case .safety: String(appLocalized: "Hide and Block")
        case .appearance: String(appLocalized: "Make It Yours")
        case .privacy: String(appLocalized: "Privacy")
        }
    }

    public var subtitle: String {
        switch self {
        case .tour: String(appLocalized: "The five tabs and what each one does")
        case .tabcoins: String(appLocalized: "How the community scores posts")
        case .library: String(appLocalized: "Liked, read and rated posts, even offline")
        case .translate: String(appLocalized: "Translate posts and comments on device")
        case .listen: String(appLocalized: "Hear posts and comments with a voice")
        case .participate: String(appLocalized: "Join the conversation on TabNews")
        case .publish: String(appLocalized: "Drafts on this device, then TabNews")
        case .safety: String(appLocalized: "Keep out what you don't want to see")
        case .appearance: String(appLocalized: "Theme, accent color and language")
        case .privacy: String(appLocalized: "Where your data lives")
        }
    }

    public var systemImage: String {
        switch self {
        case .tour: "sparkles"
        case .tabcoins: "arrowtriangle.up.circle"
        case .library: "books.vertical"
        case .translate: "translate"
        case .listen: "headphones"
        case .participate: "bubble.left.and.bubble.right"
        case .publish: "square.and.pencil"
        case .safety: "hand.raised"
        case .appearance: "paintbrush"
        case .privacy: "lock.shield"
        }
    }

    public var animation: TablyAnimation {
        switch self {
        case .tour: .launch
        case .tabcoins: .tabcoins
        case .library: .posts
        case .translate: .conversation
        case .listen: .voices
        case .participate: .account
        case .publish, .appearance: .editor
        case .safety: .block
        case .privacy: .privacy
        }
    }

    public var category: GuideCategory {
        switch self {
        case .tour, .tabcoins: .start
        case .library, .translate, .listen: .reading
        case .participate, .publish, .safety: .joiningIn
        case .appearance: .personalize
        case .privacy: .data
        }
    }

    public var minutes: Int {
        switch self {
        case .tour, .tabcoins, .listen, .participate, .publish: 2
        case .library, .translate, .safety, .appearance, .privacy: 1
        }
    }

    @MainActor
    public func isAvailable(flags: FeatureFlags?, isTV: Bool = Guide.isTV) -> Bool {
        switch self {
        case .translate: !isTV && flags?.isOn(.translation) != false
        case .listen: !isTV && flags?.isOn(.pro) == true && flags?.isOn(.voices) == true
        case .participate, .publish: !isTV
        case .tour, .tabcoins, .library, .safety, .appearance, .privacy: true
        }
    }

    public static var isTV: Bool {
        #if os(tvOS)
            true
        #else
            false
        #endif
    }
}

public struct ShowGuideAction {
    private let action: (Guide) -> Void

    public init(_ action: @escaping (Guide) -> Void) {
        self.action = action
    }

    public func callAsFunction(_ guide: Guide) {
        action(guide)
    }
}

extension EnvironmentValues {
    @Entry public var showGuide: ShowGuideAction?
}
