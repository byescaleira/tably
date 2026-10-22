public struct Repositories: Sendable {
    public var publications: any PublicationRepository
    public var people: any PersonRepository
    public var account: any AccountRepository
    public var transfer: any SessionTransfer

    public init(
        publications: any PublicationRepository, people: any PersonRepository,
        account: any AccountRepository, transfer: any SessionTransfer = NoSessionTransfer()
    ) {
        self.publications = publications
        self.people = people
        self.account = account
        self.transfer = transfer
    }
}
