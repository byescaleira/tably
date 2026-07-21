import Foundation
import Nebula
import TablyDomain

/// `ContentService` backed by `/contents` (flat list + CRUD).
public struct TabNewsContentService: ContentService {
    public let client: any NebulaHTTPClient

    public init(client: any NebulaHTTPClient) {
        self.client = client
    }

    public func listContents(query: ListContentsQuery) async throws(NebulaError) -> (items: [Content], pagination: Pagination?) {
        let response = try await sendChecked(client, .listContents(query))
        let items = try decodeOrThrow(client, response, as: [Content].self)
        let pagination = PaginationParser.parse(headers: response.headers, perPage: query.perPage, currentPage: query.page)
        return (items, pagination)
    }

    public func getContent(username: String, slug: String) async throws(NebulaError) -> Content {
        try await request(client, .getContent(username: username, slug: slug), as: Content.self)
    }

    public func createContent(_ body: CreateContentBody) async throws(NebulaError) -> Content {
        try await request(client, .createContent(body), as: Content.self)
    }

    public func updateContent(username: String, slug: String, body: UpdateContentBody) async throws(NebulaError) -> Content {
        try await request(client, .updateContent(username: username, slug: slug, body: body), as: Content.self)
    }

    public func deleteContent(username: String, slug: String, mode: ContentDeleteMode) async throws(NebulaError) -> Content {
        try await request(client, .deleteContent(username: username, slug: slug, mode: mode), as: Content.self)
    }
}