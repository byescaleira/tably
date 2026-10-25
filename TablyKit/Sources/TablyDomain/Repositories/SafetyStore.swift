import Foundation
import Synchronization

public struct HiddenRecord: Hashable, Sendable, Codable {
    public var publication: Publication
    public var hiddenAt: Date

    public init(publication: Publication, hiddenAt: Date) {
        self.publication = publication
        self.hiddenAt = hiddenAt
    }

    public var reference: PublicationReference { publication.reference }
}

public struct BlockRecord: Hashable, Sendable, Codable {
    public var username: String
    public var blockedAt: Date

    public init(username: String, blockedAt: Date) {
        self.username = username
        self.blockedAt = blockedAt
    }
}

public protocol SafetyStore: Sendable {
    func hidden() async -> [HiddenRecord]
    func saveHidden(_ record: HiddenRecord) async
    func removeHidden(_ reference: PublicationReference) async
    func blocks() async -> [BlockRecord]
    func saveBlock(_ record: BlockRecord) async
    func removeBlock(_ username: String) async
}

public final class MemorySafetyStore: SafetyStore {
    private struct State {
        var hidden: [String: HiddenRecord] = [:]
        var blocks: [String: BlockRecord] = [:]
    }

    private let state = Mutex(State())

    public init() {}

    public func hidden() async -> [HiddenRecord] {
        state.withLock { $0.hidden.values.sorted { $0.hiddenAt > $1.hiddenAt } }
    }

    public func saveHidden(_ record: HiddenRecord) async {
        state.withLock { $0.hidden[record.reference.key] = record }
    }

    public func removeHidden(_ reference: PublicationReference) async {
        state.withLock { $0.hidden[reference.key] = nil }
    }

    public func blocks() async -> [BlockRecord] {
        state.withLock { $0.blocks.values.sorted { $0.blockedAt > $1.blockedAt } }
    }

    public func saveBlock(_ record: BlockRecord) async {
        state.withLock { $0.blocks[record.username.lowercased()] = record }
    }

    public func removeBlock(_ username: String) async {
        state.withLock { $0.blocks[username.lowercased()] = nil }
    }
}
