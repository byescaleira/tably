import Foundation
import Observation
import TablyData

@MainActor @Observable
public final class TablyServices {
    public static let shared = TablyServices()
    public var pendingURL: URL?
    @ObservationIgnored private var opening: Task<TablyDatabase, any Error>?

    private init() {}

    public func database(cloudSync: Bool) async throws -> TablyDatabase {
        if let opening {
            do { return try await opening.value } catch { self.opening = nil }
        }
        let task = Task.detached(priority: .userInitiated) {
            try TablyDatabase.open(cloudSync: cloudSync)
        }
        opening = task
        do {
            return try await task.value
        } catch {
            opening = nil
            throw error
        }
    }

    public static var launchCloudSync: Bool {
        #if targetEnvironment(simulator)
            false
        #else
            true
        #endif
    }
}
