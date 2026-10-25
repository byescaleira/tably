import Foundation

public struct PublicationDraft: Hashable, Sendable {
    public enum Problem: Hashable, Sendable {
        case missingTitle, titleTooLong, emptyBody, bodyTooLong, invalidSourceURL
    }

    public enum Status: Hashable, Sendable {
        case published, draft
    }

    public static let titleLimit = 255
    public static let bodyLimit = 20_000
    public static let sourceURLLimit = 2_000

    public var parentID: String?
    public var title: String
    public var body: String
    public var sourceURL: String
    public var status: Status

    public init(
        parentID: String? = nil, title: String = "", body: String = "", sourceURL: String = "",
        status: Status = .published
    ) {
        self.parentID = parentID
        self.title = title
        self.body = body
        self.sourceURL = sourceURL
        self.status = status
    }

    public var isComment: Bool { parentID != nil }

    public var trimmedTitle: String { title.trimmingCharacters(in: .whitespacesAndNewlines) }

    public var trimmedBody: String { body.trimmingCharacters(in: .whitespacesAndNewlines) }

    public var trimmedSourceURL: String {
        sourceURL.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    public var problems: [Problem] {
        var problems: [Problem] = []
        if !isComment && trimmedTitle.isEmpty { problems.append(.missingTitle) }
        if trimmedTitle.count > Self.titleLimit { problems.append(.titleTooLong) }
        if trimmedBody.isEmpty { problems.append(.emptyBody) }
        if trimmedBody.count > Self.bodyLimit { problems.append(.bodyTooLong) }
        if !trimmedSourceURL.isEmpty && !isWebAddress(trimmedSourceURL) {
            problems.append(.invalidSourceURL)
        }
        return problems
    }

    public var isValid: Bool { problems.isEmpty }

    private func isWebAddress(_ text: String) -> Bool {
        guard text.count <= Self.sourceURLLimit, let url = URL(string: text),
            let scheme = url.scheme?.lowercased(), let host = url.host(), !host.isEmpty
        else { return false }
        return scheme == "http" || scheme == "https"
    }
}
