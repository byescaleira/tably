import Foundation
import TipKit

@MainActor
public enum TablyTips {
    nonisolated public static let postOpened = Tips.Event(id: "tably.tips.postOpened")
    private static let showAllKey = "tably.tips.showAll"
    private static let hiddenKey = "tably.tips.hidden"
    private static var isConfigured = false

    public static func configure(cloudContainer: String?, defaults: UserDefaults = .standard) {
        if defaults.bool(forKey: hiddenKey) {
            Tips.hideAllTipsForTesting()
        } else if defaults.bool(forKey: showAllKey) {
            defaults.removeObject(forKey: showAllKey)
            try? Tips.resetDatastore()
            Tips.showAllTipsForTesting()
        }
        var options: [Tips.ConfigurationOption] = [.displayFrequency(.daily)]
        if let cloudContainer {
            options.append(.cloudKitContainer(.named(cloudContainer)))
        }
        try? Tips.configure(options)
        isConfigured = true
    }

    public static func record(_ event: Tips.Event<Tips.EmptyDonation>) async {
        guard isConfigured else { return }
        await event.donate()
    }

    public static func showAllOnNextLaunch(defaults: UserDefaults = .standard) {
        defaults.set(true, forKey: showAllKey)
    }
}
