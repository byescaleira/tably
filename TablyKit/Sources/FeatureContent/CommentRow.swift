import FeatureCore
import Foundation
import SwiftUI
import TablyDomain

public struct CommentRow: Identifiable, Hashable, Sendable {
    public let id: String
    public let depth: Int
    public let author: String?
    public let details: String?
    public let replyingTo: String?
    public let isCollapsed: Bool
    public let hiddenReplies: Int
    public var isBlocked = false

    public var isRemoved: Bool { author == nil }

    public var profileTitle: String? {
        author.map { String(appLocalized: "View Profile of \($0)") }
    }

    public var authorText: String {
        if isBlocked { return String(appLocalized: "Comment from a blocked person") }
        return author ?? String(appLocalized: "Comment removed")
    }

    public var authorSymbol: String {
        isRemoved
            ? "person.crop.circle.badge.xmark"
            : InitialSymbol.of(author, fallback: "person.crop.circle.fill")
    }

    public var bylineDetails: String? { details.map { "· \($0)" } }

    public var replyingText: String? {
        replyingTo.map { String(appLocalized: "Replying to @\($0)") }
    }

    public var accessibilityLabel: String {
        ([authorText] + (details.map { [$0.replacingOccurrences(of: " · ", with: ", ")] } ?? [])
            + [replyingText, hiddenText].compactMap(\.self))
            .joined(separator: ", ")
    }

    public var hiddenText: String? {
        isCollapsed && hiddenReplies > 0
            ? String(appLocalized: "\(hiddenReplies) replies hidden") : nil
    }

    public var authorStyle: HierarchicalShapeStyle { isRemoved ? .secondary : .primary }
}
