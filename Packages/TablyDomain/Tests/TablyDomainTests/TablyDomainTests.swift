import Testing
import Foundation
@testable import TablyDomain

@Suite("Domain value types")
struct TablyDomainTests {
    @Test("ContentStatus decodes from verbatim API strings")
    func contentStatusDecoding() throws {
        #expect(ContentStatus(rawValue: "draft") == .draft)
        #expect(ContentStatus(rawValue: "published") == .published)
        #expect(ContentStatus(rawValue: "deleted") == .deleted)
        #expect(ContentStatus(rawValue: "firewall") == .firewall)
        #expect(ContentStatus(rawValue: "bogus") == nil)
    }

    @Test("ContentType decodes all three DB values incl. legacy pitch")
    func contentTypeDecoding() throws {
        #expect(ContentType(rawValue: "content") == .content)
        #expect(ContentType(rawValue: "pitch") == .pitch)
        #expect(ContentType(rawValue: "ad") == .ad)
    }

    @Test("ContentDeleteMode round-trips its snake_case raw value")
    func deleteModeRawValue() throws {
        #expect(ContentDeleteMode.deleteFurther.rawValue == "delete_further")
        #expect(ContentDeleteMode(rawValue: "delete_further") == .deleteFurther)
        #expect(ContentDeleteMode(rawValue: "delete") == .delete)
    }

    @Test("Strategy and TransactionType map to API values")
    func strategyAndTransaction() throws {
        #expect(Strategy(rawValue: "relevant") == .relevant)
        #expect(Strategy.allCases.count == 3)
        #expect(TransactionType.credit.rawValue == "credit")
        #expect(TransactionType.debit.rawValue == "debit")
    }

    @Test("AnalyticsResource uses kebab-case route segments")
    func analyticsResourceRawValues() throws {
        #expect(AnalyticsResource.childContent.rawValue == "child-content-published")
        #expect(AnalyticsResource.rootContent.rawValue == "root-content-published")
        #expect(AnalyticsResource.usersCreated.rawValue == "users-created")
    }

    @Test("ListContentsQuery defaults match TabNews defaults")
    func listContentsDefaults() throws {
        let q = ListContentsQuery()
        #expect(q.page == 1)
        #expect(q.perPage == 30)
        #expect(q.strategy == .relevant)
        #expect(q.withRoot == nil)
        #expect(q.withChildren == nil)
    }

    @Test("Pagination.hasMore reflects nextPage presence")
    func paginationHasMore() throws {
        let withNext = Pagination(currentPage: 1, perPage: 30, totalRows: 60, lastPage: 2, nextPage: 2, previousPage: nil)
        let atEnd = Pagination(currentPage: 2, perPage: 30, totalRows: 60, lastPage: 2, nextPage: nil, previousPage: 1)
        #expect(withNext.hasMore)
        #expect(!atEnd.hasMore)
    }

    @Test("TablyEnvironment ships production + local presets")
    func environmentPresets() throws {
        #expect(TablyEnvironment.production.apiBase.absoluteString == "https://www.tabnews.com.br/api/v1")
        #expect(TablyEnvironment.local.apiBase.absoluteString == "http://localhost:3000/api/v1")
        #expect(TablyEnvironment.production.name == "production")
        #expect(TablyEnvironment.local.name == "local")
    }

    /// Tolerant ISO8601 parser matching TabNews wire format (with OR without
    /// fractional seconds). Mirrors the strategy the Networking layer uses.
    private static func parseISO8601Tolerant(_ string: String) -> Date? {
        let fractional = ISO8601DateFormatter()
        fractional.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        if let date = fractional.date(from: string) { return date }
        let plain = ISO8601DateFormatter()
        plain.formatOptions = [.withInternetDateTime]
        return plain.date(from: string)
    }

    @Test("Content decodes from a snake_case JSON payload (with camelCase mapping)")
    func contentDecoding() throws {
        let createdAtString = "2024-01-02T03:04:05.000Z"
        let createdAt = try #require(Self.parseISO8601Tolerant(createdAtString))
        let json = """
        {
          "id": "11111111-1111-1111-1111-111111111111",
          "owner_id": "22222222-2222-2222-2222-222222222222",
          "parent_id": null,
          "slug": "hello-world",
          "title": "Hello",
          "body": "Body text",
          "status": "published",
          "type": "content",
          "source_url": null,
          "published_at": "2024-01-02T03:04:05.000Z",
          "deleted_at": null,
          "owner_username": "user",
          "tabcoins": 5,
          "tabcoins_credit": 7,
          "tabcoins_debit": 2,
          "children_deep_count": 0,
          "created_at": "2024-01-02T03:04:05.000Z",
          "updated_at": "2024-01-02T03:04:05.000Z"
        }
        """
        let decoder = JSONDecoder()
        decoder.keyDecodingStrategy = .convertFromSnakeCase
        decoder.dateDecodingStrategy = .custom { decoder in
            let container = try decoder.singleValueContainer()
            let raw = try container.decode(String.self)
            guard let date = Self.parseISO8601Tolerant(raw) else {
                throw DecodingError.dataCorruptedError(in: container, debugDescription: "invalid ISO8601 date: \(raw)")
            }
            return date
        }
        let content = try decoder.decode(Content.self, from: Data(json.utf8))
        #expect(content.ownerId.uuidString == "22222222-2222-2222-2222-222222222222")
        #expect(content.parentId == nil)
        #expect(content.status == .published)
        #expect(content.type == .content)
        #expect(content.tabcoins == 5)
        #expect(content.childrenDeepCount == 0)
        #expect(content.children == nil)
        #expect(content.createdAt == createdAt)
    }
}