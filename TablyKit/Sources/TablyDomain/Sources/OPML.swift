import Foundation

public enum OPML {
    public static func feedURLs(in data: Data) -> [URL] {
        let delegate = OPMLDelegate()
        let parser = XMLParser(data: data)
        parser.delegate = delegate
        parser.parse()
        var seen: Set<String> = []
        return delegate.urls.filter { seen.insert(Source.id(of: $0)).inserted }
    }
}

private final class OPMLDelegate: NSObject, XMLParserDelegate {
    var urls: [URL] = []

    func parser(
        _ parser: XMLParser, didStartElement elementName: String, namespaceURI: String?,
        qualifiedName qName: String?, attributes: [String: String] = [:]
    ) {
        guard elementName.lowercased() == "outline",
            let address = attributes["xmlUrl"] ?? attributes["xmlurl"],
            let url = URL(string: address.trimmingCharacters(in: .whitespaces)),
            url.scheme?.hasPrefix("http") == true
        else { return }
        urls.append(url)
    }
}

public struct SourceSuggestion: Hashable, Sendable, Identifiable {
    public let title: String
    public let feedURL: URL
    public let language: String

    public var id: String { Source.id(of: feedURL) }

    public static let all: [SourceSuggestion] = [
        ("Tecnoblog", "https://tecnoblog.net/feed/", "pt-BR"),
        ("Canaltech", "https://canaltech.com.br/rss/", "pt-BR"),
        ("Diolinux", "https://diolinux.com.br/feed", "pt-BR"),
        ("InfoQ Brasil", "https://www.infoq.com/br/feed", "pt-BR"),
        ("Swift.org Blog", "https://www.swift.org/atom.xml", "en"),
        ("Apple Developer News", "https://developer.apple.com/news/rss/news.rss", "en"),
        ("GitHub Blog", "https://github.blog/feed/", "en"),
        ("Hacker News", "https://hnrss.org/frontpage", "en"),
    ].compactMap { title, address, language in
        URL(string: address).map {
            SourceSuggestion(title: title, feedURL: $0, language: language)
        }
    }
}
