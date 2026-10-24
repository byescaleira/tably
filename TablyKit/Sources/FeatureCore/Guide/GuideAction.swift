import SwiftUI

public struct GuideAction {
    let title: Text
    let isEnabled: Bool
    let perform: () -> Void

    public init(_ title: LocalizedStringKey, isEnabled: Bool = true, perform: @escaping () -> Void)
    {
        self.title = Text(title)
        self.isEnabled = isEnabled
        self.perform = perform
    }

    @_disfavoredOverload
    public init<S: StringProtocol>(
        _ title: S, isEnabled: Bool = true, perform: @escaping () -> Void
    ) {
        self.title = Text(title)
        self.isEnabled = isEnabled
        self.perform = perform
    }
}
