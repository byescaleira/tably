import Foundation
import Synchronization
import TablyDomain
import Testing

@testable import FeatureCore

@MainActor
struct SavedLibraryTests {
    nonisolated private static let now = Date(timeIntervalSince1970: 1_792_587_605)

    private static func post(_ slug: String, body: String) -> Publication {
        var post = Publication(
            id: slug, reference: PublicationReference(username: "ana", slug: slug))
        post.title = slug
        post.body = body
        return post
    }

    @Test func savingDownloadsThePostCommentsAndImages() async throws {
        let post = Self.post("swift", body: "Hi ![chart](https://img.example.com/a.png)")
        var reply = Self.post("reply", body: "See <img src=\"https://img.example.com/b.png\">")
        reply.parentID = "swift"
        let repository = SavedRepository(
            posts: [post.reference.key: post], comments: [.comment(reply, replies: [])])
        let offline = MemoryOfflineStore()
        let fetched = Mutex<[String]>([])
        let saved = SavedLibrary(
            store: MemorySavedStore(), offline: offline, publications: repository,
            loader: { url in
                fetched.withLock { $0.append(url.absoluteString) }
                return Data([1, 2, 3])
            }, now: { Self.now })
        await saved.load()
        await saved.save(post)
        #expect(saved.isSaved(post.reference))
        #expect(saved.status(of: post.reference) == .downloaded)
        let stored = try #require(await offline.post(post.reference))
        #expect(stored.comments.count == 1)
        #expect(stored.images.count == 2)
        #expect(
            fetched.withLock { $0.sorted() }
                == ["https://img.example.com/a.png", "https://img.example.com/b.png"])
    }

    @Test func imagesStopAtTheTotalLimitOfAPost() async throws {
        let body = (1...4).map { "![i](https://img.example.com/\($0).png)" }.joined(separator: " ")
        let post = Self.post("big", body: body)
        let repository = SavedRepository(posts: [post.reference.key: post], comments: [])
        let offline = MemoryOfflineStore()
        let saved = SavedLibrary(
            store: MemorySavedStore(), offline: offline, publications: repository,
            loader: { _ in Data(count: SavedImages.maxBytes * 2) }, now: { Self.now })
        await saved.save(post)
        let stored = try #require(await offline.post(post.reference))
        #expect(stored.images.count == 2)
    }

    @Test func offlineSavingWaitsAndRetries() async throws {
        let post = Self.post("go", body: "Text")
        let repository = SavedRepository(posts: [post.reference.key: post], comments: [])
        repository.isOffline = true
        let offline = MemoryOfflineStore()
        let saved = SavedLibrary(
            store: MemorySavedStore(), offline: offline, publications: repository,
            loader: { _ in Data() }, now: { Self.now })
        await saved.save(post)
        #expect(saved.status(of: post.reference) == .waiting)
        repository.isOffline = false
        await saved.downloadMissing()
        #expect(saved.status(of: post.reference) == .downloaded)
    }

    @Test func aSyncedRecordDownloadsOnLoadAndRemovingDeletesFiles() async throws {
        let post = Self.post("rust", body: "Text")
        let repository = SavedRepository(posts: [post.reference.key: post], comments: [])
        let offline = MemoryOfflineStore()
        let store = MemorySavedStore([SavedRecord(publication: post, savedAt: Self.now)])
        let saved = SavedLibrary(
            store: store, offline: offline, publications: repository, loader: { _ in Data() },
            now: { Self.now })
        await saved.load()
        #expect(saved.status(of: post.reference) == .downloaded)
        await saved.remove(post.reference)
        #expect(await offline.post(post.reference) == nil)
        #expect(await store.saved().isEmpty)
        #expect(saved.status(of: post.reference) == nil)
    }

    @Test func imagesThatMissTheNetworkKeepTheSavedPostWaiting() async throws {
        let post = Self.post("img", body: "![a](https://img.example.com/a.png)")
        let repository = SavedRepository(posts: [post.reference.key: post], comments: [])
        let saved = SavedLibrary(
            store: MemorySavedStore(), offline: MemoryOfflineStore(), publications: repository,
            loader: { _ in throw URLError(.notConnectedToInternet) }, now: { Self.now })
        await saved.save(post)
        #expect(saved.status(of: post.reference) == .waiting)
    }

    @Test func imagesComeFromMarkdownAndHTMLOnce() {
        let text = """
            ![a](https://x.com/1.png) ![b](https://x.com/1.png "t") <img src='https://x.com/2.jpg'>
            ![local](/relative.png) ![plain](http://x.com/3.png) ![lan](https://192.168.0.1/a.png)
            ![box](https://nas.local/a.png) ![host](https://intranet/a.png)
            ![short](https://127.1/a.png) ![hex](https://0x7f.0.0.1/a.png) ![v6](https://[::1]/a.png)
            """
        #expect(SavedImages.urls(in: text) == ["https://x.com/1.png", "https://x.com/2.jpg"])
        #expect(SavedImages.name(of: "a") != SavedImages.name(of: "b"))
    }
}

final class SavedRepository: PublicationRepository, @unchecked Sendable {
    let posts: [String: Publication]
    let comments: [CommentNode]
    var isOffline = false

    init(posts: [String: Publication], comments: [CommentNode]) {
        self.posts = posts
        self.comments = comments
    }

    func feed(_ query: FeedQuery) async throws -> Page<Publication> {
        Page(items: [], page: 1, nextPage: nil)
    }

    func contents(of username: String, _ query: FeedQuery) async throws -> Page<Publication> {
        Page(items: [], page: 1, nextPage: nil)
    }

    func publication(_ reference: PublicationReference) async throws -> Publication {
        if isOffline { throw TablyError.offline }
        guard let post = posts[reference.key] else { throw TablyError.missingRecord }
        return post
    }

    func comments(of reference: PublicationReference) async throws -> [CommentNode] {
        if isOffline { throw TablyError.offline }
        return comments
    }

    func parent(of reference: PublicationReference) async throws -> Publication {
        throw TablyError.missingRecord
    }

    func root(of reference: PublicationReference) async throws -> Publication {
        throw TablyError.missingRecord
    }

    func thumbnail(of reference: PublicationReference) async throws -> Data { Data() }

    func publish(_ draft: PublicationDraft) async throws -> Publication {
        throw TablyError.missingRecord
    }

    func edit(_ reference: PublicationReference, with draft: PublicationDraft) async throws
        -> Publication
    {
        throw TablyError.missingRecord
    }

    func delete(_ reference: PublicationReference) async throws {}

    func vote(_ reference: PublicationReference, _ direction: VoteDirection) async throws
        -> TabcoinTotals
    {
        TabcoinTotals()
    }
}
