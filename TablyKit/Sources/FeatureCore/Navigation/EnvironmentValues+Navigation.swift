import SwiftUI

extension EnvironmentValues {
    @Entry public var open: TablyDestination = .init { _, _ in }
    @Entry public var close: CloseAction = .init {}
    @Entry public var navigationSection: AppSection = .home
    @Entry public var opensRoutes = false
    @Entry public var readingRoute: Route?
}
