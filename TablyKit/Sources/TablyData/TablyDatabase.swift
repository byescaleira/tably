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
    let sources: any SourceStore
    let sourceReader: any SourceReader
    let saved: any SavedStore
    let offline: any OfflineStore
    let filters: any FilterStore

    init(
        credentials: any CredentialStore, cache: CacheStore,
        client: TabNewsClient = TabNewsClient(),
        drafts: any DraftStore = MemoryDraftStore(),
        library: any LibraryStore = MemoryLibraryStore(),
        safety: any SafetyStore = MemorySafetyStore(),
        voices: any VoiceStore = MemoryVoiceStore(),
        speech: any SpeechEngine = MemorySpeechEngine(),
        sources: any SourceStore = MemorySourceStore(),
        sourceReader: (any SourceReader)? = nil,
        saved: any SavedStore = MemorySavedStore(),
        offline: any OfflineStore = MemoryOfflineStore(),
        filters: any FilterStore = MemoryFilterStore()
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
        self.sources = sources
        self.sourceReader = sourceReader ?? NetworkSourceReader(cache: cache)
        self.saved = saved
        self.offline = offline
        self.filters = filters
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
        let cache = try CacheStore.open(inMemory: inMemory)
        return TablyDatabase(
            credentials: credentials, cache: cache,
            drafts: inMemory ? MemoryDraftStore() : FileDraftStore.standard(),
            library: library, safety: library,
            voices: inMemory
                ? MemoryVoiceStore() : voiceStore(backup: library),
            speech: inMemory ? MemorySpeechEngine() : speechEngine(),
            sources: startsWithoutSources ? MemorySourceStore() : library,
            sourceReader: NetworkSourceReader(cache: cache), saved: library,
            offline: inMemory ? MemoryOfflineStore() : FileOfflineStore.standard(),
            filters: library)
    }

    public var repositories: Repositories {
        Repositories(
            publications: OfflinePublicationRepository(
                base: CachedPublicationRepository(
                    network: TabNewsPublicationRepository(gateway: gateway), cache: cache),
                offline: offline),
            people: TabNewsPersonRepository(gateway: gateway),
            account: TabNewsAccountRepository(gateway: gateway, session: session),
            transfer: transfer, drafts: drafts, library: library, safety: safety, voices: voices,
            speech: speech, sources: sources, sourceReader: sourceReader,
            topics: CachedTopicCache(cache: cache), saved: saved, offline: offline,
            filters: filters)
    }
}

extension TablyDatabase {
    fileprivate static var startsWithoutSources: Bool {
        #if DEBUG
            UserDefaults.standard.bool(forKey: "tably.developer.emptySources")
        #else
            false
        #endif
    }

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
