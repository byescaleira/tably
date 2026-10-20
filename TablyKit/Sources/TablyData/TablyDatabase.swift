import Foundation
import SwiftData
import TablyDomain

public struct TablyDatabase: RepositoryProvider {
    public static let cloudContainer = "iCloud.tably"
    public let modelContainer: ModelContainer
    let store: TablyStore

    public init(modelContainer: ModelContainer) {
        self.modelContainer = modelContainer
        store = TablyStore(modelContainer: modelContainer)
    }

    public static func open(inMemory: Bool = false, cloudSync: Bool = true, storeURL: URL? = nil)
        throws -> TablyDatabase
    {
        let schema = Schema(versionedSchema: TablySchemaV1.self)
        let database: ModelConfiguration.CloudKitDatabase =
            inMemory || !cloudSync ? .none : .private(cloudContainer)
        let configuration =
            if let storeURL {
                ModelConfiguration(schema: schema, url: storeURL, cloudKitDatabase: database)
            } else {
                ModelConfiguration(
                    schema: schema, isStoredInMemoryOnly: inMemory, cloudKitDatabase: database)
            }
        return TablyDatabase(
            modelContainer: try ModelContainer(
                for: schema, migrationPlan: TablyMigrationPlan.self,
                configurations: configuration))
    }

    public var storeURL: URL? { modelContainer.configurations.first?.url }

    public var repositories: Repositories {
        Repositories(items: SwiftDataItemRepository(store: store))
    }
}
