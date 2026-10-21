import Foundation
import TablyAPI
import TablyDomain

public struct TablyDatabase: RepositoryProvider {
    public static let cloudContainer = "iCloud.tably"
    let session: SessionStore
    let gateway: TabNewsGateway
    let cache: CacheStore

    init(
        credentials: any CredentialStore, cache: CacheStore, client: TabNewsClient = TabNewsClient()
    ) {
        session = SessionStore(credentials: credentials)
        gateway = TabNewsGateway(client: client, session: session)
        self.cache = cache
    }

    public static func open(inMemory: Bool = false) throws -> TablyDatabase {
        let credentials: any CredentialStore =
            inMemory ? MemoryCredentialStore() : KeychainCredentialStore()
        return TablyDatabase(
            credentials: credentials, cache: try CacheStore.open(inMemory: inMemory))
    }

    public var repositories: Repositories {
        Repositories(
            publications: CachedPublicationRepository(
                network: TabNewsPublicationRepository(gateway: gateway), cache: cache),
            people: TabNewsPersonRepository(gateway: gateway),
            account: TabNewsAccountRepository(gateway: gateway, session: session))
    }
}
