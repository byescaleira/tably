public struct Repositories: Sendable {
    public var publications: any PublicationRepository
    public var people: any PersonRepository
    public var account: any AccountRepository
    public var transfer: any SessionTransfer
    public var drafts: any DraftStore
    public var library: any LibraryStore
    public var safety: any SafetyStore
    public var voices: any VoiceStore
    public var speech: any SpeechEngine
    public var sources: any SourceStore
    public var sourceReader: any SourceReader
    public var topics: any TopicCache

    public init(
        publications: any PublicationRepository, people: any PersonRepository,
        account: any AccountRepository, transfer: any SessionTransfer = NoSessionTransfer(),
        drafts: any DraftStore = MemoryDraftStore(),
        library: any LibraryStore = MemoryLibraryStore(),
        safety: any SafetyStore = MemorySafetyStore(),
        voices: any VoiceStore = MemoryVoiceStore(),
        speech: any SpeechEngine = MemorySpeechEngine(),
        sources: any SourceStore = MemorySourceStore(),
        sourceReader: any SourceReader = MemorySourceReader(),
        topics: any TopicCache = MemoryTopicCache()
    ) {
        self.publications = publications
        self.people = people
        self.account = account
        self.transfer = transfer
        self.drafts = drafts
        self.library = library
        self.safety = safety
        self.voices = voices
        self.speech = speech
        self.sources = sources
        self.sourceReader = sourceReader
        self.topics = topics
    }
}
