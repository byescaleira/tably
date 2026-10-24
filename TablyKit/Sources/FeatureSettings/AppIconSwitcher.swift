import Foundation

#if os(iOS) || os(visionOS)
    import UIKit
#endif

@MainActor
enum AppIconSwitcher {
    static var isSupported: Bool {
        #if os(iOS) || os(visionOS)
            UIApplication.shared.supportsAlternateIcons
        #else
            false
        #endif
    }

    static var current: String? {
        #if os(iOS) || os(visionOS)
            UIApplication.shared.alternateIconName
        #else
            nil
        #endif
    }

    static func set(_ name: String?) async -> Bool {
        #if os(iOS) || os(visionOS)
            guard isSupported else { return false }
            do {
                try await UIApplication.shared.setAlternateIconName(name)
                return true
            } catch {
                return false
            }
        #else
            false
        #endif
    }
}
