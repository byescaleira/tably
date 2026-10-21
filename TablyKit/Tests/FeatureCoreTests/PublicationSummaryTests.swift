import FeatureCore
import Foundation
import TablyDomain
import Testing

struct PublicationSummaryTests {
    private let now = Date(timeIntervalSince1970: 1_792_587_605)

    private func publication(title: String? = "Como aprendi Swift", source: String? = nil)
        -> Publication
    {
        var publication = Publication(
            id: "1", reference: PublicationReference(username: "filipe", slug: "swift"))
        publication.title = title
        publication.sourceURL = source.flatMap(URL.init(string:))
        publication.tabcoins = TabcoinTotals(balance: 12)
        publication.commentCount = 4
        publication.publishedAt = now.addingTimeInterval(-2 * 3_600)
        return publication
    }

    @Test func detailsFollowTheSiteOrder() {
        let summary = PublicationSummary(publication(), now: now)
        let parts = summary.details.components(separatedBy: " · ")
        #expect(parts.count == 4)
        #expect(parts[0] == String(appLocalized: "\(12) tabcoins"))
        #expect(parts[1] == String(appLocalized: "\(4) comments"))
        #expect(parts[2] == "filipe")
        #expect(parts[3] == PublicationSummary.age(of: now.addingTimeInterval(-7_200), now: now))
    }

    @Test func aProfileRowLeavesTheAuthorOut() {
        let summary = PublicationSummary(publication(), now: now, showsAuthor: false)
        #expect(!summary.details.contains("filipe"))
        #expect(summary.details.components(separatedBy: " · ").count == 3)
    }

    @Test func showsTheSourceDomainWithoutWWW() {
        #expect(
            PublicationSummary(publication(source: "https://www.GitHub.com/a/b"), now: now).domain
                == "github.com")
        #expect(PublicationSummary(publication(), now: now).domain == nil)
    }

    @Test func aMissingTitleIsNamed() {
        #expect(
            PublicationSummary(publication(title: "  "), now: now).title
                == String(appLocalized: "Untitled"))
    }

    @Test func aCommentUsesTheStartOfItsText() {
        var comment = publication(title: nil)
        comment.parentID = "root"
        comment.body =
            "Concordo **muito**.\nVeja [isto](https://x.com): " + String(repeating: "a", count: 300)
        let summary = PublicationSummary(PublicationSummary.titled(comment), now: now)
        #expect(summary.title.hasPrefix("Concordo muito. Veja isto:"))
        #expect(PublicationSummary.titled(publication()).title == "Como aprendi Swift")
        #expect(summary.title.count == PublicationSummary.excerptLength + 1)
        #expect(summary.authorProfileTitle == String(appLocalized: "View Profile of \("filipe")"))
    }

    @Test func aFutureDateReadsAsNow() {
        #expect(
            PublicationSummary.age(of: now.addingTimeInterval(60), now: now)
                == PublicationSummary.age(of: now, now: now))
        #expect(PublicationSummary.age(of: nil, now: now) == nil)
    }

    @Test func sponsoredContentIsMarked() {
        var ad = publication()
        ad.kind = .ad
        let summary = PublicationSummary(ad, now: now)
        #expect(summary.isSponsored)
        #expect(summary.accessibilityLabel.contains(String(appLocalized: "Sponsored")))
        #expect(!summary.accessibilityLabel.contains(" · "))
    }
}
