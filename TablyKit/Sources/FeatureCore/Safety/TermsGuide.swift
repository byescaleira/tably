import SwiftUI
import TablyDesignSystem

struct TermsGuides: ViewModifier {
    @Environment(TablyNavigation.self) private var navigation

    func body(content: Content) -> some View {
        @Bindable var terms = navigation.terms
        content.sheet(
            isPresented: $terms.isPresented, onDismiss: terms.finish,
            content: { TermsGuide().environment(terms) })
    }
}

private struct TermsGuide: View {
    @Environment(ParticipationTerms.self) private var terms
    @Environment(\.appTint) private var appTint

    var body: some View {
        GuideSheet(
            index: 0, count: 1,
            primary: GuideAction("Agree") { terms.accept() },
            secondary: GuideAction("Cancel") { terms.decline() }
        ) {
            GuidePage(verbatim: terms.title, message: terms.message) {
                TablyAnimationView(.conversation)
            } content: {
                #if !os(tvOS)
                    if let url = ParticipationTerms.termsURL {
                        Link(destination: url) {
                            Label(terms.linkTitle, systemImage: "arrow.up.right")
                                .font(.rowDetail.weight(.semibold))
                                .frame(minHeight: .rowHeight)
                        }
                        .foregroundStyle(appTint)
                    }
                #endif
            }
        }
    }
}

extension View {
    public func termsGuides() -> some View {
        modifier(TermsGuides())
    }
}
