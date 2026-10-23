import FeatureCore
import Foundation
import TablyDomain

extension HomeModel {
    public var title: String { String(appLocalized: "Home") }

    public var highlightsTitle: String { String(appLocalized: "Today's Highlights") }

    public var seeAllTitle: String { String(appLocalized: "See All") }

    public var continuingTitle: String { String(appLocalized: "Continue Reading") }

    public func summary(of record: ReadingRecord) -> PublicationSummary {
        PublicationSummary(record.publication, now: currentDate, progress: record.progress)
    }

    public var tabcoinsText: String {
        String(appLocalized: "\(isLoadingBalance ? 0 : person?.tabcoins ?? 0) tabcoins")
    }

    public var tabcoinsValue: Double { Double(isLoadingBalance ? 0 : person?.tabcoins ?? 0) }

    public var tabcashText: String {
        String(appLocalized: "\(isLoadingBalance ? 0 : person?.tabcash ?? 0) tabcash")
    }

    public var balanceChip: String { String(appLocalized: "Your Balance").uppercased(with: .app) }

    public var balanceAccessibilityLabel: String {
        [String(appLocalized: "Your Balance"), tabcoinsText, tabcashText].joined(separator: ", ")
    }

    public var invitationTitle: String { String(appLocalized: "Your tabcoins live here") }

    public var invitationMessage: String {
        String(appLocalized: "Sign in to see your tabcoins and tabcash on Home.")
    }

    public var signInTitle: String { String(appLocalized: "Sign In") }

    public var failureTitle: String {
        failure == .offline
            ? String(appLocalized: "No connection") : String(appLocalized: "Couldn't load TabNews")
    }

    public var failureMessage: String { failure?.errorDescription ?? "" }

    public func summary(of publication: Publication) -> PublicationSummary {
        PublicationSummary(publication, now: currentDate)
    }
}
