import Foundation
import TablyDomain

enum FeedParser {
    static let summaryLength = 280

    static func parse(_ data: Data, feedURL: URL) -> SourceFeed? {
        let delegate = FeedParserDelegate()
        let parser = XMLParser(data: data)
        parser.shouldProcessNamespaces = false
        parser.delegate = delegate
        guard parser.parse() || !delegate.entries.isEmpty, delegate.isFeed else { return nil }
        let sourceID = Source.id(of: feedURL)
        let title =
            delegate.title.trimmed.isEmpty
            ? (feedURL.host() ?? feedURL.absoluteString) : delegate.title.trimmed
        let site = delegate.siteLink.flatMap { URL(string: $0.trimmed, relativeTo: feedURL) }?
            .absoluteURL
        let articles = delegate.entries.compactMap {
            article(from: $0, sourceID: sourceID, sourceTitle: title, base: feedURL)
        }
        return SourceFeed(title: title, siteURL: site, articles: articles)
    }

    private static func article(
        from entry: FeedEntry, sourceID: String, sourceTitle: String, base: URL
    ) -> SourceArticle? {
        let link = entry.link.flatMap { URL(string: $0.trimmed, relativeTo: base) }?.absoluteURL
        let id =
            entry.id.trimmed.isEmpty
            ? (link?.absoluteString ?? entry.title.trimmed) : entry.id.trimmed
        let title = HTMLMarkdown.plainText(entry.title).trimmed
        guard !id.isEmpty, !title.isEmpty else { return nil }
        let body = entry.content.trimmed.isEmpty ? entry.summary : entry.content
        let markdown = HTMLMarkdown.convert(body, base: link ?? base)
        let summarySource = entry.summary.trimmed.isEmpty ? entry.content : entry.summary
        let summary = String(HTMLMarkdown.plainText(summarySource).trimmed.prefix(summaryLength))
        return SourceArticle(
            id: id, sourceID: sourceID, sourceTitle: sourceTitle, title: title, link: link,
            author: entry.author.trimmed.isEmpty ? nil : entry.author.trimmed,
            publishedAt: FeedDate.parse(entry.date), summary: summary,
            content: markdown.isEmpty ? nil : markdown)
    }
}

struct FeedEntry {
    var id = ""
    var title = ""
    var link: String?
    var author = ""
    var date = ""
    var summary = ""
    var content = ""
}

private final class FeedParserDelegate: NSObject, XMLParserDelegate {
    var title = ""
    var siteLink: String?
    var entries: [FeedEntry] = []
    var isFeed = false
    private var current: FeedEntry?
    private var path: [String] = []
    private var text = ""
    private var markup: (name: String, depth: Int, html: String)?

    private var isInsideSource: Bool {
        guard let entry = path.lastIndex(where: { $0 == "item" || $0 == "entry" }) else {
            return false
        }
        return path[path.index(after: entry)...].contains("source")
    }

    func parser(
        _ parser: XMLParser, didStartElement elementName: String, namespaceURI: String?,
        qualifiedName qName: String?, attributes: [String: String] = [:]
    ) {
        let name = elementName.lowercased()
        if var open = markup {
            let attributes = attributes.map { " \($0.key)=\"\(HTMLEntities.escape($0.value))\"" }
            open.html += text.isEmpty ? "" : HTMLEntities.escape(text)
            open.html += "<\(elementName)\(attributes.sorted().joined())>"
            open.depth += 1
            markup = open
            text = ""
            return
        }
        if current != nil, ["content", "summary"].contains(name), attributes["type"] == "xhtml" {
            markup = (name, 0, "")
        }
        if ["rss", "feed", "rdf:rdf", "channel"].contains(name) { isFeed = true }
        if name == "item" || name == "entry" { current = FeedEntry() }
        if name == "link", !isInsideSource, let href = attributes["href"] {
            let relation = attributes["rel"] ?? "alternate"
            if relation == "alternate" {
                if current != nil {
                    if current?.link == nil { current?.link = href }
                } else if siteLink == nil {
                    siteLink = href
                }
            }
        }
        path.append(name)
        text = ""
    }

    func parser(_ parser: XMLParser, foundCharacters string: String) {
        text += string
    }

    func parser(_ parser: XMLParser, foundCDATA block: Data) {
        text += String(decoding: block, as: UTF8.self)
    }

    func parser(
        _ parser: XMLParser, didEndElement elementName: String, namespaceURI: String?,
        qualifiedName qName: String?
    ) {
        let name = elementName.lowercased()
        if var open = markup {
            open.html += HTMLEntities.escape(text)
            text = ""
            if open.depth > 0 {
                open.html += "</\(elementName)>"
                open.depth -= 1
                markup = open
                return
            }
            markup = nil
            text = open.html
        }
        defer {
            path.removeLast()
            text = ""
        }
        if name == "item" || name == "entry" {
            if let current { entries.append(current) }
            current = nil
            return
        }
        guard current != nil else {
            if name == "title", path.count <= 3, title.isEmpty { title = text }
            if name == "link", siteLink == nil, !text.trimmed.isEmpty { siteLink = text }
            return
        }
        guard !isInsideSource else { return }
        assign(name, text: text)
    }

    private func assign(_ name: String, text: String) {
        let hasValue = !text.trimmed.isEmpty
        switch name {
        case "title":
            current?.title = text
        case "link":
            if current?.link == nil, hasValue { current?.link = text }
        case "guid", "id":
            current?.id = text
        case "pubdate", "published", "dc:date", "updated":
            if current?.date.isEmpty ?? true { current?.date = text }
        case "description", "summary":
            current?.summary = text
        case "content:encoded", "content":
            current?.content = text
        case "dc:creator":
            current?.author = text
        case "name":
            if path.dropLast().last == "author" { current?.author = text }
        case "author":
            if current?.author.isEmpty ?? true, hasValue { current?.author = text }
        default:
            break
        }
    }
}

enum FeedDate {
    private static let formats = [
        "EEE, dd MMM yyyy HH:mm:ss Z", "EEE, dd MMM yyyy HH:mm:ss zzz",
        "EEE, d MMM yyyy HH:mm:ss Z",
        "EEE, d MMM yyyy HH:mm:ss zzz", "dd MMM yyyy HH:mm:ss Z", "EEE, dd MMM yyyy HH:mm Z",
        "yyyy-MM-dd'T'HH:mm:ssZ", "yyyy-MM-dd'T'HH:mm:ss.SSSZ", "yyyy-MM-dd",
    ]

    static func parse(_ text: String) -> Date? {
        let value = text.trimmed
        guard !value.isEmpty else { return nil }
        let iso = ISO8601DateFormatter()
        if let date = iso.date(from: value) { return date }
        iso.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        if let date = iso.date(from: value) { return date }
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = TimeZone(identifier: "UTC")
        for format in formats {
            formatter.dateFormat = format
            if let date = formatter.date(from: value) { return date }
        }
        return nil
    }
}

extension String {
    var trimmed: String { trimmingCharacters(in: .whitespacesAndNewlines) }
}
