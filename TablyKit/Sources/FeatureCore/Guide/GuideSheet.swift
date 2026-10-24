import SwiftUI
import TablyDesignSystem

public struct GuideSheet<Page: View>: View {
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var height: CGFloat = 560
    @State private var shownIndex = 0
    private let index: Int
    private let count: Int
    private let isWorking: Bool
    private let isDismissible: Bool
    private let back: (() -> Void)?
    private let primary: GuideAction
    private let secondary: GuideAction?
    private let page: Page

    public init(
        index: Int, count: Int, isWorking: Bool = false, isDismissible: Bool = true,
        back: (() -> Void)? = nil, primary: GuideAction, secondary: GuideAction? = nil,
        @ViewBuilder page: () -> Page
    ) {
        self.index = index
        self.count = count
        self.isWorking = isWorking
        self.isDismissible = isDismissible
        self.back = back
        self.primary = primary
        self.secondary = secondary
        self.page = page()
    }

    public var body: some View {
        ScrollView {
            content
                .onGeometryChange(for: CGFloat.self) {
                    $0.size.height
                } action: {
                    height = $0
                }
        }
        .scrollBounceBehavior(.basedOnSize)
        .frame(idealHeight: height)
        #if !os(tvOS)
            .presentationDetents(typeSize.isAccessibilitySize ? [.large] : [.height(height)])
            .presentationDragIndicator(.hidden)
        #endif
        #if !os(visionOS) && !os(tvOS)
            .presentationBackground(.sheetBackground)
        #endif
        #if os(iOS)
            .modifier(GuidePlacement())
        #endif
        .interactiveDismissDisabled(isWorking || !isDismissible)
    }

    private var content: some View {
        VStack(spacing: .spaceXL) {
            GuideTopBar(index: index, count: count, back: isWorking ? nil : back)
            page
                .id(index)
                .transition(pageTransition)
            GuideButtons(primary: primary, secondary: secondary, isWorking: isWorking)
        }
        .padding([.horizontal, .bottom], .spaceXL)
        .padding(.top, .spaceL)
        .fontDesign(.rounded)
        .animation(reduceMotion ? .easeInOut(duration: 0.2) : .smooth, value: index)
        .onChange(of: index, initial: true) { previous, index in
            shownIndex = index
            if previous != index { AccessibilityNotification.ScreenChanged(nil).post() }
        }
    }

    private var pageTransition: AnyTransition {
        guard !reduceMotion else { return .opacity }
        return .asymmetric(
            insertion: .move(edge: index >= shownIndex ? .trailing : .leading)
                .combined(with: .opacity),
            removal: .opacity)
    }
}

#if os(iOS)
    private struct GuidePlacement: ViewModifier {
        @Environment(\.verticalSizeClass) private var verticalSizeClass

        func body(content: Content) -> some View {
            if UIDevice.current.userInterfaceIdiom == .pad {
                content
                    .presentationPlacement(.center)
                    .presentationSizing(.form.fitted(horizontal: false, vertical: true))
            } else if verticalSizeClass == .compact {
                content
                    .presentationPlacement(.trailing)
                    .presentationSizing(.form)
            } else {
                content
            }
        }
    }
#endif

private struct GuideTopBar: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let index: Int
    let count: Int
    let back: (() -> Void)?

    var body: some View {
        ZStack {
            HStack(spacing: .spaceXS) {
                ForEach(0..<max(count, 0), id: \.self) { step in
                    Capsule()
                        .fill(
                            step == index
                                ? Color.accentColor : Color.secondary.opacity(.opacitySoft)
                        )
                        .frame(width: step == index ? 20 : 10, height: 10)
                }
            }
            .transaction { if reduceMotion { $0.animation = nil } }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text("Step \(index + 1) of \(count)"))
            .accessibilityHidden(count < 2)
            .opacity(count > 1 ? 1 : 0)
            if let back {
                Button("Back", systemImage: "chevron.left", action: back)
                    .labelStyle(.iconOnly)
                    .buttonBorderShape(.circle)
                    .buttonStyle(.bordered)
                    .controlSize(.large)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .frame(height: 44)
    }
}

private struct GuideButtons: View {
    let primary: GuideAction
    let secondary: GuideAction?
    let isWorking: Bool

    var body: some View {
        VStack(spacing: .spaceM) {
            Button(action: primary.perform) {
                ZStack {
                    primary.title.opacity(isWorking ? 0 : 1)
                    if isWorking { ProgressView() }
                }
            }
            .primaryButton()
            .disabled(!primary.isEnabled || isWorking)
            if let secondary {
                Button(action: secondary.perform) { secondary.title }
                    .font(.buttonLabel)
                    .buttonStyle(.borderless)
                    .disabled(!secondary.isEnabled || isWorking)
            }
        }
    }
}
