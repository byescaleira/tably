import Foundation
import TablyAPI
import TablyDomain

enum TabNewsConversion {
    static func publication(_ payload: ContentPayload) -> Publication? {
        guard let id = payload.id, let slug = payload.slug, let username = payload.ownerUsername
        else { return nil }
        var publication = Publication(
            id: id, reference: PublicationReference(username: username, slug: slug),
            status: status(payload.status), kind: kind(payload.type))
        publication.ownerID = payload.ownerId
        publication.parentID = payload.parentId
        publication.title = payload.title
        publication.body = payload.body
        publication.sourceURL = payload.sourceUrl.flatMap { URL(string: $0) }
        publication.createdAt = payload.createdAt
        publication.updatedAt = payload.updatedAt
        publication.publishedAt = payload.publishedAt
        publication.tabcoins = TabcoinTotals(
            balance: payload.tabcoins ?? 0, credit: payload.tabcoinsCredit ?? 0,
            debit: payload.tabcoinsDebit ?? 0)
        publication.commentCount = payload.childrenDeepCount
        return publication
    }

    static func comment(_ payload: ContentPayload) -> CommentNode? {
        let replies = (payload.children ?? []).compactMap(comment)
        if let publication = publication(payload) {
            return .comment(publication, replies: replies)
        }
        guard let id = payload.id else { return nil }
        return .hidden(id: id, replies: replies)
    }

    static func page(
        _ payloads: [ContentPayload], info: PageInfo?, query: FeedQuery
    ) -> Page<Publication> {
        Page(
            items: payloads.compactMap(publication), page: query.page, nextPage: info?.next,
            totalCount: info?.totalRows)
    }

    static func totals(_ payload: TabcoinsPayload) -> TabcoinTotals {
        TabcoinTotals(
            balance: payload.tabcoins ?? 0, credit: payload.tabcoinsCredit ?? 0,
            debit: payload.tabcoinsDebit ?? 0)
    }

    static func person(_ payload: UserPayload) -> Person? {
        guard let id = payload.id, let username = payload.username else { return nil }
        var person = Person(id: id, username: username, bio: payload.description ?? "")
        person.tabcoins = payload.tabcoins
        person.tabcash = payload.tabcash
        person.createdAt = payload.createdAt
        return person
    }

    static func account(_ payload: UserPayload) -> Account? {
        guard let person = person(payload) else { return nil }
        var account = Account(person: person, capabilities: capabilities(payload.features ?? []))
        account.email = payload.email
        account.notifications = payload.notifications ?? true
        return account
    }

    static func capabilities(_ features: [UserFeature]) -> Set<Capability> {
        let granted = Set(features)
        var capabilities: Set<Capability> = []
        if granted.contains(.createRootContent) { capabilities.insert(.post) }
        if granted.contains(.createChildContent) { capabilities.insert(.comment) }
        if granted.contains(.updateContent) { capabilities.formUnion([.edit, .vote]) }
        if granted.contains(.updateUser) { capabilities.insert(.editProfile) }
        if !granted.isDisjoint(with: [.updateOthersContent, .banUser, .reviewFirewall]) {
            capabilities.insert(.moderate)
        }
        if granted.contains(.nuked) { capabilities.insert(.nuked) }
        return capabilities
    }

    static func listQuery(_ query: FeedQuery) -> ContentListQuery {
        let (withRoot, withChildren) =
            switch query.scope {
            case .posts: (true, false)
            case .comments: (false, true)
            case .everything: (true, true)
            }
        return ContentListQuery(
            strategy: strategy(query.order), withRoot: withRoot, withChildren: withChildren,
            page: query.page, perPage: query.pageSize)
    }

    static func newContent(_ draft: PublicationDraft) -> NewContentBody {
        NewContentBody(
            parentId: draft.parentID, title: draft.isComment ? nil : draft.trimmedTitle,
            body: draft.trimmedBody, status: status(of: draft),
            sourceUrl: draft.trimmedSourceURL.isEmpty ? nil : draft.trimmedSourceURL)
    }

    static func update(_ draft: PublicationDraft) -> ContentUpdateBody {
        ContentUpdateBody(
            title: draft.isComment ? nil : draft.trimmedTitle, body: draft.trimmedBody,
            status: status(of: draft),
            sourceUrl: draft.trimmedSourceURL.isEmpty ? nil : draft.trimmedSourceURL,
            removesSourceUrl: draft.trimmedSourceURL.isEmpty)
    }

    private static func status(of draft: PublicationDraft) -> ContentStatus {
        switch draft.status {
        case .published: .published
        case .draft: .draft
        }
    }

    private static func strategy(_ order: FeedQuery.Order) -> ContentStrategy {
        switch order {
        case .relevant: .relevant
        case .new: .new
        case .old: .old
        }
    }

    private static func status(_ status: ContentStatus?) -> Publication.Status {
        switch status {
        case .draft: .draft
        case .published: .published
        case .deleted: .deleted
        case .firewall: .firewall
        case .unknown, nil: .unknown
        }
    }

    private static func kind(_ kind: ContentKind?) -> Publication.Kind {
        switch kind {
        case .content, nil: .content
        case .ad: .ad
        case .unknown: .unknown
        }
    }
}
