import Foundation
import Nebula
import TablyDomain

/// `HealthService` backed by `GET /status` and `GET /analytics/[resource]`.
public struct TabNewsHealthService: HealthService {
    public let client: any NebulaHTTPClient
    public init(client: any NebulaHTTPClient) { self.client = client }

    public func status() async throws(NebulaError) -> HealthStatus {
        try await request(client, .status, as: HealthStatus.self)
    }

    public func analytics(_ resource: AnalyticsResource) async throws(NebulaError) -> [AnalyticsPoint] {
        // The value field differs per resource (`respostas` / `conteudos` /
        // `cadastros`); decode tolerantly then map onto `AnalyticsPoint.value`.
        struct RawAnalyticsPoint: Decodable {
            let date: String
            let respostas: Int?
            let conteudos: Int?
            let cadastros: Int?
        }
        let raw = try await request(client, .analytics(resource: resource), as: [RawAnalyticsPoint].self)
        return raw.map { AnalyticsPoint(date: $0.date, value: $0.respostas ?? $0.conteudos ?? $0.cadastros ?? 0) }
    }
}