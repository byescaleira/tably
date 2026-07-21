import Foundation
import Nebula
import TablyDomain

/// `ContentTreeService` backed by the `/contents/[username]/[slug]/{children,parent,root,thumbnail}` routes.
public struct TabNewsContentTreeService: ContentTreeService {
    public let client: any NebulaHTTPClient

    public init(client: any NebulaHTTPClient) {
        self.client = client
    }

    public func children(username: String, slug: String) async throws(NebulaError) -> [Content] {
        try await request(client, .children(username: username, slug: slug), as: [Content].self)
    }

    public func parent(username: String, slug: String) async throws(NebulaError) -> Content {
        try await request(client, .parent(username: username, slug: slug), as: Content.self)
    }

    public func root(username: String, slug: String) async throws(NebulaError) -> Content {
        try await request(client, .root(username: username, slug: slug), as: Content.self)
    }

    public func thumbnail(username: String, slug: String) async throws(NebulaError) -> Data {
        let response = try await sendChecked(client, .thumbnail(username: username, slug: slug))
        try ensureSuccess(response)
        return response.body
    }
}