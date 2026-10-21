public struct Repositories: Sendable {
    public var publications: any PublicationRepository
    public var people: any PersonRepository
    public var account: any AccountRepository

    public init(
        publications: any PublicationRepository, people: any PersonRepository,
        account: any AccountRepository
    ) {
        self.publications = publications
        self.people = people
        self.account = account
    }
}
