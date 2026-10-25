import FeatureCore
import Foundation
import TablyDomain

extension HomeModel {
    public var title: String { String(appLocalized: "Home") }

    public var highlightsTitle: String { String(appLocalized: "Today's Highlights") }

    public var seeAllTitle: String { String(appLocalized: "See All") }

    public func seeAllLabel(_ section: String) -> String {
        String(appLocalized: "See All \(section)")
    }

    public var continuingTitle: String { String(appLocalized: "Continue Reading") }

    public var weekChangeText: String? {
        guard let change = weekChange else { return nil }
        if change == 0 { return String(appLocalized: "No change this week") }
        let amount = abs(change).formatted(.number.locale(.app))
        return change > 0
            ? String(appLocalized: "+\(amount) this week")
            : String(appLocalized: "−\(amount) this week")
    }

    public var isWeekChangeNegative: Bool { (weekChange ?? 0) < 0 }

    public var isWeekChangeFlat: Bool { weekChange == 0 }

    public func axisDayStride(isAccessibilitySize: Bool) -> Int { isAccessibilitySize ? 7 : 3 }

    public func axisValueCount(isAccessibilitySize: Bool) -> Int { isAccessibilitySize ? 2 : 4 }

    public func dayLabel(_ day: Date) -> String {
        day.formatted(.dateTime.day().month(.abbreviated).locale(.app))
    }

    public var evolutionTitle: String { String(appLocalized: "Tabcoins, Last 14 Days") }

    public var evolutionFooter: String {
        String(appLocalized: "Tably records your balance each day you open the app.")
    }

    public func barLabel(_ bar: BalanceTrend.Bar) -> String { dayLabel(bar.day) }

    public func barValue(_ bar: BalanceTrend.Bar) -> String {
        String(appLocalized: "\(bar.tabcoins) tabcoins")
    }

    public var votesTitle: String { String(appLocalized: "Your Ratings") }

    public var suggestionsTitle: String { String(appLocalized: "For You") }

    public var suggestionsFooter: String {
        String(
            appLocalized: "Picked from today's feed by what you like, read and rate on this device."
        )
    }

    public func summary(of suggestion: Suggestion) -> PublicationSummary {
        let reason =
            switch suggestion.reason {
            case .author: String(appLocalized: "An author you like")
            case .topic(let topic): String(appLocalized: "About \(topic.capitalized(with: .app))")
            }
        return PublicationSummary(suggestion.publication, now: currentDate, activity: reason)
    }

    public var likesTitle: String { String(appLocalized: "Liked") }

    public func summary(of vote: VoteRecord) -> PublicationSummary {
        let age = PublicationSummary.age(of: vote.votedAt, now: currentDate) ?? ""
        return PublicationSummary(
            vote.publication, now: currentDate,
            activity: vote.direction == .down
                ? String(appLocalized: "Rated down \(age)")
                : String(appLocalized: "Rated up \(age)"))
    }

    public func summary(of like: LikeRecord) -> PublicationSummary {
        let age = PublicationSummary.age(of: like.likedAt, now: currentDate) ?? ""
        return PublicationSummary(
            like.publication, now: currentDate, activity: String(appLocalized: "Liked \(age)"))
    }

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
        [String(appLocalized: "Your Balance"), tabcoinsText, tabcashText, weekChangeText]
            .compactMap(\.self).joined(separator: ", ")
    }

    public var invitationTitle: String { String(appLocalized: "Your tabcoins live here") }

    public var invitationMessage: String {
        String(appLocalized: "Sign in to see your tabcoins and tabcash on Home.")
    }

    public var signInTitle: String { String(appLocalized: "Sign In") }

    public var tabcoinsGuideTitle: String { String(appLocalized: "What Are Tabcoins?") }

    public var sourcesTitle: String { String(appLocalized: "From Your Sources") }

    public var emptyHighlightsText: String { String(appLocalized: "No highlights right now") }

    public var emptyHighlightsMessage: String {
        String(appLocalized: "New posts show up here as TabNews publishes them.")
    }

    public var failureTitle: String {
        failure == .offline
            ? String(appLocalized: "No connection") : String(appLocalized: "Couldn't load TabNews")
    }

    public var failureMessage: String { failure?.errorDescription ?? "" }

    public func summary(of publication: Publication) -> PublicationSummary {
        PublicationSummary(publication, now: currentDate)
    }
}
