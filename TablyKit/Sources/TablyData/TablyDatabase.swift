import Foundation
import SwiftData
import TablyAPI
import TablyDomain

public struct TablyDatabase: RepositoryProvider {
    public static let cloudContainer = "iCloud.tably"
    public let modelContainer: ModelContainer
    let store: TablyStore
    let session: SessionStore
    let gateway: TabNewsGateway
    let cache: CacheStore

    init(
        modelContainer: ModelContainer, credentials: any CredentialStore, cache: CacheStore,
        client: TabNewsClient = TabNewsClient()
    ) {
        self.modelContainer = modelContainer
        store = TablyStore(modelContainer: modelContainer)
        session = SessionStore(credentials: credentials)
        gateway = TabNewsGateway(client: client, session: session)
        self.cache = cache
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
        let credentials: any CredentialStore =
            inMemory ? MemoryCredentialStore() : KeychainCredentialStore()
        return TablyDatabase(
            modelContainer: try ModelContainer(
                for: schema, migrationPlan: TablyMigrationPlan.self,
                configurations: configuration),
            credentials: credentials, cache: try CacheStore.open(inMemory: inMemory))
    }

    public var storeURL: URL? { modelContainer.configurations.first?.url }

    public var repositories: Repositories {
        Repositories(
            items: SwiftDataItemRepository(store: store),
            publications: CachedPublicationRepository(
                network: TabNewsPublicationRepository(gateway: gateway), cache: cache),
            people: TabNewsPersonRepository(gateway: gateway),
            account: TabNewsAccountRepository(gateway: gateway, session: session))
    }
}
