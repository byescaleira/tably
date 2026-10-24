import SwiftUI
import TablyDesignSystem

struct BlockGuides: ViewModifier {
    @Environment(LibraryState.self) private var library: LibraryState?

    func body(content: Content) -> some View {
        if let library {
            @Bindable var library = library
            content.sheet(isPresented: $library.isConfirmingBlock) {
                BlockGuide().environment(library)
            }
        } else {
            content
        }
    }
}

private struct BlockGuide: View {
    @Environment(LibraryState.self) private var library

    var body: some View {
        GuideSheet(
            index: 0, count: 1,
            primary: GuideAction("Block") { Task { await library.blockConfirmed() } },
            secondary: GuideAction("Cancel") { library.pendingBlock = nil }
        ) {
            GuidePage(verbatim: library.blockGuideTitle, message: library.blockGuideMessage) {
                TablyAnimationView(.privacy)
            }
        }
    }
}

extension View {
    public func blockGuides() -> some View {
        modifier(BlockGuides())
    }
}
