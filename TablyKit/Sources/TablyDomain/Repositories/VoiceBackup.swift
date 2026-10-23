import Foundation
import Synchronization

public struct VoiceBackupRecord: Hashable, Sendable {
    public var id: String
    public var name: String
    public var created: Date
    public var reference: Data

    public init(id: String, name: String, created: Date, reference: Data) {
        self.id = id
        self.name = name
        self.created = created
        self.reference = reference
    }
}

public struct VoiceBackupEntry: Hashable, Sendable {
    public var id: String
    public var name: String
    public var created: Date
    public var isRemoved: Bool

    public init(id: String, name: String, created: Date, isRemoved: Bool = false) {
        self.id = id
        self.name = name
        self.created = created
        self.isRemoved = isRemoved
    }
}

public protocol VoiceBackup: Sendable {
    func backedUpVoices() async -> [VoiceBackupEntry]
    func reference(of id: String) async -> Data?
    func backUp(_ record: VoiceBackupRecord) async -> Bool
    func renameBackup(_ id: String, to name: String) async -> Bool
    func removeBackup(_ id: String) async -> Bool
}

public final class MemoryVoiceBackup: VoiceBackup {
    private struct State {
        var entries: [VoiceBackupEntry] = []
        var references: [String: Data] = [:]
        var failsWrites = false
    }

    private let state = Mutex(State())

    public init() {}

    public func failWrites(_ fails: Bool) {
        state.withLock { $0.failsWrites = fails }
    }

    public func backedUpVoices() async -> [VoiceBackupEntry] { state.withLock { $0.entries } }

    public func reference(of id: String) async -> Data? { state.withLock { $0.references[id] } }

    public func backUp(_ record: VoiceBackupRecord) async -> Bool {
        state.withLock { state in
            guard !state.failsWrites else { return false }
            state.entries.removeAll { $0.id == record.id }
            state.entries.append(
                VoiceBackupEntry(id: record.id, name: record.name, created: record.created))
            state.references[record.id] = record.reference
            return true
        }
    }

    public func renameBackup(_ id: String, to name: String) async -> Bool {
        state.withLock { state in
            guard !state.failsWrites else { return false }
            for index in state.entries.indices where state.entries[index].id == id {
                state.entries[index].name = name
            }
            return true
        }
    }

    public func removeBackup(_ id: String) async -> Bool {
        state.withLock { state in
            guard !state.failsWrites else { return false }
            let entry = state.entries.first { $0.id == id }
            state.entries.removeAll { $0.id == id }
            state.entries.append(
                VoiceBackupEntry(
                    id: id, name: entry?.name ?? "", created: entry?.created ?? .now,
                    isRemoved: true))
            state.references[id] = nil
            return true
        }
    }
}
