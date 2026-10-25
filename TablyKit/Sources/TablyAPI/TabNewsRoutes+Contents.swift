import Foundation

extension TabNewsRoutes {
    public static func contents(_ query: ContentListQuery = ContentListQuery())
        -> Endpoint<[ContentPayload]>
    {
        Endpoint(.get, ["contents"], query: query.items)
    }

    public static func contents(
        of username: String, _ query: ContentListQuery = ContentListQuery()
    ) -> Endpoint<[ContentPayload]> {
        Endpoint(.get, ["contents", username], query: query.items)
    }

    public static func content(username: String, slug: String) -> Endpoint<ContentPayload> {
        Endpoint(.get, ["contents", username, slug])
    }

    public static func children(username: String, slug: String) -> Endpoint<[ContentPayload]> {
        Endpoint(.get, ["contents", username, slug, "children"])
    }

    public static func parent(username: String, slug: String) -> Endpoint<ContentPayload> {
        Endpoint(.get, ["contents", username, slug, "parent"])
    }

    public static func root(username: String, slug: String) -> Endpoint<ContentPayload> {
        Endpoint(.get, ["contents", username, slug, "root"])
    }

    public static func thumbnail(username: String, slug: String) -> Endpoint<Data> {
        Endpoint(raw: ["contents", username, slug, "thumbnail"], accept: "image/png")
    }

    public static func rss() -> Endpoint<Data> {
        Endpoint(raw: ["contents", "rss"], accept: "application/rss+xml, text/xml")
    }

    public static func createContent(_ body: NewContentBody) throws -> Endpoint<ContentPayload> {
        try Endpoint(.post, ["contents"], body: body)
    }

    public static func updateContent(
        username: String, slug: String, _ body: ContentUpdateBody
    ) throws -> Endpoint<ContentPayload> {
        guard !body.isEmpty else { throw TabNewsError.invalidRequest }
        return try Endpoint(.patch, ["contents", username, slug], body: body)
    }

    public static func deleteContent(username: String, slug: String) throws
        -> Endpoint<ContentPayload>
    {
        try updateContent(username: username, slug: slug, ContentUpdateBody(status: .deleted))
    }

    public static func rateContent(
        username: String, slug: String, _ transaction: TabcoinsTransaction
    ) throws -> Endpoint<TabcoinsPayload> {
        try Endpoint(
            .post, ["contents", username, slug, "tabcoins"],
            body: TabcoinsBody(transactionType: transaction))
    }
}
