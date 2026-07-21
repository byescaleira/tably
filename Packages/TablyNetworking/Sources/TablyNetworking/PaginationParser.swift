import Foundation
import TablyDomain

/// Parses TabNews offset pagination from the `Link` + `X-Pagination-Total-Rows`
/// response headers. Returns `nil` when the total-rows header is absent (the
/// endpoint isn't paginated).
enum PaginationParser {
    static func parse(headers: [String: String], perPage: Int, currentPage: Int) -> Pagination? {
        guard let totalString = headers.firstValueCaseInsensitive("X-Pagination-Total-Rows"),
              let total = Int(totalString) else { return nil }

        let links = parseLinkHeader(headers.firstValueCaseInsensitive("Link") ?? "")
        let next = links["next"].flatMap(page(from:))
        let prev = links["prev"].flatMap(page(from:))
        let last = links["last"].flatMap(page(from:))
            ?? max(1, Int((Double(total) / Double(max(1, perPage))).rounded(.up)))

        return Pagination(
            currentPage: currentPage,
            perPage: perPage,
            totalRows: total,
            lastPage: last,
            nextPage: next,
            previousPage: prev
        )
    }

    /// Splits a `Link` header into `[rel: url]` (`rel="next"`, `rel="last"`, …).
    private static func parseLinkHeader(_ header: String) -> [String: String] {
        var result: [String: String] = [:]
        for part in header.split(separator: ",") {
            let trimmed = part.trimmingCharacters(in: .whitespaces)
            guard let urlStart = trimmed.range(of: "<"),
                  let urlEnd = trimmed.range(of: ">", range: urlStart.upperBound..<trimmed.endIndex) else { continue }
            let url = String(trimmed[urlStart.upperBound..<urlEnd.lowerBound])
            guard let relRange = trimmed.range(of: "rel=\"") else { continue }
            let relStart = relRange.upperBound
            guard let relEnd = trimmed.range(of: "\"", range: relStart..<trimmed.endIndex) else { continue }
            let rel = String(trimmed[relStart..<relEnd.lowerBound])
            result[rel] = url
        }
        return result
    }

    /// Extracts the `page` query value from a Link URL.
    private static func page(from url: String) -> Int? {
        guard let comps = URLComponents(string: url),
              let item = comps.queryItems?.first(where: { $0.name == "page" }),
              let value = item.value,
              let n = Int(value) else { return nil }
        return n
    }
}

extension Dictionary where Key == String, Value == String {
    /// Case-insensitive header lookup (HTTP header names are case-insensitive).
    func firstValueCaseInsensitive(_ name: String) -> String? {
        let lower = name.lowercased()
        return first(where: { $0.key.lowercased() == lower })?.value
    }
}