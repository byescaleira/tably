import SwiftUI
import TablyDesignSystem

public enum ReadingLayout: Equatable, Sendable {
    case stack
    case columns
    case folded(Axis)

    public init(_ context: LayoutContext, opensRoutesBeside: Bool) {
        guard opensRoutesBeside, !context.isAccessibilitySize else {
            self = .stack
            return
        }
        if case .folded(let axis, _) = context.posture {
            self = .folded(axis)
        } else {
            self = context.opensRoutesBeside ? .columns : .stack
        }
    }

    public func splits(_ section: AppSection) -> Bool {
        switch self {
        case .stack: false
        case .columns: section.readsBeside
        case .folded: true
        }
    }

    public var readingComesFirst: Bool {
        self == .folded(.vertical)
    }
}
