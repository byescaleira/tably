import Foundation
import TablyAPI
import TablyDomain

public struct TablyDatabase: RepositoryProvider {
    public static let cloudContainer = "iCloud.tably"
    let session: SessionStore
    let gateway: TabNewsGateway
    let cache: CacheStore
    let transfer: NetworkSessionTransfer
    let drafts: any DraftStore
    let library: any LibraryStore
    let voices: any VoiceStore
    let speech: any SpeechEngine

    init(
        credentials: any CredentialStore, cache: CacheStore,
        client: TabNewsClient = TabNewsClient(),
        drafts: any DraftStore = MemoryDraftStore(),
        library: any LibraryStore = MemoryLibraryStore(),
        voices: any VoiceStore = MemoryVoiceStore(),
        speech: any SpeechEngine = SilentSpeechEngine()
    ) {
        session = SessionStore(credentials: credentials)
        let gateway = TabNewsGateway(client: client, session: session)
        let account = TabNewsAccountRepository(gateway: gateway, session: session)
        self.gateway = gateway
        self.cache = cache
        self.drafts = drafts
        self.library = library
        self.voices = voices
        self.speech = speech
        transfer = NetworkSessionTransfer(session: session) {
            guard try await account.currentAccount() != nil else { throw TablyError.pairingFailed }
        }
    }

    public static func open(inMemory: Bool = false, syncsLibrary: Bool = false) throws
        -> TablyDatabase
    {
        let credentials: any CredentialStore =
            inMemory ? MemoryCredentialStore() : KeychainCredentialStore()
        return TablyDatabase(
            credentials: credentials, cache: try CacheStore.open(inMemory: inMemory),
            drafts: inMemory ? MemoryDraftStore() : FileDraftStore.standard(),
            library: try LibraryDatabase.open(inMemory: inMemory, syncs: syncsLibrary),
            voices: inMemory ? MemoryVoiceStore() : voiceStore(),
            speech: inMemory ? SilentSpeechEngine() : speechEngine())
    }

    public var repositories: Repositories {
        Repositories(
            publications: CachedPublicationRepository(
                network: TabNewsPublicationRepository(gateway: gateway), cache: cache),
            people: TabNewsPersonRepository(gateway: gateway),
            account: TabNewsAccountRepository(gateway: gateway, session: session),
            transfer: transfer, drafts: drafts, library: library, voices: voices,
            speech: speech)
    }
}

extension TablyDatabase {
    fileprivate static func voiceStore() -> any VoiceStore {
        #if DEBUG
            let defaults = UserDefaults.standard
            if defaults.bool(forKey: "tably.developer.sampleVoices") {
                return MemoryVoiceStore(catalog: .sample, installed: VoiceCatalog.sampleInstalled)
            }
            if let address = defaults.string(forKey: "tably.developer.voiceCatalog"),
                let url = URL(string: address)
            {
                return FileVoiceStore.standard(catalogURL: url)
            }
        #endif
        return FileVoiceStore.standard()
    }
}

extension TablyDatabase {
    fileprivate static func speechEngine() -> any SpeechEngine {
        #if canImport(FluidAudio)
            PocketSpeechEngine()
        #else
            SilentSpeechEngine()
        #endif
    }
}
