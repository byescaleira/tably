import Foundation
import TablyDomain
import Testing

struct PublicationDraftTests {
    @Test func aPostNeedsATitleAndABody() {
        #expect(PublicationDraft().problems == [.missingTitle, .emptyBody])
        #expect(PublicationDraft(title: "  ", body: "\n").problems == [.missingTitle, .emptyBody])
        #expect(PublicationDraft(title: "Olá", body: "Texto").isValid)
    }

    @Test func aCommentNeedsOnlyABody() {
        #expect(PublicationDraft(parentID: "root", body: "Concordo").isValid)
        #expect(PublicationDraft(parentID: "root").problems == [.emptyBody])
        #expect(PublicationDraft(parentID: "root", body: "x").isComment)
    }

    @Test func limitsTheTitleAndTheBody() {
        let title = String(repeating: "a", count: PublicationDraft.titleLimit + 1)
        let body = String(repeating: "b", count: PublicationDraft.bodyLimit + 1)
        #expect(
            PublicationDraft(title: title, body: body).problems == [.titleTooLong, .bodyTooLong])
        let fits = PublicationDraft(
            title: String(repeating: "a", count: PublicationDraft.titleLimit),
            body: String(repeating: "b", count: PublicationDraft.bodyLimit))
        #expect(fits.isValid)
    }

    @Test(arguments: [
        ("", true), ("https://www.tabnews.com.br", true), ("http://exemplo.com/a?b=1", true),
        ("ftp://exemplo.com", false), ("exemplo.com", false), ("https://", false),
        ("javascript:alert(1)", false),
    ])
    func acceptsOnlyWebAddressesAsTheSource(source: String, valid: Bool) {
        let draft = PublicationDraft(title: "Olá", body: "Texto", sourceURL: source)
        #expect(draft.isValid == valid)
    }

    @Test func trimsWhatItSends() {
        let draft = PublicationDraft(
            title: "  Olá ", body: "\nTexto\n", sourceURL: " https://a.com ")
        #expect(draft.trimmedTitle == "Olá")
        #expect(draft.trimmedBody == "Texto")
        #expect(draft.trimmedSourceURL == "https://a.com")
    }
}
