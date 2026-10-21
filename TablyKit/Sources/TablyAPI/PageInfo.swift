import Foundation

public struct PageInfo: Equatable, Sendable {
    public let totalRows: Int?
    public let first: Int?
    public let previous: Int?
    public let next: Int?
    public let last: Int?

    public init(
        totalRows: Int?, first: Int? = nil, previous: Int? = nil, next: Int? = nil,
        last: Int? = nil
    ) {
        self.totalRows = totalRows
        self.first = first
        self.previous = previous
        self.next = next
        self.last = last
    }

    public var hasMore: Bool { next != nil }

    init?(response: HTTPURLResponse) {
        let total = response.value(forHTTPHeaderField: "X-Pagination-Total-Rows")
            .flatMap { Int($0.trimmingCharacters(in: .whitespaces)) }
        let links = response.value(forHTTPHeaderField: "Link").map(Self.pages) ?? [:]
        guard total != nil || !links.isEmpty else { return nil }
        self.init(
            totalRows: total, first: links["first"], previous: links["prev"],
            next: links["next"], last: links["last"])
    }

    static func pages(in header: String) -> [String: Int] {
        var pages: [String: Int] = [:]
        for match in header.matches(of: /<([^>]*)>\s*;\s*rel="([a-z]+)"/) {
            let page = URLComponents(string: String(match.output.1))?.queryItems?
                .first { $0.name == "page" }?.value.flatMap { Int($0) }
            if let page { pages[String(match.output.2)] = page }
        }
        return pages
    }
}
