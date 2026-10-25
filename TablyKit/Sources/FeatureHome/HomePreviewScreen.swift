#if DEBUG
    import FeatureCore
    import Foundation
    import SwiftUI
    import TablyDomain

    public struct HomePreviewScreen: View {
        @Environment(SessionModel.self) private var session
        @State private var model: HomeModel?

        public init() {}

        public var body: some View {
            Group {
                if let model {
                    HomeScreen().environment(model)
                } else {
                    ProgressView()
                }
            }
            .task { model = await HomeModel.sample(repositories: session.repositories) }
        }
    }

    extension HomeModel {
        static func sample(repositories: Repositories, now: Date = .now) async -> HomeModel {
            let store = MemoryLibraryStore()
            var person = Person(id: "sample", username: "tablyreader")
            person.tabcoins = 128
            person.tabcash = 64
            let today = BalanceTrend.day(of: now)
            let values = [96, 98, 101, 101, 104, 110, 109, 115, 121, 124, 128]
            for (index, value) in values.enumerated() {
                let day = today.addingTimeInterval(Double(index - values.count + 1) * 86_400)
                await store.saveBalance(
                    BalanceRecord(owner: person.id, day: day, tabcoins: value, tabcash: 64))
            }
            for index in 0..<3 {
                var publication = Publication(
                    id: "sample-\(index)",
                    reference: PublicationReference(username: "tabnews", slug: "sample-\(index)"))
                publication.title = String(appLocalized: "How I learned Swift in 30 days")
                publication.tabcoins = TabcoinTotals(balance: 12 - index, credit: 12, debit: index)
                publication.commentCount = 4 + index
                let date = now.addingTimeInterval(Double(-3_600 * (index + 1)))
                await store.saveVote(
                    VoteRecord(
                        publication: publication, owner: person.id,
                        direction: index == 1 ? .down : .up, votedAt: date))
                await store.saveLike(LikeRecord(publication: publication, likedAt: date))
            }
            for index in 0..<3 {
                var read = Publication(
                    id: "swift-\(index)",
                    reference: PublicationReference(username: "filipe", slug: "swift-\(index)"))
                read.title = "Swift concurrency \(index)"
                await store.saveRead(
                    ReadingRecord(publication: read, openedAt: now, progress: 1))
            }
            var sampled = repositories
            sampled.publications = SampleFeed(base: repositories.publications, now: now)
            return HomeModel(
                repositories: sampled, library: LibraryState(store: store),
                samplePerson: person, isProOn: { true })
        }
    }

    struct SampleFeed: PublicationRepository {
        let base: any PublicationRepository
        let now: Date

        func feed(_ query: FeedQuery) async throws -> Page<Publication> {
            let posts: [(String, String)] = [
                ("carla", "Kubernetes in a weekend"),
                ("diego", "Postgres indexes, explained"),
                ("ana", "Rust or Go for a new service?"),
                ("filipe", "Swift macros explained"),
                ("tabnews", "TabNews weekly digest"),
                ("bruno", "Swift testing in practice"),
                ("eva", "Designing a CLI"),
            ]
            let items = posts.enumerated().map { index, post in
                var publication = Publication(
                    id: "feed-\(index)",
                    reference: PublicationReference(username: post.0, slug: "feed-\(index)"))
                publication.title = post.1
                publication.tabcoins = TabcoinTotals(balance: 8 - index, credit: 8, debit: index)
                publication.commentCount = index + 1
                publication.publishedAt = now.addingTimeInterval(Double(-1_800 * (index + 1)))
                return publication
            }
            return Page(items: items, page: 1, nextPage: nil)
        }

        func contents(of username: String, _ query: FeedQuery) async throws -> Page<Publication> {
            try await base.contents(of: username, query)
        }

        func publication(_ reference: PublicationReference) async throws -> Publication {
            try await base.publication(reference)
        }

        func comments(of reference: PublicationReference) async throws -> [CommentNode] {
            try await base.comments(of: reference)
        }

        func parent(of reference: PublicationReference) async throws -> Publication {
            try await base.parent(of: reference)
        }

        func root(of reference: PublicationReference) async throws -> Publication {
            try await base.root(of: reference)
        }

        func thumbnail(of reference: PublicationReference) async throws -> Data {
            try await base.thumbnail(of: reference)
        }

        func publish(_ draft: PublicationDraft) async throws -> Publication {
            try await base.publish(draft)
        }

        func edit(_ reference: PublicationReference, with draft: PublicationDraft) async throws
            -> Publication
        {
            try await base.edit(reference, with: draft)
        }

        func delete(_ reference: PublicationReference) async throws {
            try await base.delete(reference)
        }

        func vote(_ reference: PublicationReference, _ direction: VoteDirection) async throws
            -> TabcoinTotals
        {
            try await base.vote(reference, direction)
        }
    }
#endif
