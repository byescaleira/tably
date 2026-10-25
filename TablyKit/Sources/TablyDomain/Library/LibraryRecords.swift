import Foundation

extension PublicationReference {
    public var key: String { "\(username)/\(slug)" }
}

public struct ReadingRecord: Hashable, Sendable, Codable {
    public var publication: Publication
    public var openedAt: Date
    public var progress: Double

    public init(publication: Publication, openedAt: Date, progress: Double = 0) {
        self.publication = publication
        self.openedAt = openedAt
        self.progress = min(max(progress, 0), 1)
    }

    public var reference: PublicationReference { publication.reference }
}

public struct LikeRecord: Hashable, Sendable, Codable {
    public var publication: Publication
    public var likedAt: Date

    public init(publication: Publication, likedAt: Date) {
        self.publication = publication
        self.likedAt = likedAt
    }

    public var reference: PublicationReference { publication.reference }
}

public struct VoteRecord: Hashable, Sendable, Codable {
    public var publication: Publication
    public var owner: String
    public var direction: VoteDirection
    public var votedAt: Date

    public init(publication: Publication, owner: String, direction: VoteDirection, votedAt: Date) {
        self.publication = publication
        self.owner = owner
        self.direction = direction
        self.votedAt = votedAt
    }

    public var reference: PublicationReference { publication.reference }
}

public struct ReadingLayout: Equatable, Sendable {
    public var bodyTop: Double
    public var bodyHeight: Double
    public var offset: Double
    public var visibleHeight: Double

    public init(
        bodyTop: Double = 0, bodyHeight: Double = 0, offset: Double = 0, visibleHeight: Double = 0
    ) {
        self.bodyTop = bodyTop
        self.bodyHeight = bodyHeight
        self.offset = offset
        self.visibleHeight = visibleHeight
    }

    public var isMeasured: Bool { bodyHeight > 0 && visibleHeight > 0 }

    public var progress: Double {
        guard isMeasured else { return 0 }
        let seen = (visibleHeight - bodyTop) / bodyHeight
        return (min(max(seen, 0), 1) * 100).rounded() / 100
    }

    public func restoreOffset(for progress: Double) -> Double {
        max(bodyTop + offset + bodyHeight * progress - visibleHeight, 0)
    }
}

public enum ReadingProgress {
    public static let started = 0.1
    public static let finished = 0.9
    public static let window: TimeInterval = 7 * 86_400
    public static let readLimit = 500

    public static func isInProgress(_ progress: Double) -> Bool {
        progress >= started && progress < finished
    }

    public static func continuing(_ reads: [ReadingRecord], now: Date) -> [ReadingRecord] {
        reads
            .filter { isInProgress($0.progress) && now.timeIntervalSince($0.openedAt) < window }
            .sorted { $0.openedAt > $1.openedAt }
    }
}
