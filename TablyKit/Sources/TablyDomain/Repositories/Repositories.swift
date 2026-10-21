public struct Repositories: Sendable {
    public var items: any ItemRepository
    public var publications: any PublicationRepository
    public var people: any PersonRepository
    public var account: any AccountRepository

    public init(
        items: any ItemRepository, publications: any PublicationRepository,
        people: any PersonRepository, account: any AccountRepository
    ) {
        self.items = items
        self.publications = publications
        self.people = people
        self.account = account
    }
}
