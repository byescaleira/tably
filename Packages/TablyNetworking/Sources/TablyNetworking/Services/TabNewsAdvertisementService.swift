import Foundation
import Nebula
import TablyDomain

/// `AdvertisementService` backed by `GET /sponsored-beta` (returns an array).
public struct TabNewsAdvertisementService: AdvertisementService {
    public let client: any NebulaHTTPClient
    public init(client: any NebulaHTTPClient) { self.client = client }

    public func sponsored() async throws(NebulaError) -> [Advertisement] {
        try await request(client, .sponsored, as: [Advertisement].self)
    }
}