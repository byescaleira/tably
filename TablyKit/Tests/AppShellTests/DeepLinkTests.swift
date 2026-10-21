import Foundation
import TablyDomain
import Testing

@testable import AppShell

struct DeepLinkTests {
    @Test(arguments: [
        ("tably://items/new", DeepLink.route(.item(id: nil), in: .home)),
        ("tably://items/abc", DeepLink.route(.item(id: "abc"), in: .home)),
        ("tably://settings", DeepLink.section(.settings)),
        ("tably://unknown", DeepLink.route(.person(username: "unknown"), in: .home)),
        ("tably://recentes", DeepLink.section(.home)),
        (
            "tably://filipe/como-aprendi-swift",
            DeepLink.route(
                .publication(PublicationReference(username: "filipe", slug: "como-aprendi-swift")),
                in: .home)
        ),
    ])
    func opensTheRightPlace(link: String, expected: DeepLink) throws {
        let url = try #require(URL(string: link))
        #expect(DeepLink.handles(url))
        #expect(DeepLink(url: url) == expected)
    }

    @Test func opensTheMarkdownPreviewInDevelopment() throws {
        let url = try #require(URL(string: "tably://developer/markdown"))
        #expect(DeepLink(url: url) == .route(.markdownPreview, in: .settings))
        let other = try #require(URL(string: "tably://developer/other"))
        #expect(DeepLink(url: other) == .section(.home))
    }

    @Test func ignoresOtherSchemes() throws {
        #expect(!DeepLink.handles(try #require(URL(string: "https://example.com"))))
    }
}
