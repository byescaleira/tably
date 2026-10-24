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
    let safety: any SafetyStore
    let voices: any VoiceStore
    let speech: any SpeechEngine

    init(
        credentials: any CredentialStore, cache: CacheStore,
        client: TabNewsClient = TabNewsClient(),
        drafts: any DraftStore = MemoryDraftStore(),
        library: any LibraryStore = MemoryLibraryStore(),
        safety: any SafetyStore = MemorySafetyStore(),
        voices: any VoiceStore = MemoryVoiceStore(),
        speech: any SpeechEngine = MemorySpeechEngine()
    ) {
        session = SessionStore(credentials: credentials)
        let gateway = TabNewsGateway(client: client, session: session)
        let account = TabNewsAccountRepository(gateway: gateway, session: session)
        self.gateway = gateway
        self.cache = cache
        self.drafts = drafts
        self.library = library
        self.safety = safety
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
        let library = try LibraryDatabase.open(inMemory: inMemory, syncs: syncsLibrary)
        return TablyDatabase(
            credentials: credentials, cache: try CacheStore.open(inMemory: inMemory),
            drafts: inMemory ? MemoryDraftStore() : FileDraftStore.standard(),
            library: library, safety: library,
            voices: inMemory
                ? MemoryVoiceStore() : voiceStore(backup: library),
            speech: inMemory ? MemorySpeechEngine() : speechEngine())
    }

    public var repositories: Repositories {
        Repositories(
            publications: CachedPublicationRepository(
                network: TabNewsPublicationRepository(gateway: gateway), cache: cache),
            people: TabNewsPersonRepository(gateway: gateway),
            account: TabNewsAccountRepository(gateway: gateway, session: session),
            transfer: transfer, drafts: drafts, library: library, safety: safety, voices: voices,
            speech: speech)
    }
}

extension TablyDatabase {
    fileprivate static func voiceStore(backup: any VoiceBackup) -> any VoiceStore {
        #if DEBUG
            if UserDefaults.standard.bool(forKey: "tably.developer.sampleVoices") {
                return SampleVoiceStore.make()
            }
        #endif
        return SyncedVoiceStore(device: .standard(), backup: backup)
    }

    fileprivate static func speechEngine() -> any SpeechEngine {
        #if DEBUG
            if UserDefaults.standard.bool(forKey: "tably.developer.sampleVoices") {
                return MemorySpeechEngine(ready: [.english: 275_000_000])
            }
        #endif
        #if canImport(FluidAudio)
            return PocketSpeechEngine.standard()
        #else
            return MemorySpeechEngine()
        #endif
    }
}
