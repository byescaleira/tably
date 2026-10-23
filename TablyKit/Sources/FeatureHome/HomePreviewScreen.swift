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
            return HomeModel(
                repositories: repositories, library: LibraryState(store: store),
                samplePerson: person)
        }
    }
#endif
