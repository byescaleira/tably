import Foundation
import Synchronization
import TablyData
import TablyDomain

struct StubFeed: PublicationRepository {
    struct Key: Hashable {
        let order: FeedQuery.Order
        let page: Int
    }

    struct ContentKey: Hashable {
        let scope: FeedQuery.Scope
        let page: Int
    }

    var pages: [Key: Result<Page<Publication>, TablyError>] = [:]
    var contentPages: [ContentKey: Result<Page<Publication>, TablyError>] = [:]
    var person: Result<Person, TablyError> = .failure(.missingRecord)
    var gatedPage: Int?
    let requests = Counter()
    let contentRequests = Counter()
    let outage = Switch()
    let gate = Gate()

    static func publication(_ id: String, title: String? = nil) -> Publication {
        var publication = Publication(
            id: id, reference: PublicationReference(username: "filipe", slug: "post-\(id)"))
        publication.title = title ?? "Post \(id)"
        return publication
    }

    static func page(_ ids: [String], _ page: Int = 1, next: Int? = nil) -> Page<Publication> {
        Page(items: ids.map { publication($0) }, page: page, nextPage: next)
    }

    func repositories() throws -> Repositories {
        var repositories = try TablyDatabase.open(inMemory: true).repositories
        repositories.publications = self
        repositories.people = StubPeople(result: person, outage: outage)
        return repositories
    }

    func feed(_ query: FeedQuery) async throws -> Page<Publication> {
        requests.increment()
        if outage.isOn { throw TablyError.serverUnavailable }
        if query.page == gatedPage { await gate.wait() }
        switch pages[Key(order: query.order, page: query.page)] {
        case .success(let page): return page
        case .failure(let error): throw error
        case nil: throw TablyError.onFetch
        }
    }

    func contents(of username: String, _ query: FeedQuery) async throws -> Page<Publication> {
        contentRequests.increment()
        if outage.isOn { throw TablyError.serverUnavailable }
        if query.page == gatedPage { await gate.wait() }
        switch contentPages[ContentKey(scope: query.scope, page: query.page)] {
        case .success(let page): return page
        case .failure(let error): throw error
        case nil: throw TablyError.onFetch
        }
    }

    func publication(_ reference: PublicationReference) async throws -> Publication {
        throw TablyError.onFetch
    }

    func comments(of reference: PublicationReference) async throws -> [CommentNode] {
        throw TablyError.onFetch
    }

    func parent(of reference: PublicationReference) async throws -> Publication {
        throw TablyError.onFetch
    }

    func root(of reference: PublicationReference) async throws -> Publication {
        throw TablyError.onFetch
    }

    func thumbnail(of reference: PublicationReference) async throws -> Data {
        throw TablyError.onFetch
    }

    func publish(_ draft: PublicationDraft) async throws -> Publication {
        throw TablyError.onFetch
    }

    func edit(_ reference: PublicationReference, with draft: PublicationDraft) async throws
        -> Publication
    {
        throw TablyError.onFetch
    }

    func delete(_ reference: PublicationReference) async throws {
        throw TablyError.onFetch
    }

    func vote(_ reference: PublicationReference, _ direction: VoteDirection) async throws
        -> TabcoinTotals
    {
        throw TablyError.onFetch
    }
}

final class Counter: Sendable {
    private let storage = Mutex(0)

    var value: Int { storage.withLock { $0 } }

    func increment() {
        storage.withLock { $0 += 1 }
    }
}

final class Switch: Sendable {
    private let storage = Mutex(false)

    var isOn: Bool { storage.withLock { $0 } }

    func turnOn() {
        storage.withLock { $0 = true }
    }

    func turnOff() {
        storage.withLock { $0 = false }
    }
}

final class Gate: Sendable {
    private struct State {
        var isOpen = false
        var waiting: [CheckedContinuation<Void, Never>] = []
    }

    private let storage = Mutex(State())

    var isWaiting: Bool { storage.withLock { !$0.waiting.isEmpty } }

    func wait() async {
        await withCheckedContinuation { continuation in
            let resumes = storage.withLock { state in
                if state.isOpen { return true }
                state.waiting.append(continuation)
                return false
            }
            if resumes { continuation.resume() }
        }
    }

    @MainActor func untilWaiting() async {
        while !isWaiting { await Task.yield() }
    }

    func open() {
        let waiting = storage.withLock { state in
            state.isOpen = true
            defer { state.waiting = [] }
            return state.waiting
        }
        for continuation in waiting { continuation.resume() }
    }
}

final class TestClock: Sendable {
    private let storage: Mutex<Date>

    init(_ date: Date) {
        storage = Mutex(date)
    }

    var now: Date { storage.withLock { $0 } }

    func advance(by seconds: TimeInterval) {
        storage.withLock { $0 = $0.addingTimeInterval(seconds) }
    }
}

struct StubPeople: PersonRepository {
    let result: Result<Person, TablyError>
    let outage: Switch

    func person(username: String) async throws -> Person {
        if outage.isOn { throw TablyError.serverUnavailable }
        return try result.get()
    }
}
