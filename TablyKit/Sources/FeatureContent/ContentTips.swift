#if !os(tvOS)
    import FeatureCore
    import SwiftUI
    import TablyDomain
    import TipKit

    struct LikeTip: Tip {
        var title: Text { Text("Like to Keep It") }
        var message: Text? { Text("Liked posts stay in Library, ready to read offline.") }
        var image: Image? { Image(systemName: "heart") }

        var rules: [Rule] {
            #Rule(TablyTips.postOpened) { $0.donations.count >= 2 }
        }
    }

    struct RateTip: Tip {
        static let learnMore = "learnMore"
        @Parameter static var isSignedIn: Bool = false

        var title: Text { Text("Rate with Tabcoins") }
        var message: Text? {
            Text(
                "Rate up or down to tell the community what helps. Each rating costs you 2 tabcoins."
            )
        }
        var image: Image? { Image(systemName: "arrowtriangle.up") }
        var actions: [Action] {
            [Action(id: Self.learnMore, title: String(appLocalized: "Learn More"))]
        }

        var rules: [Rule] {
            #Rule(Self.$isSignedIn) { $0 == true }
            #Rule(TablyTips.postOpened) { $0.donations.count >= 3 }
        }
    }

    struct ListenTip: Tip {
        var title: Text { Text("Listen to This Post") }
        var message: Text? { Text("Hear the post and its comments while you do something else.") }
        var image: Image? { Image(systemName: "headphones") }

        var rules: [Rule] {
            #Rule(TablyTips.postOpened) { $0.donations.count >= 4 }
        }
    }

    struct RateTipView: View {
        @Environment(ContentModel.self) private var content
        @Environment(\.showGuide) private var showGuide

        var body: some View {
            TipView(RateTip()) { action in
                if action.id == RateTip.learnMore { showGuide?(.tabcoins) }
            }
            .tipBackground(.groupedRow)
            .onChange(of: content.isSignedIn, initial: true) { _, isSignedIn in
                RateTip.isSignedIn = isSignedIn
            }
        }
    }
#endif
