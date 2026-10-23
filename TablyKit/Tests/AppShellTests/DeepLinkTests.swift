import Foundation
import TablyDomain
import Testing

@testable import AppShell

struct DeepLinkTests {
    @Test(arguments: [
        ("tably://settings", DeepLink.section(.account)),
        ("tably://feed", DeepLink.section(.feed)),
        ("tably://library", DeepLink.section(.library)),
        ("tably://publish", DeepLink.section(.publish)),
        ("tably://unknown", DeepLink.route(.person(username: "unknown"), in: .home)),
        ("tably://recentes", DeepLink.section(.home)),
        ("tably://home", DeepLink.section(.home)),
        ("tably://account", DeepLink.section(.account)),
        ("tably://account/sign-in", DeepLink.route(.signIn, in: .account)),
        ("tably://account/sign-up", DeepLink.route(.signUp, in: .account)),
        ("tably://account/recovery", DeepLink.route(.recovery(email: nil), in: .account)),
        ("tably://items/new", DeepLink.section(.home)),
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
        #expect(DeepLink(url: url) == .route(.markdownPreview, in: .account))
        let editor = try #require(URL(string: "tably://developer/profile-editor"))
        #expect(DeepLink(url: editor) == .route(.profileEditorPreview, in: .account))
        let other = try #require(URL(string: "tably://developer/other"))
        #expect(DeepLink(url: other) == .section(.home))
    }

    @Test func ignoresOtherSchemes() throws {
        #expect(!DeepLink.handles(try #require(URL(string: "https://example.com"))))
    }
}
