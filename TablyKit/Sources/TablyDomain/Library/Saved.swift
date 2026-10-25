import CryptoKit
import Foundation
import Synchronization

public struct SavedRecord: Hashable, Sendable, Codable {
    public var publication: Publication
    public var savedAt: Date

    public init(publication: Publication, savedAt: Date) {
        self.publication = publication
        self.savedAt = savedAt
    }

    public var reference: PublicationReference { publication.reference }
}

public struct OfflinePost: Hashable, Sendable, Codable {
    public var publication: Publication
    public var comments: [CommentNode]
    public var images: [String: String]
    public var downloadedAt: Date

    public init(
        publication: Publication, comments: [CommentNode], images: [String: String] = [:],
        downloadedAt: Date
    ) {
        self.publication = publication
        self.comments = comments
        self.images = images
        self.downloadedAt = downloadedAt
    }
}

public protocol SavedStore: Sendable {
    func saved() async -> [SavedRecord]
    func save(_ record: SavedRecord) async
    func removeSaved(_ reference: PublicationReference) async
}

public protocol OfflineStore: Sendable {
    func post(_ reference: PublicationReference) async -> OfflinePost?
    func write(_ post: OfflinePost, images: [String: Data]) async throws
    func remove(_ reference: PublicationReference) async
    func removeAll() async
    func downloaded() async -> Set<String>
    func size() async -> Int64
    func imageFiles() async -> [String: URL]
}

public enum SavedImages {
    public static let limit = 50
    public static let maxBytes = 10_000_000
    public static let maxTotalBytes = 50_000_000

    public static func urls(in markdown: String) -> [String] {
        let pattern =
            /!\[[^\]]*\]\(\s*<?([^)\s>]+)>?(?:\s+"[^"]*")?\s*\)|<img[^>]+src\s*=\s*["']([^"']+)["']/
        var seen: Set<String> = []
        let found = markdown.matches(of: pattern.ignoresCase()).compactMap { match -> String? in
            guard let url = (match.output.1 ?? match.output.2).map(String.init),
                isAllowed(url), seen.insert(url).inserted
            else { return nil }
            return url
        }
        return Array(found.prefix(limit))
    }

    public static func isAllowed(_ source: String) -> Bool {
        guard let url = URL(string: source), url.scheme?.lowercased() == "https",
            let host = url.host()?.lowercased(), host.contains("."), !host.hasSuffix(".local"),
            host != "localhost"
        else { return false }
        return !isAddressLiteral(host)
    }

    static func isAddressLiteral(_ host: String) -> Bool {
        let last = host.split(separator: ".").last.map(String.init) ?? ""
        return host.contains(":") || last.allSatisfy(\.isNumber) || last.hasPrefix("0x")
    }

    public static func name(of url: String) -> String {
        SHA256.hash(data: Data(url.utf8)).map { String(format: "%02x", $0) }.joined()
    }
}

public final class MemorySavedStore: SavedStore {
    private let state = Mutex([String: SavedRecord]())

    public init(_ records: [SavedRecord] = []) {
        state.withLock { stored in
            for record in records { stored[record.reference.key] = record }
        }
    }

    public func saved() async -> [SavedRecord] {
        state.withLock { $0.values.sorted { $0.savedAt > $1.savedAt } }
    }

    public func save(_ record: SavedRecord) async {
        state.withLock { $0[record.reference.key] = record }
    }

    public func removeSaved(_ reference: PublicationReference) async {
        state.withLock { $0[reference.key] = nil }
    }
}

public final class MemoryOfflineStore: OfflineStore {
    private let state = Mutex([String: (post: OfflinePost, size: Int64)]())

    public init() {}

    public func post(_ reference: PublicationReference) async -> OfflinePost? {
        state.withLock { $0[reference.key]?.post }
    }

    public func write(_ post: OfflinePost, images: [String: Data]) async throws {
        let size = Int64(images.values.reduce(0) { $0 + $1.count } + 1_024)
        state.withLock { $0[post.publication.reference.key] = (post, size) }
    }

    public func remove(_ reference: PublicationReference) async {
        state.withLock { $0[reference.key] = nil }
    }

    public func removeAll() async {
        state.withLock { $0.removeAll() }
    }

    public func downloaded() async -> Set<String> {
        state.withLock { Set($0.keys) }
    }

    public func size() async -> Int64 {
        state.withLock { $0.values.reduce(0) { $0 + $1.size } }
    }

    public func imageFiles() async -> [String: URL] { [:] }
}
