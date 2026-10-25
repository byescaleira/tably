import Foundation
import Synchronization
import UserNotifications

public enum NotificationStatus: Sendable {
    case notDetermined, allowed, denied
}

public struct Reminder: Hashable, Sendable {
    public let id: String
    public let title: String
    public let body: String
    public let components: DateComponents

    public init(id: String, title: String, body: String, components: DateComponents) {
        self.id = id
        self.title = title
        self.body = body
        self.components = components
    }
}

public protocol NotificationScheduling: Sendable {
    func status() async -> NotificationStatus
    func requestAuthorization() async -> Bool
    func replace(prefix: String, with reminders: [Reminder]) async
}

public struct SystemNotifications: NotificationScheduling {
    public init() {}

    public func status() async -> NotificationStatus {
        switch await UNUserNotificationCenter.current().notificationSettings().authorizationStatus {
        case .notDetermined: .notDetermined
        case .denied: .denied
        default: .allowed
        }
    }

    public func requestAuthorization() async -> Bool {
        (try? await UNUserNotificationCenter.current().requestAuthorization(options: [
            .alert, .sound, .badge,
        ])) ?? false
    }

    public func replace(prefix: String, with reminders: [Reminder]) async {
        let center = UNUserNotificationCenter.current()
        let stale = await center.pendingNotificationRequests().map(\.identifier).filter {
            $0.hasPrefix(prefix)
        }
        center.removePendingNotificationRequests(withIdentifiers: stale)
        #if !os(tvOS)
            for reminder in reminders {
                let content = UNMutableNotificationContent()
                content.title = reminder.title
                content.body = reminder.body
                content.sound = .default
                let trigger = UNCalendarNotificationTrigger(
                    dateMatching: reminder.components, repeats: false)
                try? await center.add(
                    UNNotificationRequest(
                        identifier: reminder.id, content: content, trigger: trigger))
            }
        #endif
    }
}

public final class MemoryNotifications: NotificationScheduling {
    private let state = Mutex((status: NotificationStatus.allowed, scheduled: [Reminder]()))

    public init(status: NotificationStatus = .allowed) {
        state.withLock { $0.status = status }
    }

    public var scheduled: [Reminder] { state.withLock { $0.scheduled } }

    public func status() async -> NotificationStatus { state.withLock { $0.status } }

    public func requestAuthorization() async -> Bool {
        state.withLock {
            if $0.status == .notDetermined { $0.status = .allowed }
            return $0.status == .allowed
        }
    }

    public func replace(prefix: String, with reminders: [Reminder]) async {
        state.withLock {
            $0.scheduled.removeAll { $0.id.hasPrefix(prefix) }
            $0.scheduled += reminders
        }
    }
}
