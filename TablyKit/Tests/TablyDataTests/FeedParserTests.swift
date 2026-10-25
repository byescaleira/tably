import Foundation
import TablyDomain
import Testing

@testable import TablyData

struct FeedParserTests {
    private let feedURL = URL(string: "https://blog.example.com/feed")!

    @Test func readsAnRSSFeedWithContentAndAuthors() throws {
        let rss = """
            <?xml version="1.0"?>
            <rss version="2.0" xmlns:content="http://purl.org/rss/1.0/modules/content/"
              xmlns:dc="http://purl.org/dc/elements/1.1/">
            <channel>
              <title>Example Blog</title>
              <link>https://blog.example.com</link>
              <item>
                <title>Hello &amp; welcome</title>
                <link>https://blog.example.com/hello</link>
                <guid>post-1</guid>
                <pubDate>Fri, 23 Oct 2026 10:00:00 +0000</pubDate>
                <dc:creator>Ana</dc:creator>
                <description><![CDATA[<p>A short <b>summary</b>.</p>]]></description>
                <content:encoded><![CDATA[<h2>Intro</h2><p>Body with <a href="/x">a link</a>.</p>]]></content:encoded>
              </item>
            </channel>
            </rss>
            """
        let feed = try #require(FeedParser.parse(Data(rss.utf8), feedURL: feedURL))
        #expect(feed.title == "Example Blog")
        #expect(feed.siteURL?.absoluteString == "https://blog.example.com")
        let article = try #require(feed.articles.first)
        #expect(article.title == "Hello & welcome")
        #expect(article.id == "post-1")
        #expect(article.author == "Ana")
        #expect(article.summary == "A short summary .")
        #expect(article.publishedAt == Date(timeIntervalSince1970: 1_792_749_600))
        #expect(article.content == "## Intro\n\nBody with [a link](https://blog.example.com/x).")
    }

    @Test func readsAnAtomFeed() throws {
        let atom = """
            <feed xmlns="http://www.w3.org/2005/Atom">
              <title>Swift.org</title>
              <link href="https://www.swift.org/" rel="alternate"/>
              <entry>
                <title>Swift 7</title>
                <id>tag:swift.org,2026:7</id>
                <link href="https://www.swift.org/blog/swift-7/"/>
                <published>2026-10-20T12:00:00Z</published>
                <author><name>The Swift Team</name></author>
                <summary>What changed.</summary>
              </entry>
            </feed>
            """
        let feed = try #require(FeedParser.parse(Data(atom.utf8), feedURL: feedURL))
        #expect(feed.title == "Swift.org")
        let article = try #require(feed.articles.first)
        #expect(article.link?.absoluteString == "https://www.swift.org/blog/swift-7/")
        #expect(article.author == "The Swift Team")
        #expect(article.summary == "What changed.")
        #expect(article.content == "What changed.")
        #expect(article.publishedAt != nil)
    }

    @Test func htmlIsNotAFeed() {
        let html = "<html><head><title>Site</title></head><body><p>Hi</p></body></html>"
        #expect(FeedParser.parse(Data(html.utf8), feedURL: feedURL) == nil)
    }

    @Test func discoversFeedLinksInAPage() throws {
        let html = """
            <head><link rel="alternate" type="application/rss+xml" href="/feed.xml">
            <link rel="stylesheet" href="/style.css"></head>
            """
        let base = try #require(URL(string: "https://site.example.com/post"))
        #expect(
            FeedDiscovery.links(in: html, base: base).map(\.absoluteString)
                == ["https://site.example.com/feed.xml"])
    }

    @Test func htmlBecomesMarkdown() {
        let html = """
            <p>One &mdash; <em>two</em></p><ul><li>a</li><li>b</li></ul>
            <pre><code>let x = 1
            </code></pre><blockquote><p>quote</p></blockquote>
            <img src="https://img.example.com/a.png" alt="A"><script>bad()</script>
            """
        let markdown = HTMLMarkdown.convert(html, base: nil)
        #expect(markdown.contains("One — *two*"))
        #expect(markdown.contains("- a\n- b"))
        #expect(markdown.contains("```\nlet x = 1\n```"))
        #expect(markdown.contains("> quote"))
        #expect(markdown.contains("![A](https://img.example.com/a.png)"))
        #expect(!markdown.contains("bad()"))
    }

    @Test func datesInTheUsualFeedFormats() {
        #expect(FeedDate.parse("Fri, 23 Oct 2026 10:00:00 GMT") != nil)
        #expect(FeedDate.parse("2026-10-20T12:00:00.123Z") != nil)
        #expect(FeedDate.parse("2026-10-20") != nil)
        #expect(FeedDate.parse("someday") == nil)
    }

    @Test func anAtomSourceDoesNotReplaceTheEntry() throws {
        let atom = """
            <feed xmlns="http://www.w3.org/2005/Atom">
              <title>Planet</title>
              <entry>
                <title>First</title>
                <id>tag:planet,1</id>
                <link href="https://a.example.com/first"/>
                <source><id>tag:a</id><title>A Blog</title><link href="https://a.example.com/"/></source>
              </entry>
              <entry>
                <title>Second</title>
                <id>tag:planet,2</id>
                <source><id>tag:a</id><title>A Blog</title></source>
              </entry>
            </feed>
            """
        let feed = try #require(FeedParser.parse(Data(atom.utf8), feedURL: feedURL))
        #expect(feed.articles.map(\.title) == ["First", "Second"])
        #expect(feed.articles.map(\.id) == ["tag:planet,1", "tag:planet,2"])
        #expect(feed.articles.first?.link?.absoluteString == "https://a.example.com/first")
    }

    @Test func xhtmlContentKeepsItsMarkup() throws {
        let atom = """
            <feed xmlns="http://www.w3.org/2005/Atom">
              <title>Blog</title>
              <entry>
                <title>Post</title>
                <id>1</id>
                <content type="xhtml"><div xmlns="http://www.w3.org/1999/xhtml"><p>One <b>bold</b> word.</p></div></content>
              </entry>
            </feed>
            """
        let feed = try #require(FeedParser.parse(Data(atom.utf8), feedURL: feedURL))
        #expect(feed.articles.first?.content == "One **bold** word.")
    }

    @Test func aBrokenFeedIsNotAFeed() {
        let broken = "<rss><channel><title>Oops</title><item><title>Half"
        #expect(FeedParser.parse(Data(broken.utf8), feedURL: feedURL)?.articles.isEmpty != false)
    }

    @Test func commonFeedPathsComeFromTheSiteRootInOrder() throws {
        let site = try #require(URL(string: "https://site.example.com/blog/post"))
        #expect(
            FeedDiscovery.candidates(for: site).map(\.absoluteString)
                == FeedDiscovery.commonPaths.map { "https://site.example.com/" + $0 })
    }

    @Test func plainHTTPFeedsAreReadOverHTTPS() throws {
        let plain = try #require(URL(string: "http://site.example.com/feed"))
        #expect(NetworkSourceReader.secure(plain).absoluteString == "https://site.example.com/feed")
    }

    @Test func htmlTextIsEscapedAndSelfClosingScriptsSkipNothing() {
        let html = """
            <p>5 * 3 &lt;tag&gt; and_name #1</p><script src="a.js"/><p>Still here &amp; more</p>
            """
        let markdown = HTMLMarkdown.convert(html, base: nil)
        #expect(markdown.contains("5 \\* 3 \\<tag\\> and\\_name \\#1"))
        #expect(markdown.contains("Still here & more"))
    }
}
